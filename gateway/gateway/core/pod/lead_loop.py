"""Lead Loop for RIP Pods — Standing thread conversation & task delegation."""

from __future__ import annotations

import logging
from typing import Any
from uuid import UUID as UUIDType, uuid4

from sqlalchemy import select, text

from gateway.core.agent.llm_interface import LLMInterface
from gateway.core.llm_pool.router import LLMConfig
from gateway.core.pod.context_scoper import get_pod_context_scoper
from gateway.core.pod.supervisor_loop import get_pod_supervisor_loop
from gateway.core.pod.worker_runner import get_pod_worker_runner
from gateway.storage.database import async_session_factory
from gateway.storage.models import FeaturePodModel, PodThreadMessageModel, SourceCredential

logger = logging.getLogger(__name__)


class PodLeadLoop:
    """Lead Agent for a Feature Pod — primary user-facing standing thread controller."""

    def __init__(self):
        self.llm_interface = LLMInterface()
        self.scoper = get_pod_context_scoper()
        self.supervisor = get_pod_supervisor_loop()
        self.worker_runner = get_pod_worker_runner()

    async def process_user_message(
        self,
        pod_id: str | UUIDType,
        user_message: str,
        project_root: str | None = None,
    ) -> dict[str, Any]:
        """Process a message sent to the Lead Agent in a Pod standing thread."""
        pod_id_str = str(pod_id)

        # 1. Fetch Pod & BYOK key resolution
        async with async_session_factory() as session:
            stmt = select(FeaturePodModel).where(FeaturePodModel.id == pod_id_str)
            res = await session.execute(stmt)
            pod = res.scalar_one_or_none()

            if not pod:
                raise ValueError(f"Pod {pod_id_str} not found")

            if pod.status == "paused":
                return {
                    "pod_id": pod_id_str,
                    "response": f"Pod '{pod.name}' is PAUSED due to budget limits. Increase spend_limit_usd to resume.",
                    "worker_run": None,
                }

            # Resolve BYOK API key if specified
            api_key = None
            if pod.llm_api_key_ref:
                cred_stmt = select(SourceCredential).where(SourceCredential.ref == pod.llm_api_key_ref)
                cred_res = await session.execute(cred_stmt)
                cred = cred_res.scalar_one_or_none()
                if cred:
                    # In production vault, decrypt encrypted_value
                    api_key = cred.encrypted_value

            llm_config = LLMConfig(
                id=pod_id_str,
                provider=pod.llm_provider or "google",
                model=pod.llm_model or "gemini-2.5-flash",
                api_key=api_key,
            )

            # 2. Record User message in pod_thread_messages
            user_msg_model = PodThreadMessageModel(
                id=str(uuid4()),
                pod_id=pod_id_str,
                role="user",
                content=user_message,
            )
            session.add(user_msg_model)
            await session.commit()

            # 3. Fetch recent thread history
            hist_stmt = (
                select(PodThreadMessageModel)
                .where(PodThreadMessageModel.pod_id == pod_id_str)
                .order_by(PodThreadMessageModel.created_at.asc())
                .limit(20)
            )
            hist_res = await session.execute(hist_stmt)
            thread_messages = hist_res.scalars().all()

        # 4. Context Scope resolution
        scope_files = await self.scoper.expand_scope(pod_id_str, project_root=project_root)

        # 5. Determine if coding subtask is required
        needs_worker = any(
            k in user_message.lower()
            for k in ["add", "write", "create", "implement", "fix", "refactor", "update", "patch", "build"]
        )

        worker_result = None
        supervisor_plan_notes = None
        supervisor_diff_notes = None

        if needs_worker:
            # Step A: Supervisor pre-execution plan review
            plan_review = await self.supervisor.review_plan(
                pod_id_str, user_message, scope_files, llm_config
            )
            supervisor_plan_notes = plan_review.get("reasoning")

            # Step B: Ephemeral Worker Execution
            worker_result = await self.worker_runner.execute_subtask(
                pod_id=pod_id_str,
                subtask=user_message,
                branch_name=pod.branch_name,
                context_files=scope_files,
                llm_config=llm_config,
                project_root=project_root,
            )

            # Step C: Supervisor post-execution diff review
            diff_review = await self.supervisor.review_diff(
                pod_id_str, user_message, worker_result.get("diff_produced", ""), llm_config
            )
            supervisor_diff_notes = diff_review.get("reasoning")

        # 6. Lead synthesizes final response to User
        system_prompt = (
            f"You are the Lead Agent for Feature Pod '{pod.name}' (Branch: {pod.branch_name}).\n"
            f"Pod Goal: {pod.goal_description or 'Feature development'}\n"
            f"Context Files: {scope_files}\n"
            "You talk directly to the developer. Be clear, concise, technical, and helpful.\n"
            "If a worker executed a subtask, explain what was built and point out pending diff reviews."
        )

        formatted_messages = [{"role": "system", "content": system_prompt}]
        for tm in thread_messages:
            formatted_messages.append({"role": tm.role if tm.role != "lead" else "assistant", "content": tm.content})

        if worker_result:
            formatted_messages.append({
                "role": "system",
                "content": f"[Worker Execution Result]\nStatus: {worker_result['status']}\nSummary: {worker_result['summary']}\nSupervisor Plan Audit: {supervisor_plan_notes}\nSupervisor Diff Audit: {supervisor_diff_notes}",
            })

        resp = await self.llm_interface.call_with_tools(messages=formatted_messages, tools=[], config=llm_config)
        response_text = resp.text or resp.raw or f"I've processed your request for Pod '{pod.name}'."

        # 7. Persist Lead reply in thread
        async with async_session_factory() as session:
            lead_msg_model = PodThreadMessageModel(
                id=str(uuid4()),
                pod_id=pod_id_str,
                role="lead",
                content=response_text,
                metadata_json={
                    "worker_run_id": worker_result.get("run_id") if worker_result else None,
                    "supervisor_plan_notes": supervisor_plan_notes,
                    "supervisor_diff_notes": supervisor_diff_notes,
                    "diff_produced": worker_result.get("diff_produced") if worker_result else None,
                },
                tokens_used=resp.tokens_used,
            )
            session.add(lead_msg_model)

            # Update spend_to_date_usd approximation
            pod_stmt = select(FeaturePodModel).where(FeaturePodModel.id == pod_id_str)
            p_res = await session.execute(pod_stmt)
            p = p_res.scalar_one_or_none()
            if p:
                added_spend = (resp.tokens_used / 1000.0) * 0.002
                p.spend_to_date_usd = (p.spend_to_date_usd or 0.0) + added_spend
                if p.spend_limit_usd and p.spend_to_date_usd >= p.spend_limit_usd:
                    p.status = "paused"
                    logger.warning("POD_LEAD: Pod %s reached spend limit! Pausing.", pod_id_str)

            await session.commit()

        return {
            "pod_id": pod_id_str,
            "lead_response": response_text,
            "worker_run": worker_result,
            "supervisor_notes": {
                "plan": supervisor_plan_notes,
                "diff": supervisor_diff_notes,
            },
        }


_lead_loop_instance: PodLeadLoop | None = None


def get_pod_lead_loop() -> PodLeadLoop:
    global _lead_loop_instance
    if _lead_loop_instance is None:
        _lead_loop_instance = PodLeadLoop()
    return _lead_loop_instance
