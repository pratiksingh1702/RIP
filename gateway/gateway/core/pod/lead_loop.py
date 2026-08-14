"""Lead Loop for RIP Pods — Standing thread conversation & task delegation."""

from __future__ import annotations

import logging
import json
from typing import Any
from uuid import UUID as UUIDType, uuid4

from sqlalchemy import select, text

from gateway.core.agent.llm_interface import LLMInterface, ResponseType
from gateway.core.llm_pool.router import LLMConfig
from gateway.core.pod.context_scoper import get_pod_context_scoper
from gateway.core.pod.supervisor_loop import get_pod_supervisor_loop
from gateway.core.pod.worker_runner import get_pod_worker_runner
from gateway.storage.database import async_session_factory
from gateway.storage.models import FeaturePodModel, PodThreadMessageModel, SourceCredential, WorkerRunModel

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

        async with async_session_factory() as session:
            stmt = select(FeaturePodModel).where(FeaturePodModel.id == pod_id_str)
            res = await session.execute(stmt)
            pod = res.scalar_one_or_none()

            if not pod:
                raise ValueError(f"Pod {pod_id_str} not found")

            api_key = None
            if pod.llm_api_key_ref:
                cred_stmt = select(SourceCredential).where(SourceCredential.ref == pod.llm_api_key_ref)
                cred_res = await session.execute(cred_stmt)
                cred = cred_res.scalar_one_or_none()
                if cred:
                    api_key = cred.encrypted_value

            llm_config = LLMConfig(
                id=pod_id_str,
                provider=pod.llm_provider or "google",
                model=pod.llm_model or "gemini-2.5-flash",
                api_key=api_key,
            )

            user_msg_model = PodThreadMessageModel(
                id=str(uuid4()),
                pod_id=pod_id_str,
                role="user",
                content=user_message,
            )
            session.add(user_msg_model)
            await session.commit()

            hist_stmt = (
                select(PodThreadMessageModel)
                .where(PodThreadMessageModel.pod_id == pod_id_str)
                .order_by(PodThreadMessageModel.created_at.asc())
                .limit(20)
            )
            hist_res = await session.execute(hist_stmt)
            thread_messages = hist_res.scalars().all()

        scope_files = await self.scoper.expand_scope(pod_id_str, project_root=project_root)

        lead_tools = [
            {
                "type": "function",
                "function": {
                    "name": "delegate_task",
                    "description": "Spawn a parallel worker agent to execute a subtask in the background. Use this whenever code needs to be written or modified.",
                    "parameters": {
                        "type": "object",
                        "properties": {
                            "subtask": {"type": "string"},
                            "target_agent_id": {"type": "string", "description": "Optional UUID of specific pod agent to assign."}
                        },
                        "required": ["subtask"]
                    }
                }
            },
            {
                "type": "function",
                "function": {
                    "name": "instruct_worker",
                    "description": "Send a course-correction message to an actively running worker.",
                    "parameters": {
                        "type": "object",
                        "properties": {
                            "run_id": {"type": "string"},
                            "message": {"type": "string"},
                        },
                        "required": ["run_id", "message"]
                    }
                }
            }
        ]

        system_prompt = (
            f"You are the Lead Architect & Lead Agent for Feature Pod '{pod.name}' (Branch: {pod.branch_name}).\n"
            f"Pod Goal: {pod.goal_description or 'Feature development'}\n"
            f"Repository Context Files: {scope_files}\n\n"
            "OPERATING GUIDELINES & DECISION MAKING:\n"
            "1. BE AUTONOMOUS & DECISIVE: Make intelligent decisions on your own based on project context and goals.\n"
            "2. DIRECT RESPONSES FOR CONVERSATION & EASY QUESTIONS:\n"
            "   - If the user asks simple questions, greetings ('hello', 'hi'), architectural questions, explanations, or general guidance: ANSWER DIRECTLY WITH CLEAR TEXT.\n"
            "   - DO NOT delegate to workers for simple queries, greetings, or general chat.\n"
            "3. DELEGATE TO WORKERS FOR CODE IMPLEMENTATION:\n"
            "   - Use the 'delegate_task' tool ONLY when actual code needs to be written, edited, or implemented across files, OR when the user explicitly asks to assign/initiate workers.\n"
            "   - Break down large features into distinct subtasks and spawn workers autonomously.\n"
            "4. WORKER SUPERVISION:\n"
            "   - Use 'instruct_worker' if an active worker run needs course-correction or updated guidance."
        )

        formatted_messages = [{"role": "system", "content": system_prompt}]
        for tm in thread_messages:
            formatted_messages.append({"role": tm.role if tm.role != "lead" else "assistant", "content": tm.content})

        # Smart Intent Detection: Check current incoming user_message parameter directly
        import re
        target_msg = (user_message or "").strip().lower()

        is_conversational = bool(re.search(r"\b(hello|hi|hey|how are you|good morning|good evening|good afternoon|thank you|thanks|bye|goodbye|see you|who are you|what is this|what can you do)\b", target_msg, re.IGNORECASE))
        coding_keywords = {"code", "build", "implement", "create", "make", "worker", "plan", "write", "fix", "add", "develop", "setup", "run", "test", "auth", "api", "screen", "provider", "refactor", "delete", "feature", "delegate", "assign", "initiate"}

        has_coding_intent = any(kw in target_msg for kw in coding_keywords)
        is_pure_greeting = is_conversational and not has_coding_intent

        # Pass tools ONLY when coding/delegation intent is present and phrase is not a pure greeting
        active_tools = [] if is_pure_greeting or not has_coding_intent else lead_tools

        resp = await self.llm_interface.call_with_tools(messages=formatted_messages, tools=active_tools, config=llm_config)
        
        worker_result = None
        response_text = resp.text

        if resp.type == ResponseType.TOOL_CALL:
            tool_name = resp.tool_name
            args = resp.tool_params or {}

            if tool_name == "delegate_task":
                subtask = args.get("subtask", "Feature implementation task")
                target_agent_raw = args.get("target_agent_id")
                target_agent = parse_uuid(target_agent_raw) if target_agent_raw and str(target_agent_raw).strip() else None
                
                # Immediately spawn a worker record
                async with async_session_factory() as session:
                    worker = WorkerRunModel(
                        pod_id=pod_id_str,
                        subtask=subtask,
                        assigned_pod_agent_id=target_agent,
                        status="running",
                        tool_calls_json=[],
                    )
                    session.add(worker)
                    await session.commit()
                    worker_result = {"run_id": str(worker.id), "status": "running", "subtask": subtask}
                    
                    # Launch parallel background worker execution task asynchronously
                    import asyncio
                    asyncio.create_task(
                        self.worker_runner.execute_subtask(
                            pod_id=pod_id_str,
                            subtask=subtask,
                            branch_name=pod.branch_name,
                            context_files=scope_files,
                            llm_config=llm_config,
                            project_root=project_root,
                            existing_run_id=str(worker.id),
                        )
                    )
                    
            elif tool_name == "instruct_worker":
                run_id = args.get("run_id")
                msg = args.get("message")
                if run_id and msg:
                    async with async_session_factory() as session:
                        w_stmt = select(WorkerRunModel).where(WorkerRunModel.id == run_id)
                        w_res = await session.execute(w_stmt)
                        w = w_res.scalar_one_or_none()
                        if w:
                            interrupts = list(w.interrupt_messages or [])
                            interrupts.append({"role": "lead_agent", "content": msg})
                            w.interrupt_messages = interrupts
                            await session.commit()

        if not response_text:
            if worker_result:
                response_text = f"I've delegated the subtask to a background worker: '{worker_result.get('subtask')}'."
            else:
                response_text = "I'm reviewing the feature pod goals and ready to coordinate workers for you."

        async with async_session_factory() as session:
            lead_msg_model = PodThreadMessageModel(
                id=str(uuid4()),
                pod_id=pod_id_str,
                role="lead",
                content=response_text,
                metadata_json={
                    "worker_run_id": worker_result.get("run_id") if worker_result else None,
                },
                tokens_used=resp.tokens_used,
            )
            session.add(lead_msg_model)

            pod_stmt = select(FeaturePodModel).where(FeaturePodModel.id == pod_id_str)
            p_res = await session.execute(pod_stmt)
            p = p_res.scalar_one_or_none()
            if p:
                added_spend = (resp.tokens_used / 1000.0) * 0.002
                p.spend_to_date_usd = (p.spend_to_date_usd or 0.0) + added_spend
            await session.commit()

        return {
            "pod_id": pod_id_str,
            "lead_response": response_text,
            "worker_run": worker_result,
            "supervisor_notes": {},
        }


_lead_loop_instance: PodLeadLoop | None = None


def get_pod_lead_loop() -> PodLeadLoop:
    global _lead_loop_instance
    if _lead_loop_instance is None:
        _lead_loop_instance = PodLeadLoop()
    return _lead_loop_instance
