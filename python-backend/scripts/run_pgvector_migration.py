"""Run pgvector migration via Python (since psql not available on PATH)"""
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
        # Step 1: Create pgvector extension
        print("Step 1: Creating pgvector extension...")
        try:
            await conn.execute("CREATE EXTENSION IF NOT EXISTS vector")
            print("  ✅ pgvector extension created!")
        except Exception as e:
            print(f"  ❌ Failed to create extension: {e}")
            print("  Make sure vector.dll is in PostgreSQL lib directory")
            return
        
        # Verify
        row = await conn.fetchrow("SELECT extname, extversion FROM pg_extension WHERE extname = 'vector'")
        print(f"  Version: {row['extversion']}")
        
        # Step 2: Add name_embedding column
        print("\nStep 2: Adding vector embedding column...")
        exists = await conn.fetchval("""
            SELECT EXISTS (
                SELECT 1 FROM information_schema.columns
                WHERE table_name = 'fooditems' AND column_name = 'name_embedding'
            )
        """)
        
        if not exists:
            await conn.execute("ALTER TABLE FoodItems ADD COLUMN name_embedding vector(768)")
            print("  ✅ Added name_embedding column (768 dimensions)")
        else:
            # Check if it's already a vector type or just exists
            col_type = await conn.fetchval("""
                SELECT data_type FROM information_schema.columns
                WHERE table_name = 'fooditems' AND column_name = 'name_embedding'
            """)
            if col_type == 'USER-DEFINED':
                print("  ✅ name_embedding column already exists (vector type)")
            else:
                # Drop and recreate as vector type
                print(f"  ⚠️ name_embedding exists but type is '{col_type}', converting to vector...")
                await conn.execute("ALTER TABLE FoodItems DROP COLUMN name_embedding")
                await conn.execute("ALTER TABLE FoodItems ADD COLUMN name_embedding vector(768)")
                print("  ✅ Converted to vector(768)")
        
        # Step 3: Create HNSW index
        print("\nStep 3: Creating HNSW index for fast similarity search...")
        idx_exists = await conn.fetchval("""
            SELECT EXISTS (
                SELECT 1 FROM pg_indexes
                WHERE tablename = 'fooditems' AND indexname = 'fooditems_name_embedding_idx'
            )
        """)
        
        if not idx_exists:
            await conn.execute("""
                CREATE INDEX fooditems_name_embedding_idx ON FoodItems
                USING hnsw (name_embedding vector_cosine_ops)
            """)
            print("  ✅ Created HNSW index (cosine similarity)")
        else:
            print("  ✅ HNSW index already exists")
        
        # Step 4: Create vector search function
        print("\nStep 4: Creating vector search function...")
        await conn.execute("""
            CREATE OR REPLACE FUNCTION search_similar_foods_vector(
                query_embedding vector(768),
                match_limit int DEFAULT 5,
                similarity_threshold float DEFAULT 0.5
            )
            RETURNS TABLE (
                food_id int,
                food_name varchar,
                display_name varchar,
                data_source varchar,
                similarity float
            ) AS $$
            BEGIN
                RETURN QUERY
                SELECT 
                    f.id,
                    f.name,
                    f.display_name,
                    f.data_source,
                    (1 - (f.name_embedding <=> query_embedding))::float as similarity
                FROM FoodItems f
                WHERE f.name_embedding IS NOT NULL
                AND (1 - (f.name_embedding <=> query_embedding)) >= similarity_threshold
                ORDER BY f.name_embedding <=> query_embedding
                LIMIT match_limit;
            END;
            $$ LANGUAGE plpgsql;
        """)
        print("  ✅ Created search_similar_foods_vector() function")
        
        # Summary
        total = await conn.fetchval("SELECT COUNT(*) FROM FoodItems")
        with_emb = await conn.fetchval("SELECT COUNT(*) FROM FoodItems WHERE name_embedding IS NOT NULL")
        
        print("\n" + "=" * 50)
        print("✅ pgvector Migration Complete!")
        print(f"   Total foods: {total}")
        print(f"   With embeddings: {with_emb}")
        print(f"   Needing embeddings: {total - with_emb}")
        print("=" * 50)
        print("\nNext: Run generate_embeddings.py to create embeddings!")
        
    finally:
        await conn.close()

asyncio.run(main())
