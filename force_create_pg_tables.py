import asyncio
import os
import sys
from dotenv import load_dotenv

load_dotenv(os.path.abspath(".env"))

sys.path.insert(0, os.path.abspath("."))
sys.path.insert(0, os.path.abspath("gateway"))

from sqlalchemy.ext.asyncio import create_async_engine
from gateway.storage.database import Base
import gateway.storage.models  # This registers all models with Base.metadata

async def main():
    postgres_url = os.getenv('POSTGRES_URL') or "postgresql+asyncpg://repo_intel:repo_intel@localhost:5433/repo_intel?ssl=disable"
    print(f"Connecting to: {postgres_url}")
    
    # Create engine directly with the loaded URL
    engine = create_async_engine(postgres_url, echo=True)
    
    async with engine.begin() as conn:
        print("Running Base.metadata.create_all...")
        await conn.run_sync(Base.metadata.create_all)
        print("Done!")

if __name__ == "__main__":
    asyncio.run(main())
