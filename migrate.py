import asyncio
import os
from dotenv import load_dotenv
load_dotenv(os.path.abspath(".env"))
from sqlalchemy.ext.asyncio import create_async_engine
from sqlalchemy import text

async def main():
    engine = create_async_engine(os.getenv("POSTGRES_URL"))
    async with engine.begin() as conn:
        await conn.execute(text("ALTER TABLE pod_agents ADD COLUMN IF NOT EXISTS ui_position JSONB;"))
        await conn.execute(text("ALTER TABLE worker_runs ADD COLUMN IF NOT EXISTS ui_position JSONB;"))
    print("Altered tables successfully!")

asyncio.run(main())
