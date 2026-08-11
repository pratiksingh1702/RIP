"""Pod Engine for RIP Pods — High-level lifecycle manager and cross-pod approvals inbox."""

from __future__ import annotations

from datetime import UTC, datetime
import logging
import re
from typing import Any
from uuid import UUID as UUIDType, uuid4

from sqlalchemy import select, text

from gateway.core.llm_pool.router import get_llm_router
from gateway.core.pod.context_scoper import get_pod_context_scoper
from gateway.core.pod.lead_loop import get_pod_lead_loop
from gateway.core.workspace.goals import get_goal_engine
from gateway.core.workspace.knowledge import get_workspace_knowledge
from gateway.storage.database import async_session_factory
from gateway.storage.models import (
    DiffReviewModel,
    FeaturePodModel,
    PodAgentModel,
    PodContextScopeModel,
    PodSourceModel,
    PodTemplateModel,
    PodThreadMessageModel,
    WorkerRunModel,
)

logger = logging.getLogger(__name__)


class PodEngine:
    """Manages Feature Pod lifecycles, archival learning, and approval inbox aggregation."""

    def __init__(self):
        self.scoper = get_pod_context_scoper()
        self.lead_loop = get_pod_lead_loop()
        self.goal_engine = get_goal_engine()
        self.knowledge = get_workspace_knowledge()

    async def create_pod(
        self,
        owner_user_id: str,
        name: str,
        goal_description: str = "",
        project_id: str | None = None,
        template_id: str | None = None,
        pinned_files: list[str] | None = None,
        token_budget: int | None = None,
        spend_limit_usd: float | None = 5.0,
        llm_provider: str = "google",
        llm_model: str = "gemini-2.5-flash",
        llm_api_key_ref: str | None = None,
    ) -> dict[str, Any]:
        """Create a new isolated Feature Pod."""
        pod_id = str(uuid4())
        slug = re.sub(r"[^\w\-]", "-", name.lower()).strip("-")[:30] or "feature"
        branch_name = f"agent/{pod_id[:8]}-{slug}"

        # 1. Create linked workspace_goal
        goal_id = await self.goal_engine.create(
            workspace_id=project_id or "default",
            name=f"Pod Goal: {name}",
            description=goal_description,
            created_by=owner_user_id,
        )

        async with async_session_factory() as session:
            # 2. Add FeaturePodModel
            pod = FeaturePodModel(
                id=pod_id,
                owner_user_id=owner_user_id,
                project_id=project_id,
                name=name,
                goal_id=goal_id if goal_id else None,
                goal_description=goal_description,
                template_id=template_id,
                branch_name=branch_name,
                status="active",
                token_budget=token_budget,
                spend_limit_usd=spend_limit_usd,
                spend_to_date_usd=0.0,
                llm_provider=llm_provider,
                llm_model=llm_model,
                llm_api_key_ref=llm_api_key_ref,
            )
            session.add(pod)

            # 3. Add PodContextScopeModel
            scope = PodContextScopeModel(
                pod_id=pod_id,
                pinned_files=pinned_files or [],
                auto_expand_hops=2,
                refresh_policy="live",
            )
            session.add(scope)

            # 4. Add Lead and Supervisor agent records
            lead_agent = PodAgentModel(
                id=str(uuid4()),
                pod_id=pod_id,
                role="lead",
                system_prompt=f"Lead Agent for {name}",
            )
            supervisor_agent = PodAgentModel(
                id=str(uuid4()),
                pod_id=pod_id,
                role="supervisor",
                system_prompt=f"Read-Only Supervisor for {name}",
            )
            session.add(lead_agent)
            session.add(supervisor_agent)

            # 5. Initial welcome message in pod_thread_messages
            welcome_msg = PodThreadMessageModel(
                id=str(uuid4()),
                pod_id=pod_id,
                role="system",
                content=f"Pod '{name}' initialized on branch `{branch_name}`. Budget cap: ${spend_limit_usd:.2f} USD.",
            )
            session.add(welcome_msg)

            await session.commit()

        logger.info("POD_ENGINE: Created pod %s name='%s' branch='%s'", pod_id, name, branch_name)
        return await self.get_pod(pod_id)

    async def get_pod(self, pod_id: str | UUIDType) -> dict[str, Any]:
        """Get full pod details including context scope and spend status."""
        pod_id_str = str(pod_id)
        async with async_session_factory() as session:
            stmt = select(FeaturePodModel).where(FeaturePodModel.id == pod_id_str)
            res = await session.execute(stmt)
            pod = res.scalar_one_or_none()

            if not pod:
                return {}

            scope = await self.scoper.get_scope(pod_id_str)

            # Count pending diff reviews
            diff_stmt = (
                select(DiffReviewModel)
                .join(WorkerRunModel, DiffReviewModel.worker_run_id == WorkerRunModel.id)
                .where(WorkerRunModel.pod_id == pod_id_str)
                .where(DiffReviewModel.status == "pending")
            )
            diff_res = await session.execute(diff_stmt)
            pending_diffs = len(diff_res.scalars().all())

            return {
                "id": pod.id,
                "owner_user_id": pod.owner_user_id,
                "project_id": pod.project_id,
                "name": pod.name,
                "goal_id": pod.goal_id,
                "goal_description": pod.goal_description,
                "branch_name": pod.branch_name,
                "status": pod.status,
                "token_budget": pod.token_budget,
                "spend_limit_usd": pod.spend_limit_usd,
                "spend_to_date_usd": pod.spend_to_date_usd,
                "llm_provider": pod.llm_provider,
                "llm_model": pod.llm_model,
                "llm_api_key_ref": pod.llm_api_key_ref,
                "scope": scope,
                "pending_diffs_count": pending_diffs,
                "created_at": pod.created_at.isoformat() if pod.created_at else None,
                "updated_at": pod.updated_at.isoformat() if pod.updated_at else None,
            }

    async def list_pods(self, owner_user_id: str | None = None, project_id: str | None = None) -> list[dict[str, Any]]:
        """List active and paused feature pods."""
        async with async_session_factory() as session:
            query = select(FeaturePodModel).order_by(FeaturePodModel.updated_at.desc())
            if owner_user_id:
                query = query.where(FeaturePodModel.owner_user_id == owner_user_id)
            if project_id:
                query = query.where(FeaturePodModel.project_id == project_id)

            res = await session.execute(query)
            pods = res.scalars().all()

            results = []
            for pod in pods:
                scope = await self.scoper.get_scope(pod.id)
                results.append({
                    "id": pod.id,
                    "name": pod.name,
                    "goal_description": pod.goal_description,
                    "branch_name": pod.branch_name,
                    "status": pod.status,
                    "spend_limit_usd": pod.spend_limit_usd,
                    "spend_to_date_usd": pod.spend_to_date_usd,
                    "pinned_files_count": len(scope.get("pinned_files", [])),
                    "created_at": pod.created_at.isoformat() if pod.created_at else None,
                })
            return results

    async def archive_pod(self, pod_id: str | UUIDType) -> dict[str, Any]:
        """Archive a feature pod and run the Archival Learning Loop."""
        pod_id_str = str(pod_id)

        async with async_session_factory() as session:
            stmt = select(FeaturePodModel).where(FeaturePodModel.id == pod_id_str)
            res = await session.execute(stmt)
            pod = res.scalar_one_or_none()

            if not pod:
                return {"status": "error", "message": "Pod not found"}

            pod.status = "archived"
            pod.archived_at = datetime.now(UTC)

            # Update linked goal to completed
            if pod.goal_id:
                await self.goal_engine.update_progress(str(pod.goal_id), 100.0)

            # Archival Learning Loop: Fetch thread messages and worker runs
            msg_stmt = select(PodThreadMessageModel).where(PodThreadMessageModel.pod_id == pod_id_str).order_by(PodThreadMessageModel.created_at.asc())
            msg_res = await session.execute(msg_stmt)
            messages = msg_res.scalars().all()

            thread_summary = "\n".join(f"{m.role}: {m.content[:200]}" for m in messages if m.content)

            # Store distilled knowledge into workspace_knowledge
            ws = pod.project_id or "default"
            try:
                await self.knowledge.store(
                    workspace_id=ws,
                    knowledge_type="architectural_decision",
                    summary=f"Pod '{pod.name}' completed on branch {pod.branch_name}. Goal: {pod.goal_description}",
                    detail=f"Thread Digest:\n{thread_summary[:2000]}",
                    confidence=0.9,
                    source_type="pod_archival",
                )
            except Exception as e:
                logger.warning("POD_ENGINE: Failed to record archival knowledge: %s", e)

            await session.commit()

        logger.info("POD_ENGINE: Archived pod %s and distilled knowledge", pod_id_str)
        return {"status": "archived", "pod_id": pod_id_str}

    async def get_approvals_inbox(self, owner_user_id: str | None = None) -> list[dict[str, Any]]:
        """Cross-pod approval inbox aggregating pending hunk diff reviews across all pods."""
        async with async_session_factory() as session:
            query = (
                select(DiffReviewModel, WorkerRunModel, FeaturePodModel)
                .join(WorkerRunModel, DiffReviewModel.worker_run_id == WorkerRunModel.id)
                .join(FeaturePodModel, WorkerRunModel.pod_id == FeaturePodModel.id)
                .where(DiffReviewModel.status == "pending")
                .where(FeaturePodModel.status.in_(["active", "paused"]))
                .order_by(DiffReviewModel.hunk_index.asc())
            )

            res = await session.execute(query)
            items = res.all()

            inbox = []
            for diff, worker, pod in items:
                inbox.append({
                    "hunk_id": diff.id,
                    "pod_id": pod.id,
                    "pod_name": pod.name,
                    "branch_name": pod.branch_name,
                    "worker_run_id": worker.id,
                    "subtask": worker.subtask,
                    "file_path": diff.file_path,
                    "hunk_index": diff.hunk_index,
                    "hunk_diff": diff.hunk_diff,
                    "reasoning": diff.reasoning,
                    "supervisor_verdict": worker.supervisor_verdict,
                })
            return inbox


_pod_engine_instance: PodEngine | None = None


def get_pod_engine() -> PodEngine:
    global _pod_engine_instance
    if _pod_engine_instance is None:
        _pod_engine_instance = PodEngine()
    return _pod_engine_instance
