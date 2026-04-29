"""Debug: Test one embedding end-to-end"""
import asyncpg, asyncio, os, numpy as np
from dotenv import load_dotenv
import google.generativeai as genai
from pgvector.asyncpg import register_vector

load_dotenv()
genai.configure(api_key=os.getenv("GOOGLE_API_KEY"))

async def main():
    # Step 1: Generate one embedding
    print("Step 1: Generating embedding for 'chicken breast'...")
    try:
        result = genai.embed_content(
            model='models/text-embedding-004',
            content='chicken breast, grilled, poultry',
            task_type="retrieval_document"
        )
        embedding = result['embedding']
        print(f"  ✅ Got embedding: {len(embedding)} dimensions")
        print(f"  First 5 values: {embedding[:5]}")
    except Exception as e:
        print(f"  ❌ Embedding failed: {e}")
        print(f"  Exception type: {type(e).__name__}")
        import traceback
        traceback.print_exc()
        return
    
    # Step 2: Store in database
    print("\nStep 2: Storing in database...")
    conn = await asyncpg.connect(
        host="localhost", port=5432, user="postgres",
        password=os.getenv("DB_PASSWORD"), database="calorie_tracker"
    )
    await register_vector(conn)
    
    # Get first food item
    food = await conn.fetchrow("SELECT id, name FROM FoodItems ORDER BY id LIMIT 1")
    print(f"  Target food: {food['name']} (id={food['id']})")
    
    vec = np.array(embedding, dtype=np.float32)
    print(f"  Vector shape: {vec.shape}, dtype: {vec.dtype}")
    
    try:
        await conn.execute("""
            UPDATE FoodItems 
            SET name_embedding = $1
            WHERE id = $2
        """, vec, food['id'])
        print("  ✅ Stored embedding successfully!")
    except Exception as e:
        print(f"  ❌ Storage failed: {e}")
        import traceback
        traceback.print_exc()
        
        # Try alternative: store as string
        print("\n  Trying alternative storage method...")
        try:
            vec_str = '[' + ','.join(str(x) for x in embedding) + ']'
            await conn.execute(f"""
                UPDATE FoodItems 
                SET name_embedding = $1::vector
                WHERE id = $2
            """, vec_str, food['id'])
            print("  ✅ Alternative method worked!")
        except Exception as e2:
            print(f"  ❌ Alternative also failed: {e2}")
    
    # Step 3: Verify
    print("\nStep 3: Verifying...")
    count = await conn.fetchval("SELECT COUNT(*) FROM FoodItems WHERE name_embedding IS NOT NULL")
    print(f"  Foods with embeddings: {count}")
    
    await conn.close()

asyncio.run(main())
