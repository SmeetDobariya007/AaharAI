"""Add per_amount_g and data_source columns to FoodNutrientValues, then import Indian foods"""
import asyncio
import asyncpg
import os
from dotenv import load_dotenv

load_dotenv()

async def migrate_and_import():
    conn = await asyncpg.connect(
        host=os.getenv("DB_HOST", "localhost"),
        port=int(os.getenv("DB_PORT", 5432)),
        user=os.getenv("DB_USER", "postgres"),
        password=os.getenv("DB_PASSWORD"),
        database=os.getenv("DB_DATABASE", "calorie_tracker"),
    )

    # Add columns if missing
    try:
        await conn.execute("ALTER TABLE FoodNutrientValues ADD COLUMN IF NOT EXISTS per_amount_g FLOAT DEFAULT 100")
        print("✅ Added per_amount_g column")
    except Exception as e:
        print(f"  per_amount_g: {e}")

    try:
        await conn.execute("ALTER TABLE FoodNutrientValues ADD COLUMN IF NOT EXISTS data_source VARCHAR(50)")
        print("✅ Added data_source column")
    except Exception as e:
        print(f"  data_source: {e}")

    count = await conn.fetchval("SELECT COUNT(*) FROM FoodItems")
    print(f"📊 Current food items in database: {count}")
    await conn.close()

asyncio.run(migrate_and_import())
