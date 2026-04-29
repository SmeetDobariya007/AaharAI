-- Migration 003: Add pgvector extension and embedding support
-- This enables semantic similarity search for food matching using AI embeddings

-- Step 1: Install pgvector extension
-- Note: This requires pgvector to be installed on PostgreSQL server
-- For Windows: Download from https://github.com/pgvector/pgvector/releases
-- For Docker: Use postgres:16 image with pgvector

DO $$
BEGIN
    -- Check if extension exists
    IF NOT EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'vector') THEN
        CREATE EXTENSION vector;
        RAISE NOTICE '✅ pgvector extension created';
    ELSE
        RAISE NOTICE '✓ pgvector extension already exists';
    END IF;
END $$;

-- Step 2: Add embedding column to FoodItems table
-- Using vector(768) for Gemini text-embedding-004 dimensions

DO $$
BEGIN
    -- Add name_embedding column if it doesn't exist
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'fooditems' AND column_name = 'name_embedding'
    ) THEN
        ALTER TABLE FoodItems
        ADD COLUMN name_embedding vector(768);
        
        RAISE NOTICE '✅ Added name_embedding column';
    ELSE
        RAISE NOTICE '✓ name_embedding column already exists';
    END IF;
    
    -- Add description_embedding column if it doesn't exist
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'fooditems' AND column_name = 'description_embedding'
    ) THEN
        ALTER TABLE FoodItems
        ADD COLUMN description_embedding vector(768);
        
        RAISE NOTICE '✅ Added description_embedding column';
    ELSE
        RAISE NOTICE '✓ description_embedding column already exists';
    END IF;
END $$;

-- Step 3: Create index for fast vector similarity search
-- Using HNSW (Hierarchical Navigable Small World) algorithm for best performance

DO $$
BEGIN
    -- Create index on name_embedding if it doesn't exist
    IF NOT EXISTS (
        SELECT 1 FROM pg_indexes
        WHERE tablename = 'fooditems' AND indexname = 'fooditems_name_embedding_idx'
    ) THEN
        CREATE INDEX fooditems_name_embedding_idx ON FoodItems
        USING hnsw (name_embedding vector_cosine_ops);
        
        RAISE NOTICE '✅ Created HNSW index on name_embedding';
    ELSE
        RAISE NOTICE '✓ Index on name_embedding already exists';
    END IF;
    
    -- Create index on description_embedding if it doesn't exist  
    IF NOT EXISTS (
        SELECT 1 FROM pg_indexes
        WHERE tablename = 'fooditems' AND indexname = 'fooditems_description_embedding_idx'
    ) THEN
        CREATE INDEX fooditems_description_embedding_idx ON FoodItems
        USING hnsw (description_embedding vector_cosine_ops);
        
        RAISE NOTICE '✅ Created HNSW index on description_embedding';
    ELSE
        RAISE NOTICE '✓ Index on description_embedding already exists';
    END IF;
END $$;

-- Step 4: Add metadata columns for embedding management

DO $$
BEGIN
    -- Add embedding_created_at timestamp
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'fooditems' AND column_name = 'embedding_created_at'
    ) THEN
        ALTER TABLE FoodItems
        ADD COLUMN embedding_created_at TIMESTAMP;
        
        RAISE NOTICE '✅ Added embedding_created_at column';
    ELSE
        RAISE NOTICE '✓ embedding_created_at column already exists';
    END IF;
    
    -- Add embedding_model to track which model generated embeddings
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'fooditems' AND column_name = 'embedding_model'
    ) THEN
        ALTER TABLE FoodItems
        ADD COLUMN embedding_model VARCHAR(100) DEFAULT 'text-embedding-004';
        
        RAISE NOTICE '✅ Added embedding_model column';
    ELSE
        RAISE NOTICE '✓ embedding_model column already exists';
    END IF;
END $$;

-- Step 5: Create helper function for vector similarity search

CREATE OR REPLACE FUNCTION search_similar_foods(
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
        1 - (f.name_embedding <=> query_embedding) as similarity
    FROM FoodItems f
    WHERE f.name_embedding IS NOT NULL
    AND (1 - (f.name_embedding <=> query_embedding)) >= similarity_threshold
    ORDER BY f.name_embedding <=> query_embedding
    LIMIT match_limit;
END;
$$ LANGUAGE plpgsql;

RAISE NOTICE '✅ Created search_similar_foods() function';

-- Step 6: Show summary

DO $$
DECLARE
    total_foods int;
    foods_with_embeddings int;
BEGIN
    SELECT COUNT(*) INTO total_foods FROM FoodItems;
    SELECT COUNT(*) INTO foods_with_embeddings FROM FoodItems WHERE name_embedding IS NOT NULL;
    
    RAISE NOTICE '';
    RAISE NOTICE '========================================';
    RAISE NOTICE 'pgvector Migration Summary';
    RAISE NOTICE '========================================';
    RAISE NOTICE 'Total food items: %', total_foods;
    RAISE NOTICE 'Foods with embeddings: %', foods_with_embeddings;
    RAISE NOTICE 'Foods needing embeddings: %', total_foods - foods_with_embeddings;
    RAISE NOTICE '';
    RAISE NOTICE 'Next steps:';
    RAISE NOTICE '1. Run generate_embeddings.py to create embeddings';
    RAISE NOTICE '2. Test RAG lookup with vector similarity';
    RAISE NOTICE '3. Import USDA foods with embeddings';
    RAISE NOTICE '========================================';
END $$;
