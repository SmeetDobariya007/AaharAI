import asyncpg, asyncio, os
from dotenv import load_dotenv
load_dotenv()

async def main():
    c = await asyncpg.connect(
        host="localhost", port=5432, user="postgres",
        password=os.getenv("DB_PASSWORD"), database="calorie_tracker"
    )
    total = await c.fetchval("SELECT COUNT(*) FROM FoodItems")
    emb = await c.fetchval("SELECT COUNT(*) FROM FoodItems WHERE name_embedding IS NOT NULL")
    print(f"Total foods: {total}")
    print(f"With embeddings: {emb}")
    print(f"Without embeddings: {total - emb}")
    
    if total - emb > 0:
        # Show some foods without embeddings
        rows = await c.fetch(
            "SELECT id, name FROM FoodItems WHERE name_embedding IS NULL LIMIT 10"
        )
        print(f"\nSample foods missing embeddings:")
        for r in rows:
            print(f"  {r['id']}: {r['name']}")
    
    await c.close()

asyncio.run(main())
