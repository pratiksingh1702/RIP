import os
import sys
import asyncio
from dotenv import load_dotenv

load_dotenv(os.path.abspath(".env"))

sys.path.insert(0, os.path.abspath("."))
sys.path.insert(0, os.path.abspath("gateway"))

from gateway.core.oauth import ensure_oauth_providers
from gateway.storage.database import ensure_storage_schema

async def main():
    print(f"POSTGRES_URL from env: {os.getenv('POSTGRES_URL')}")
    await ensure_storage_schema()
    await ensure_oauth_providers()
    print("Database tables and OAuth providers initialized successfully!")

if __name__ == "__main__":
    asyncio.run(main())
