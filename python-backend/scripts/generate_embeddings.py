"""Generate embeddings for all Indian foods that are missing embeddings"""
import asyncio
import os
import numpy as np
import asyncpg
from dotenv import load_dotenv
from google import genai
from pgvector.asyncpg import register_vector

load_dotenv()

EMBEDDING_MODEL = 'gemini-embedding-001'
client = genai.Client(api_key=os.getenv("GOOGLE_API_KEY"))

async def generate_embeddings():
    pool = await asyncpg.create_pool(
        host=os.getenv("DB_HOST", "localhost"),
        port=int(os.getenv("DB_PORT", 5432)),
        user=os.getenv("DB_USER", "postgres"),
        password=os.getenv("DB_PASSWORD"),
        database=os.getenv("DB_DATABASE", "calorie_tracker"),
        min_size=2, max_size=5,
        init=register_vector,
    )

    async with pool.acquire() as conn:
        # Register pgvector
        await conn.execute("CREATE EXTENSION IF NOT EXISTS vector")
        
        rows = await conn.fetch("""
            SELECT id, name, display_name, food_category
            FROM FoodItems
            WHERE name_embedding IS NULL
        """)

        if not rows:
            print("✅ All foods already have embeddings!")
            return

        print(f"🔮 Generating embeddings for {len(rows)} foods...")
        count = 0
        errors = 0

        for row in rows:
            text = f"{row['display_name']} {row['food_category']} {row['name'].replace('_', ' ')}"
            try:
                result = client.models.embed_content(
                    model=EMBEDDING_MODEL,
                    contents=text,
                )
                embedding = result.embeddings[0].values
                vec = np.array(embedding, dtype=np.float32)

                await conn.execute(
                    "UPDATE FoodItems SET name_embedding = $1 WHERE id = $2",
                    vec, row['id']
                )
                count += 1
                if count % 25 == 0:
                    print(f"   ... {count}/{len(rows)} done")
                    await asyncio.sleep(1)  # Rate limiting
            except Exception as e:
                errors += 1
                if errors <= 3:
                    print(f"   ⚠️ Error for {row['display_name']}: {e}")
                await asyncio.sleep(0.5)

        print(f"✅ Generated {count} embeddings ({errors} errors)")

    await pool.close()

asyncio.run(generate_embeddings())
