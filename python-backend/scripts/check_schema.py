"""Quick check of actual database schema before importing"""
import asyncpg, asyncio, os
from dotenv import load_dotenv
load_dotenv()

DB_CONFIG = {
    "host": os.getenv("DB_HOST", "localhost"),
    "port": int(os.getenv("DB_PORT", 5432)),
    "user": os.getenv("DB_USER", "postgres"),
    "password": os.getenv("DB_PASSWORD"),
    "database": os.getenv("DB_DATABASE", "calorie_tracker"),
}

async def main():
    conn = await asyncpg.connect(**DB_CONFIG)
    try:
        # Check FoodItems columns
        print("=== FoodItems Table ===")
        rows = await conn.fetch("""
            SELECT column_name, data_type 
            FROM information_schema.columns 
            WHERE table_name = 'fooditems' 
            ORDER BY ordinal_position
        """)
        for r in rows:
            print(f"  {r['column_name']:<30} {r['data_type']}")
        
        print(f"\n  Total columns: {len(rows)}")
        
        # Check Nutrients columns
        print("\n=== Nutrients Table ===")
        rows = await conn.fetch("""
            SELECT column_name, data_type 
            FROM information_schema.columns 
            WHERE table_name = 'nutrients' 
            ORDER BY ordinal_position
        """)
        for r in rows:
            print(f"  {r['column_name']:<30} {r['data_type']}")
        
        if not rows:
            print("  ❌ Nutrients table does NOT exist!")
        else:
            print(f"\n  Total columns: {len(rows)}")
        
        # Check FoodNutrientValues columns
        print("\n=== FoodNutrientValues Table ===")
        rows = await conn.fetch("""
            SELECT column_name, data_type 
            FROM information_schema.columns 
            WHERE table_name = 'foodnutrientvalues' 
            ORDER BY ordinal_position
        """)
        for r in rows:
            print(f"  {r['column_name']:<30} {r['data_type']}")
        
        if not rows:
            print("  ❌ FoodNutrientValues table does NOT exist!")
        else:
            print(f"\n  Total columns: {len(rows)}")
        
        # Check existing food count
        count = await conn.fetchval("SELECT COUNT(*) FROM FoodItems")
        print(f"\n=== Current Data ===")
        print(f"  Total FoodItems: {count}")
        
        # Check existing nutrients
        try:
            ncount = await conn.fetchval("SELECT COUNT(*) FROM Nutrients")
            print(f"  Total Nutrients: {ncount}")
            sample = await conn.fetch("SELECT * FROM Nutrients LIMIT 5")
            for s in sample:
                print(f"    {dict(s)}")
        except:
            print("  Nutrients table not accessible")
        
    finally:
        await conn.close()

asyncio.run(main())
