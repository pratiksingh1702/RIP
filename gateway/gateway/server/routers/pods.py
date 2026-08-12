"""API Router for RIP Pods."""

from __future__ import annotations

from typing import Any
from fastapi import APIRouter, HTTPException, Request
from pydantic import BaseModel

from gateway.core.pod.context_scoper import get_pod_context_scoper
from gateway.core.pod.lead_loop import get_pod_lead_loop
from gateway.core.pod.pod_engine import get_pod_engine
from gateway.server.request_context import gateway_user_id
from gateway.storage.database import async_session_factory
from gateway.storage.models import DiffReviewModel, PodThreadMessageModel, WorkerRunModel
from sqlalchemy import select

router = APIRouter(prefix="/pods", tags=["pods"])


class CreatePodRequest(BaseModel):
    name: str
    goal_description: str = ""
    project_id: str | None = None
    template_id: str | None = None
    pinned_files: list[str] = []
    token_budget: int | None = None
    spend_limit_usd: float | None = 5.0
    llm_provider: str = "google"
    llm_model: str = "gemini-2.5-flash"
    llm_api_key_ref: str | None = None


class SendPodMessageRequest(BaseModel):
    message: str
    project_root: str | None = None


class UpdatePodScopeRequest(BaseModel):
    pinned_files: list[str] | None = None
    pinned_entities: list[str] | None = None
    auto_expand_hops: int | None = None
    refresh_policy: str | None = None


class ReviewHunkRequest(BaseModel):
    action: str  # accepted, rejected


@router.post("")
async def create_pod(request: Request, body: CreatePodRequest):
    """Create a new feature pod."""
    user_id = gateway_user_id(request)
    engine = get_pod_engine()
    pod = await engine.create_pod(
        owner_user_id=user_id,
        name=body.name,
        goal_description=body.goal_description,
        project_id=body.project_id,
        template_id=body.template_id,
        pinned_files=body.pinned_files,
        token_budget=body.token_budget,
        spend_limit_usd=body.spend_limit_usd,
        llm_provider=body.llm_provider,
        llm_model=body.llm_model,
        llm_api_key_ref=body.llm_api_key_ref,
    )
    return pod


@router.get("")
async def list_pods(request: Request, project_id: str | None = None):
    """List feature pods."""
    user_id = gateway_user_id(request)
    engine = get_pod_engine()
    pods = await engine.list_pods(owner_user_id=user_id, project_id=project_id)
    return {"pods": pods}


@router.get("/approvals")
async def cross_pod_approvals_inbox(request: Request):
    """Get cross-pod approval inbox for pending hunk diff reviews."""
    user_id = gateway_user_id(request)
    engine = get_pod_engine()
    inbox = await engine.get_approvals_inbox(owner_user_id=user_id)
    return {"inbox": inbox, "total_pending": len(inbox)}


@router.get("/{pod_id}")
async def get_pod(pod_id: str):
    """Get detailed pod information."""
    engine = get_pod_engine()
    pod = await engine.get_pod(pod_id)
    if not pod:
        raise HTTPException(status_code=404, detail="Pod not found")
    return pod


@router.patch("/{pod_id}/scope")
async def update_pod_scope(pod_id: str, body: UpdatePodScopeRequest):
    """Update context scope definition for a pod."""
    scoper = get_pod_context_scoper()
    success = await scoper.update_scope(
        pod_id=pod_id,
        pinned_files=body.pinned_files,
        pinned_entities=body.pinned_entities,
        auto_expand_hops=body.auto_expand_hops,
        refresh_policy=body.refresh_policy,
    )
    return {"status": "updated" if success else "failed", "pod_id": pod_id}


@router.post("/{pod_id}/messages")
async def send_message_to_lead(pod_id: str, body: SendPodMessageRequest):
    """Send a message to the Lead Agent in a Pod standing thread."""
    lead = get_pod_lead_loop()
    result = await lead.process_user_message(
        pod_id=pod_id,
        user_message=body.message,
        project_root=body.project_root,
    )
    return result


@router.get("/{pod_id}/thread")
async def get_pod_thread(pod_id: str):
    """Retrieve full standing thread conversation history for a pod."""
    async with async_session_factory() as session:
        stmt = (
            select(PodThreadMessageModel)
            .where(PodThreadMessageModel.pod_id == pod_id)
            .order_by(PodThreadMessageModel.created_at.asc())
        )
        res = await session.execute(stmt)
        messages = res.scalars().all()

        return {
            "pod_id": pod_id,
            "messages": [
                {
                    "id": m.id,
                    "role": m.role,
                    "content": m.content,
                    "metadata": m.metadata_json or {},
                    "tokens_used": m.tokens_used,
                    "created_at": m.created_at.isoformat() if m.created_at else None,
                }
                for m in messages
            ],
        }


@router.get("/{pod_id}/workers")
async def list_worker_runs(pod_id: str):
    """List ephemeral worker runs for a pod."""
    async with async_session_factory() as session:
        stmt = (
            select(WorkerRunModel)
            .where(WorkerRunModel.pod_id == pod_id)
            .order_by(WorkerRunModel.started_at.desc())
        )
        res = await session.execute(stmt)
        runs = res.scalars().all()

        return {
            "pod_id": pod_id,
            "runs": [
                {
                    "id": r.id,
                    "subtask": r.subtask,
                    "status": r.status,
                    "tool_calls": r.tool_calls_json or [],
                    "supervisor_verdict": r.supervisor_verdict,
                    "started_at": r.started_at.isoformat() if r.started_at else None,
                    "completed_at": r.completed_at.isoformat() if r.completed_at else None,
                }
                for r in runs
            ],
        }


@router.post("/{pod_id}/diffs/{hunk_id}/review")
async def review_diff_hunk(pod_id: str, hunk_id: str, body: ReviewHunkRequest):
    """Accept or reject a specific hunk diff review."""
    async with async_session_factory() as session:
        stmt = select(DiffReviewModel).where(DiffReviewModel.id == hunk_id)
        res = await session.execute(stmt)
        diff = res.scalar_one_or_none()

        if not diff:
            raise HTTPException(status_code=404, detail="Diff hunk not found")

        diff.status = "accepted" if body.action == "accepted" else "rejected"
        await session.commit()

        return {"hunk_id": hunk_id, "status": diff.status}


class UpdatePodRequest(BaseModel):
    name: str | None = None
    goal_description: str | None = None
    spend_limit_usd: float | None = None
    status: str | None = None
    llm_provider: str | None = None
    llm_model: str | None = None
    llm_api_key_ref: str | None = None


class UpdatePodAgentRequest(BaseModel):
    system_prompt: str | None = None
    llm_provider: str | None = None
    llm_model: str | None = None


class AttachPodSourceRequest(BaseModel):
    source_id: str


class AddWorkerAgentRequest(BaseModel):
    subtask: str
    assigned_pod_agent_id: str | None = None
    parent_run_id: str | None = None


@router.patch("/{pod_id}")
@router.put("/{pod_id}")
async def update_pod(pod_id: str, body: UpdatePodRequest):

    """Update general feature pod configuration."""
    from gateway.storage.models import FeaturePodModel
    from gateway.utils import parse_uuid

    async with async_session_factory() as session:
        pod_uuid = parse_uuid(pod_id)
        stmt = select(FeaturePodModel).where(FeaturePodModel.id == pod_uuid)
        res = await session.execute(stmt)
        pod = res.scalar_one_or_none()

        if not pod:
            raise HTTPException(status_code=404, detail="Pod not found")

        if body.name is not None:
            pod.name = body.name
        if body.goal_description is not None:
            pod.goal_description = body.goal_description
        if body.spend_limit_usd is not None:
            pod.spend_limit_usd = body.spend_limit_usd
        if body.status is not None:
            pod.status = body.status
        if body.llm_provider is not None:
            pod.llm_provider = body.llm_provider
        if body.llm_model is not None:
            pod.llm_model = body.llm_model
        if body.llm_api_key_ref is not None:
            pod.llm_api_key_ref = body.llm_api_key_ref

        await session.commit()
        await session.refresh(pod)

        engine = get_pod_engine()
        return await engine.get_pod(pod_id)


@router.get("/{pod_id}/agents")
async def get_pod_agents(pod_id: str):
    """Get standing agent configurations (Lead, Supervisor) and active workers for a pod."""
    from gateway.storage.models import PodAgentModel, FeaturePodModel
    from gateway.utils import parse_uuid

    async with async_session_factory() as session:
        pod_uuid = parse_uuid(pod_id)
        
        # Get pod info
        stmt_pod = select(FeaturePodModel).where(FeaturePodModel.id == pod_uuid)
        pod_res = await session.execute(stmt_pod)
        pod = pod_res.scalar_one_or_none()

        # Get standing agents
        stmt_agents = select(PodAgentModel).where(PodAgentModel.id == pod_uuid)
        res_agents = await session.execute(select(PodAgentModel).where(PodAgentModel.pod_id == pod_uuid))
        agents = res_agents.scalars().all()

        agent_dict = {a.role: {"id": str(a.id), "role": a.role, "system_prompt": a.system_prompt} for a in agents}
        
        # Ensure lead & supervisor defaults
        if "lead" not in agent_dict:
            agent_dict["lead"] = {
                "role": "lead",
                "system_prompt": "You are the Lead Engineering Agent for this feature pod. You break down goals, plan subtasks, dispatch to Ephemeral Workers, and audit results.",
                "llm_provider": pod.llm_provider if pod else "google",
                "llm_model": pod.llm_model if pod else "gemini-2.5-flash",
            }
        if "supervisor" not in agent_dict:
            agent_dict["supervisor"] = {
                "role": "supervisor",
                "system_prompt": "You are the Read-Only Supervisor Agent. Audit plan drift, check diff safety, and enforce zero side-effects.",
                "llm_provider": pod.llm_provider if pod else "google",
                "llm_model": pod.llm_model if pod else "gemini-2.5-flash",
            }

        return {"pod_id": pod_id, "agents": agent_dict}


@router.put("/{pod_id}/agents/{role}")
async def update_pod_agent(pod_id: str, role: str, body: UpdatePodAgentRequest):
    """Update or create agent system prompt and persona for a pod."""
    from gateway.storage.models import PodAgentModel
    from gateway.utils import parse_uuid

    async with async_session_factory() as session:
        pod_uuid = parse_uuid(pod_id)
        stmt = select(PodAgentModel).where(
            PodAgentModel.pod_id == pod_uuid,
            PodAgentModel.role == role,
        )
        res = await session.execute(stmt)
        agent = res.scalar_one_or_none()

        if not agent:
            agent = PodAgentModel(
                pod_id=pod_uuid,
                role=role,
                system_prompt=body.system_prompt,
            )
            session.add(agent)
        else:
            if body.system_prompt is not None:
                agent.system_prompt = body.system_prompt

        await session.commit()
        return {"status": "success", "pod_id": pod_id, "role": role, "system_prompt": body.system_prompt}


@router.get("/{pod_id}/sources")
async def get_pod_sources(pod_id: str):
    """Get MCP sources attached to a feature pod."""
    from gateway.storage.models import PodSourceModel, RegisteredSource
    from gateway.utils import parse_uuid

    async with async_session_factory() as session:
        pod_uuid = parse_uuid(pod_id)
        stmt = (
            select(RegisteredSource)
            .join(PodSourceModel, PodSourceModel.source_id == RegisteredSource.id)
            .where(PodSourceModel.pod_id == pod_uuid)
        )
        res = await session.execute(stmt)
        sources = res.scalars().all()

        return {
            "pod_id": pod_id,
            "sources": [
                {
                    "id": str(s.id),
                    "name": s.name,
                    "source_type": s.source_type,
                    "status": s.status,
                }
                for s in sources
            ],
        }


@router.post("/{pod_id}/sources")
async def attach_pod_source(pod_id: str, body: AttachPodSourceRequest):
    """Connect an MCP source to a feature pod."""
    from gateway.storage.models import PodSourceModel
    from gateway.utils import parse_uuid

    async with async_session_factory() as session:
        pod_uuid = parse_uuid(pod_id)
        source_uuid = parse_uuid(body.source_id)

        existing = await session.execute(
            select(PodSourceModel).where(
                PodSourceModel.pod_id == pod_uuid,
                PodSourceModel.source_id == source_uuid,
            )
        )
        if existing.scalar_one_or_none():
            return {"status": "already_attached", "pod_id": pod_id, "source_id": body.source_id}

        link = PodSourceModel(pod_id=pod_uuid, source_id=source_uuid)
        session.add(link)
        await session.commit()
        return {"status": "attached", "pod_id": pod_id, "source_id": body.source_id}


@router.delete("/{pod_id}/sources/{source_id}")
async def detach_pod_source(pod_id: str, source_id: str):
    """Disconnect an MCP source from a feature pod."""
    from gateway.storage.models import PodSourceModel
    from gateway.utils import parse_uuid

    async with async_session_factory() as session:
        pod_uuid = parse_uuid(pod_id)
        source_uuid = parse_uuid(source_id)

        stmt = select(PodSourceModel).where(
            PodSourceModel.pod_id == pod_uuid,
            PodSourceModel.source_id == source_uuid,
        )
        res = await session.execute(stmt)
        link = res.scalar_one_or_none()
        if link:
            await session.delete(link)
            await session.commit()

        return {"status": "detached", "pod_id": pod_id, "source_id": source_id}


@router.post("/{pod_id}/workers")
async def add_worker_run(pod_id: str, body: AddWorkerAgentRequest):
    """Dispatch and assign a new ephemeral worker subtask agent to this pod."""
    from gateway.storage.models import WorkerRunModel
    from gateway.utils import parse_uuid

    async with async_session_factory() as session:
        pod_uuid = parse_uuid(pod_id)
        assigned_id = parse_uuid(body.assigned_pod_agent_id) if body.assigned_pod_agent_id else None
        parent_id = parse_uuid(body.parent_run_id) if body.parent_run_id else None
        
        worker = WorkerRunModel(
            pod_id=pod_uuid,
            subtask=body.subtask,
            assigned_pod_agent_id=assigned_id,
            parent_run_id=parent_id,
            status="running",
            tool_calls_json=[],
        )
        session.add(worker)
        await session.commit()
        await session.refresh(worker)

        return {
            "id": str(worker.id),
            "pod_id": pod_id,
            "subtask": worker.subtask,
            "status": worker.status,
            "assigned_pod_agent_id": body.assigned_pod_agent_id,
            "parent_run_id": body.parent_run_id,
        }


@router.post("/{pod_id}/archive")
async def archive_pod(pod_id: str):
    """Archive a pod and trigger learning loop summarization into workspace knowledge."""
    engine = get_pod_engine()
    res = await engine.archive_pod(pod_id)
    return res


class InstructWorkerRequest(BaseModel):
    message: str

@router.post("/{pod_id}/workers/{run_id}/instruct")
async def instruct_worker_run(pod_id: str, run_id: str, body: InstructWorkerRequest):
    """Inject a course-correction message into a running worker."""
    from gateway.storage.models import WorkerRunModel
    from gateway.utils import parse_uuid

    async with async_session_factory() as session:
        run_uuid = parse_uuid(run_id)
        stmt = select(WorkerRunModel).where(WorkerRunModel.id == run_uuid)
        res = await session.execute(stmt)
        worker = res.scalar_one_or_none()
        
        if not worker:
            raise HTTPException(status_code=404, detail="Worker run not found")
            
        interrupts = list(worker.interrupt_messages or [])
        interrupts.append({"role": "user", "content": body.message})
        worker.interrupt_messages = interrupts
        
        await session.commit()
        return {"status": "instructed", "run_id": run_id}

class AttachAgentRequest(BaseModel):
    custom_agent_id: str
    role: str

@router.post("/{pod_id}/agents")
async def attach_pod_agent(pod_id: str, body: AttachAgentRequest):
    """Clone a custom agent and attach it to a pod."""
    from gateway.storage.models import PodAgentModel, CustomAgentModel
    from gateway.utils import parse_uuid

    async with async_session_factory() as session:
        pod_uuid = parse_uuid(pod_id)
        agent_uuid = parse_uuid(body.custom_agent_id)
        
        stmt = select(CustomAgentModel).where(CustomAgentModel.id == agent_uuid)
        res = await session.execute(stmt)
        custom_agent = res.scalar_one_or_none()
        
        if not custom_agent:
            raise HTTPException(status_code=404, detail="Custom agent not found")
            
        pod_agent = PodAgentModel(
            pod_id=pod_uuid,
            role=body.role,
            name=custom_agent.name,
            avatar_icon=custom_agent.avatar_icon,
            llm_provider=custom_agent.llm_provider,
            llm_model=custom_agent.llm_model,
            attached_tools=custom_agent.attached_tools,
            system_prompt=custom_agent.system_prompt,
        )
        session.add(pod_agent)
        await session.commit()
        await session.refresh(pod_agent)
        
        return {
            "id": str(pod_agent.id),
            "pod_id": pod_id,
            "role": pod_agent.role,
            "name": pod_agent.name,
            "avatar_icon": pod_agent.avatar_icon,
        }

@router.get("/{pod_id}/agents")
async def list_pod_agents(pod_id: str):
    """List all agents attached to a pod."""
    from gateway.storage.models import PodAgentModel
    from gateway.utils import parse_uuid

    async with async_session_factory() as session:
        pod_uuid = parse_uuid(pod_id)
        stmt = select(PodAgentModel).where(PodAgentModel.pod_id == pod_uuid)
        res = await session.execute(stmt)
        agents = res.scalars().all()
        
        return {
            "agents": [
                {
                    "id": str(a.id),
                    "pod_id": pod_id,
                    "role": a.role,
                    "name": a.name,
                    "avatar_icon": a.avatar_icon,
                    "llm_provider": a.llm_provider,
                    "llm_model": a.llm_model,
                    "attached_tools": a.attached_tools,
                    "system_prompt": a.system_prompt,
                }
                for a in agents
            ]
        }

