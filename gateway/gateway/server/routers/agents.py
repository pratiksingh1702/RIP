"""Custom Agent Pool API endpoints for RIP."""

from __future__ import annotations

import logging
from typing import Any
from uuid import UUID as UUIDType, uuid4

from fastapi import APIRouter, HTTPException, Request
from pydantic import BaseModel
from sqlalchemy import select

from gateway.server.request_context import gateway_user_id
from gateway.storage.database import async_session_factory
from gateway.storage.models import CustomAgentModel

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/agents", tags=["agents"])


class CustomAgentCreateRequest(BaseModel):
    name: str
    avatar_icon: str = "psychology"
    role: str = "worker"
    system_prompt: str
    llm_provider: str = "google"
    llm_model: str = "gemini-2.5-flash"
    spend_limit_usd: float = 2.0
    max_tokens_per_run: int = 8192
    attached_tools: list[str] = ["context_gateway", "docker_sandbox", "file_system"]


class CustomAgentUpdateRequest(BaseModel):
    name: str | None = None
    avatar_icon: str | None = None
    role: str | None = None
    system_prompt: str | None = None
    llm_provider: str | None = None
    llm_model: str | None = None
    spend_limit_usd: float | None = None
    max_tokens_per_run: int | None = None
    attached_tools: list[str] | None = None


@router.get("")
@router.get("/")
async def list_custom_agents(request: Request):
    """List custom agents and system presets."""
    user_id = gateway_user_id(request)
    async with async_session_factory() as session:
        stmt = select(CustomAgentModel).where(
            (CustomAgentModel.owner_user_id == user_id) | (CustomAgentModel.owner_user_id == None) | (CustomAgentModel.is_preset == True)
        ).order_by(CustomAgentModel.created_at.desc())
        res = await session.execute(stmt)
        agents = res.scalars().all()

        user_agents_list = [
            {
                "id": str(a.id),
                "name": a.name,
                "avatar_icon": a.avatar_icon,
                "role": a.role,
                "system_prompt": a.system_prompt,
                "llm_provider": a.llm_provider,
                "llm_model": a.llm_model,
                "spend_limit_usd": a.spend_limit_usd,
                "max_tokens_per_run": a.max_tokens_per_run,
                "attached_tools": a.attached_tools or [],
                "is_preset": a.is_preset,
                "created_at": a.created_at.isoformat() if a.created_at else None,
            }
            for a in agents
        ]

        return {"agents": user_agents_list}


@router.post("")
@router.post("/")
async def create_custom_agent(request: Request, body: CustomAgentCreateRequest):
    """Create a new custom agent persona."""
    user_id = gateway_user_id(request)
    agent_id = str(uuid4())

    async with async_session_factory() as session:
        agent = CustomAgentModel(
            id=agent_id,
            owner_user_id=user_id,
            name=body.name,
            avatar_icon=body.avatar_icon,
            role=body.role,
            system_prompt=body.system_prompt,
            llm_provider=body.llm_provider,
            llm_model=body.llm_model,
            spend_limit_usd=body.spend_limit_usd,
            max_tokens_per_run=body.max_tokens_per_run,
            attached_tools=body.attached_tools,
            is_preset=False,
        )
        session.add(agent)
        await session.commit()

        return {
            "id": agent_id,
            "name": agent.name,
            "avatar_icon": agent.avatar_icon,
            "role": agent.role,
            "system_prompt": agent.system_prompt,
            "llm_provider": agent.llm_provider,
            "llm_model": agent.llm_model,
            "spend_limit_usd": agent.spend_limit_usd,
            "max_tokens_per_run": agent.max_tokens_per_run,
            "attached_tools": agent.attached_tools,
            "is_preset": False,
        }


@router.put("/{agent_id}")
@router.patch("/{agent_id}")
async def update_custom_agent(agent_id: str, request: Request, body: CustomAgentUpdateRequest):
    """Update custom agent configuration."""
    user_id = gateway_user_id(request)
    
    async with async_session_factory() as session:
        stmt = select(CustomAgentModel).where(CustomAgentModel.id == agent_id)
        res = await session.execute(stmt)
        agent = res.scalar_one_or_none()

        if not agent:
            raise HTTPException(status_code=404, detail=f"Custom agent {agent_id} not found")

        if body.name is not None:
            agent.name = body.name
        if body.avatar_icon is not None:
            agent.avatar_icon = body.avatar_icon
        if body.role is not None:
            agent.role = body.role
        if body.system_prompt is not None:
            agent.system_prompt = body.system_prompt
        if body.llm_provider is not None:
            agent.llm_provider = body.llm_provider
        if body.llm_model is not None:
            agent.llm_model = body.llm_model
        if body.spend_limit_usd is not None:
            agent.spend_limit_usd = body.spend_limit_usd
        if body.max_tokens_per_run is not None:
            agent.max_tokens_per_run = body.max_tokens_per_run
        if body.attached_tools is not None:
            agent.attached_tools = body.attached_tools

        await session.commit()

        return {
            "id": str(agent.id),
            "name": agent.name,
            "avatar_icon": agent.avatar_icon,
            "role": agent.role,
            "system_prompt": agent.system_prompt,
            "llm_provider": agent.llm_provider,
            "llm_model": agent.llm_model,
            "spend_limit_usd": agent.spend_limit_usd,
            "max_tokens_per_run": agent.max_tokens_per_run,
            "attached_tools": agent.attached_tools,
            "is_preset": agent.is_preset,
        }


@router.delete("/{agent_id}")
async def delete_custom_agent(agent_id: str, request: Request):
    """Delete a custom agent persona."""
    user_id = gateway_user_id(request)
    async with async_session_factory() as session:
        stmt = select(CustomAgentModel).where(CustomAgentModel.id == agent_id)
        res = await session.execute(stmt)
        agent = res.scalar_one_or_none()

        if not agent:
            raise HTTPException(status_code=404, detail=f"Custom agent {agent_id} not found")

        await session.delete(agent)
        await session.commit()

        return {"status": "deleted", "id": agent_id}


class AgentTestChatRequest(BaseModel):
    message: str


@router.post("/{agent_id}/test_chat")
async def test_agent_chat(agent_id: str, request: Request, body: AgentTestChatRequest):
    """Test a custom agent's persona."""
    from gateway.core.llm_pool import get_llm_router
    import litellm

    async with async_session_factory() as session:
        stmt = select(CustomAgentModel).where(CustomAgentModel.id == agent_id)
        res = await session.execute(stmt)
        agent = res.scalar_one_or_none()

    if not agent:
        raise HTTPException(status_code=404, detail=f"Custom agent {agent_id} not found")

    sys_prompt = agent.system_prompt
    sys_prompt += f"\n\n[TESTING MODE]\nYou are currently being tested in a sandbox chat. You have the following tools attached: {agent.attached_tools or []}. "
    sys_prompt += "Explain how you would use them or answer the user directly based on your persona."

    messages = [
        {"role": "system", "content": sys_prompt},
        {"role": "user", "content": body.message}
    ]

    try:
        llm_router = get_llm_router()
        config = await llm_router.get_config(config_id="primary")
        
        # Override config based on agent
        provider = agent.llm_provider or "google"
        model_name = agent.llm_model or "gemini-2.5-flash"
        
        # Simple mapping for provider prefixes
        prefix = ""
        if provider == "google": prefix = "gemini/"
        elif provider == "anthropic": prefix = "anthropic/"
        elif provider == "ollama": prefix = "ollama/"
        elif provider == "groq": prefix = "groq/"
        
        full_model = f"{prefix}{model_name}"

        # Get API key from provider matching if possible
        api_key = config.api_key
        if provider == "google" and config.provider != "google":
            # fallback try to find google key in other configs
            all_cfgs = await llm_router.get_all_configs()
            for c in all_cfgs:
                if c.provider == "google":
                    api_key = c.api_key
                    break

        response = await litellm.acompletion(
            model=full_model,
            messages=messages,
            api_key=api_key,
            api_base=getattr(config, 'base_url', None),
            max_tokens=2048,
        )
        
        text = response.choices[0].message.content
        return {"response": text}
    except Exception as e:
        logger.error(f"Agent test chat failed: {e}")
        return {"response": f"Failed to get response from {agent.llm_model}: {str(e)}"}
