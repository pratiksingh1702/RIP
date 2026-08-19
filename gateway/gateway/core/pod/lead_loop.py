"""Lead Loop for RIP Pods — Standing thread conversation & task delegation."""

from __future__ import annotations

import logging
import json
import re
from typing import Any
from uuid import UUID as UUIDType, uuid4

from sqlalchemy import select, text
import asyncio

from gateway.core.agent.llm_interface import LLMInterface, ResponseType
from gateway.core.llm_pool.router import LLMConfig
from gateway.core.pod.context_scoper import get_pod_context_scoper
from gateway.core.pod.supervisor_loop import get_pod_supervisor_loop
from gateway.core.pod.worker_runner import get_pod_worker_runner
from gateway.storage.database import async_session_factory
from gateway.storage.models import FeaturePodModel, PodThreadMessageModel, SourceCredential, WorkerRunModel

logger = logging.getLogger(__name__)


def parse_uuid(val: Any) -> UUIDType | None:
    if not val:
        return None
    try:
        return UUIDType(str(val).strip())
    except (ValueError, AttributeError):
        return None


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
        skip_user_msg_db: bool = False,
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

            if not skip_user_msg_db:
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
                    "name": "delegate_code_writing_task",
                    "description": "Spawn a parallel worker agent to write or modify code. DO NOT use this to answer questions or find information.",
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
                    "name": "answer_user",
                    "description": "Reply directly to the user's conversational question, greeting, or request for information.",
                    "parameters": {
                        "type": "object",
                        "properties": {
                            "text": {"type": "string", "description": "The text response to send to the user."}
                        },
                        "required": ["text"]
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
            "1. BE AUTONOMOUS & DECISIVE: Make intelligent decisions based on project context and goals.\n"
            "2. DIRECT RESPONSES: Use the 'answer_user' tool or reply with clear text for conversational queries, greetings, or explanations.\n"
            "3. DELEGATE TO WORKERS FOR CODE IMPLEMENTATION: Use 'delegate_code_writing_task' or 'delegate_task' ONLY when actual code needs to be written or edited across files.\n"
            "4. WORKER SUPERVISION: Use 'instruct_worker' if an active worker run needs course-correction or updated guidance."
        )

        formatted_messages = [{"role": "system", "content": system_prompt}]
        for tm in thread_messages:
            role = tm.role if tm.role != "lead" else "assistant"
            if role == "system":
                formatted_messages[0]["content"] += f"\n\n[SYSTEM]: {tm.content}"
            else:
                if len(formatted_messages) > 1 and formatted_messages[-1]["role"] == role:
                    formatted_messages[-1]["content"] += f"\n\n{tm.content}"
                else:
                    formatted_messages.append({"role": role, "content": tm.content})

        target_msg = (user_message or "").strip().lower()
        is_conversational = bool(re.search(r"\b(hello|hi|hey|how are you|good morning|good evening|good afternoon|thank you|thanks|bye|goodbye|see you|who are you|what is this|what can you do)\b", target_msg, re.IGNORECASE))
        coding_keywords = {"code", "build", "implement", "create", "make", "worker", "plan", "write", "fix", "add", "develop", "setup", "run", "test", "auth", "api", "screen", "provider", "refactor", "delete", "feature", "delegate", "assign", "initiate"}
        has_coding_intent = any(kw in target_msg for kw in coding_keywords)
        is_pure_greeting = is_conversational and not has_coding_intent

        active_tools = [] if is_pure_greeting or not has_coding_intent else lead_tools

        resp = await self.llm_interface.call_with_tools(messages=formatted_messages, tools=active_tools, config=llm_config)
        
        worker_result = None
        response_text = resp.text

        if resp.type == ResponseType.TOOL_CALL:
            tool_name = resp.tool_name
            args = resp.tool_params or {}
            
            if tool_name == "answer_user":
                response_text = args.get("text", "")
            elif tool_name in ("delegate_code_writing_task", "delegate_task"):
                subtask = args.get("subtask", "Feature implementation task")
                target_agent_raw = args.get("target_agent_id")
                target_agent = parse_uuid(target_agent_raw)
                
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

    async def process_user_message_stream(
        self,
        pod_id: str | UUIDType,
        user_message: str,
        project_root: str | None = None,
    ):
        """Streaming generator for user message."""
        pod_id_str = str(pod_id)

        async with async_session_factory() as session:
            stmt = select(FeaturePodModel).where(FeaturePodModel.id == pod_id_str)
            res = await session.execute(stmt)
            pod = res.scalar_one_or_none()
            if not pod:
                yield f'data: {json.dumps({"type": "error", "message": "Pod not found"})}\n\n'
                return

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

            # Store user message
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

        # Phase 1: Fast Intent Classification
        yield f'data: {json.dumps({"type": "meta", "status": "analyzing_intent", "message": "Analyzing request..."})}\n\n'
        
        intent_prompt = (
            "Classify the intent of the following user message. Respond ONLY with 'CHAT' or 'CODE_TASK'.\n"
            "CHAT: Greetings, conversational questions, explanations, asking for capabilities.\n"
            "CODE_TASK: Requests to write code, create files, modify features, or build software.\n"
            f"Message: {user_message}"
        )
        
        try:
            intent_resp = await self.llm_interface._call_generic([{"role": "user", "content": intent_prompt}], tools=[], config=llm_config)
            intent = (intent_resp.text or "").strip().upper()
        except Exception:
            intent = "CODE_TASK"  # Fallback

        if "CHAT" in intent:
            yield f'data: {json.dumps({"type": "meta", "status": "chatting", "message": "Chatting..."})}\n\n'
            
            system_prompt = (
                f"You are RIP (Repo Intel Platform), an elite AI Lead Architect and Agent assigned to the Feature Pod '{pod.name}'.\n"
                f"Pod Goal: {pod.goal_description or 'Feature development'}\n"
                f"Git Branch: {pod.branch_name}\n\n"
                "YOUR CAPABILITIES (TOOLS):\n"
                "- delegate_code_writing_task: You can spawn parallel worker agents to write or modify code across the repository.\n"
                "- instruct_worker: You can course-correct actively running workers.\n"
                "- codebase_search: You automatically scan the codebase context when executing code tasks.\n\n"
                "CRITICAL INSTRUCTIONS:\n"
                "- NEVER say you are Qwen, OpenAI, Anthropic, or an AI language model.\n"
                "- ALWAYS maintain your persona as the RIP Lead Architect for this specific Pod.\n"
                "- You are currently in a fast-chat mode responding directly to the user. You do not have codebase access in this specific turn, but if the user asks you to write code, you will automatically transition to Execution Mode in the next turn.\n"
                "- Keep your answers concise, direct, and heavily themed around software engineering and your pod's goal."
            )
            formatted_messages = [{"role": "system", "content": system_prompt}]
            for tm in thread_messages:
                role = tm.role if tm.role != "lead" else "assistant"
                if role == "system":
                    formatted_messages[0]["content"] += f"\n\n[SYSTEM]: {tm.content}"
                else:
                    if len(formatted_messages) > 1 and formatted_messages[-1]["role"] == role:
                        formatted_messages[-1]["content"] += f"\n\n{tm.content}"
                    else:
                        formatted_messages.append({"role": role, "content": tm.content})
                
            response_text = ""
            try:
                async for chunk in self.llm_interface.call_stream(formatted_messages, config=llm_config):
                    response_text += chunk
                    yield f'data: {json.dumps({"type": "chunk", "text": chunk})}\n\n'
                    
                # Save response to DB
                async with async_session_factory() as session:
                    lead_msg_model = PodThreadMessageModel(
                        id=str(uuid4()),
                        pod_id=pod_id_str,
                        role="lead",
                        content=response_text,
                        tokens_used=0,
                    )
                    session.add(lead_msg_model)
                    await session.commit()
                    
                yield f'data: {json.dumps({"type": "done", "lead_response": response_text})}\n\n'
            except Exception as e:
                logger.error("Error in process_user_message_stream Phase 1: %s", e, exc_info=True)
                yield f'data: {json.dumps({"type": "error", "message": f"Chat failed: {str(e)}"})}\n\n'
            return

        # Phase 2: Code Task (Full Execution)
        yield f'data: {json.dumps({"type": "meta", "status": "delegating", "message": "Analyzing repository to orchestrate code changes..."})}\n\n'
        
        # Heavy execution loop
        try:
            result = await self.process_user_message(pod_id, user_message, project_root, skip_user_msg_db=True)
            yield f'data: {json.dumps({"type": "worker_spawned", "worker_run": result.get("worker_run"), "lead_response": result.get("lead_response")})}\n\n'
        except Exception as e:
            logger.error("Error in process_user_message_stream Phase 2: %s", e, exc_info=True)
            yield f'data: {json.dumps({"type": "error", "message": f"Execution failed: {str(e)}"})}\n\n'
            
        return


_lead_loop_instance: PodLeadLoop | None = None


def get_pod_lead_loop() -> PodLeadLoop:
    global _lead_loop_instance
    if _lead_loop_instance is None:
        _lead_loop_instance = PodLeadLoop()
    return _lead_loop_instance
