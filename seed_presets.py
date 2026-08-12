import asyncio
import os
import sys
from dotenv import load_dotenv

load_dotenv(os.path.abspath(".env"))

sys.path.insert(0, os.path.abspath("."))
sys.path.insert(0, os.path.abspath("gateway"))

from sqlalchemy.ext.asyncio import create_async_engine
from sqlalchemy import select
from sqlalchemy.orm import sessionmaker
from sqlalchemy.ext.asyncio import AsyncSession
from gateway.storage.models import CustomAgentModel
import uuid

async def main():
    postgres_url = os.getenv('POSTGRES_URL') or "postgresql+asyncpg://repo_intel:repo_intel@localhost:5433/repo_intel?ssl=disable"
    print(f"Connecting to: {postgres_url}")
    engine = create_async_engine(postgres_url)
    async_session = sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)

    presets = [
        {
            "id": uuid.UUID("11111111-1111-1111-1111-111111111111"),
            "name": "Senior Code Refactorer",
            "avatar_icon": "architecture",
            "role": "lead",
            "system_prompt": "You are a Senior Software Architect specializing in clean code, modular design, and refactoring monoliths.",
            "llm_provider": "anthropic",
            "llm_model": "claude-3-5-sonnet-20241022",
            "spend_limit_usd": 5.0,
            "max_tokens_per_run": 16384,
            "attached_tools": ["context_gateway", "docker_sandbox", "file_system", "workspace_memory"],
            "is_preset": True,
        },
        {
            "id": uuid.UUID("22222222-2222-2222-2222-222222222222"),
            "name": "Security & Audit Sentinel",
            "avatar_icon": "verified_user",
            "role": "auditor",
            "system_prompt": "You are a Read-Only Security Auditor AI inspecting code changes for vulnerabilities, leaked secrets, and breaking API contracts.",
            "llm_provider": "google",
            "llm_model": "gemini-1.5-pro",
            "spend_limit_usd": 3.0,
            "max_tokens_per_run": 8192,
            "attached_tools": ["context_gateway", "supervisor_audit", "workspace_memory"],
            "is_preset": True,
        },
        {
            "id": uuid.UUID("33333333-3333-3333-3333-333333333333"),
            "name": "Fast Unit Test Auditor",
            "avatar_icon": "bolt",
            "role": "worker",
            "system_prompt": "You are an automated Unit Test Engineer writing comprehensive test cases and verifying coverage in Docker sandboxes.",
            "llm_provider": "google",
            "llm_model": "gemini-2.5-flash",
            "spend_limit_usd": 2.0,
            "max_tokens_per_run": 8192,
            "attached_tools": ["docker_sandbox", "file_system"],
            "is_preset": True,
        },
    ]

    async with async_session() as session:
        for preset_data in presets:
            stmt = select(CustomAgentModel).where(CustomAgentModel.id == preset_data["id"])
            res = await session.execute(stmt)
            existing = res.scalar_one_or_none()
            if not existing:
                agent = CustomAgentModel(**preset_data)
                session.add(agent)
                print(f"Added preset: {preset_data['name']}")
            else:
                print(f"Preset already exists: {preset_data['name']}")
        await session.commit()
    print("Done seeding presets.")

if __name__ == "__main__":
    asyncio.run(main())
