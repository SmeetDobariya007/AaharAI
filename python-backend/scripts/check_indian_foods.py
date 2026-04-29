"""Quick check: Indian food embeddings status"""
import asyncpg, asyncio, os, sys
sys.stdout.reconfigure(encoding='utf-8')
from dotenv import load_dotenv
load_dotenv()

async def main():
    c = await asyncpg.connect(
        host="localhost", port=5432, user="postgres",
        password=os.getenv("DB_PASSWORD"), database="calorie_tracker"
    )
    total = await c.fetchval("SELECT COUNT(*) FROM FoodItems")
    emb = await c.fetchval("SELECT COUNT(*) FROM FoodItems WHERE name_embedding IS NOT NULL")
    indian = await c.fetchval("SELECT COUNT(*) FROM FoodItems WHERE data_source = 'IFCT-IndianDB'")
    indian_emb = await c.fetchval("SELECT COUNT(*) FROM FoodItems WHERE data_source = 'IFCT-IndianDB' AND name_embedding IS NOT NULL")
    print(f"Total foods: {total}")
    print(f"With embeddings: {emb}")
    print(f"Indian foods: {indian}")
    print(f"Indian with embeddings: {indian_emb}")
    print(f"Indian without embeddings: {indian - indian_emb}")
    
    # Show some sample Indian foods
    rows = await c.fetch("""
        SELECT id, display_name, name_embedding IS NOT NULL as has_emb
        FROM FoodItems WHERE data_source = 'IFCT-IndianDB'
        ORDER BY id LIMIT 10
    """)
    print("\nSample Indian foods:")
    for r in rows:
        status = "+" if r['has_emb'] else "X"
        print(f"  [{status}] {r['id']}: {r['display_name']}")
    
    await c.close()

asyncio.run(main())
