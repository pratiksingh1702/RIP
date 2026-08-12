import asyncio
import os
import sys
from dotenv import load_dotenv

load_dotenv(os.path.abspath(".env"))
sys.path.insert(0, os.path.abspath("."))
sys.path.insert(0, os.path.abspath("gateway"))

from sqlalchemy.ext.asyncio import create_async_engine
from sqlalchemy import text

async def main():
    postgres_url = os.getenv('POSTGRES_URL') or "postgresql+asyncpg://repo_intel:repo_intel@localhost:5433/repo_intel?ssl=disable"
    print(f"Connecting to: {postgres_url}")
    engine = create_async_engine(postgres_url)
    
    async with engine.begin() as conn:
        try:
            await conn.execute(text("ALTER TABLE pod_agents ADD COLUMN name VARCHAR(255);"))
            await conn.execute(text("ALTER TABLE pod_agents ADD COLUMN avatar_icon VARCHAR(50);"))
            await conn.execute(text("ALTER TABLE pod_agents ADD COLUMN llm_provider VARCHAR(50);"))
            await conn.execute(text("ALTER TABLE pod_agents ADD COLUMN llm_model VARCHAR(100);"))
            await conn.execute(text("ALTER TABLE pod_agents ADD COLUMN attached_tools TEXT[];"))
            print("Successfully altered pod_agents")
        except Exception as e:
            print(f"pod_agents alter failed (might already exist): {e}")

        try:
            await conn.execute(text("ALTER TABLE worker_runs ADD COLUMN assigned_pod_agent_id UUID REFERENCES pod_agents(id) ON DELETE SET NULL;"))
            await conn.execute(text("ALTER TABLE worker_runs ADD COLUMN parent_run_id UUID REFERENCES worker_runs(id) ON DELETE CASCADE;"))
            await conn.execute(text("ALTER TABLE worker_runs ADD COLUMN interrupt_messages JSONB DEFAULT '[]'::jsonb;"))
            print("Successfully altered worker_runs")
        except Exception as e:
            print(f"worker_runs alter failed (might already exist): {e}")

if __name__ == "__main__":
    asyncio.run(main())
