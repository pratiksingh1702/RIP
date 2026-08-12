import asyncio
import os
import sys
from dotenv import load_dotenv

load_dotenv(os.path.abspath(".env"))

from sqlalchemy.ext.asyncio import create_async_engine
from sqlalchemy import text

async def main():
    postgres_url = os.getenv('POSTGRES_URL') or "postgresql+asyncpg://repo_intel:repo_intel@localhost:5433/repo_intel?ssl=disable"
    print(f"Connecting to: {postgres_url}")
    engine = create_async_engine(postgres_url)
    async with engine.begin() as conn:
        res = await conn.execute(text("SELECT table_name FROM information_schema.tables WHERE table_schema = 'public'"))
        tables = [r[0] for r in res]
        print(f"Tables in public schema: {tables}")
        if 'custom_agents' in tables:
            print("custom_agents EXISTS!")
        else:
            print("custom_agents DOES NOT EXIST!")

if __name__ == "__main__":
    asyncio.run(main())
