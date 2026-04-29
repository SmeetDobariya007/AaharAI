-- Migration 003: Text-based RAG (pgvector optional upgrade later)
-- This enables food matching using PostgreSQL text search
-- pgvector can be added later for semantic similarity

-- NOTE: This migration works WITHOUT pgvector installation
-- It provides basic text matching that works immediately

-- Step 1: Create helper function for text-based similarity search
-- This uses PostgreSQL's built-in similarity() function

CREATE OR REPLACE FUNCTION search_similar_foods_text(
    query_text TEXT,
    match_limit INT DEFAULT 5,
    similarity_threshold FLOAT DEFAULT 0.3
)
RETURNS TABLE (
    food_id INT,
    food_name VARCHAR,
    display_name VARCHAR,
    data_source VARCHAR,
    similarity FLOAT
) AS $$
BEGIN
    RETURN QUERY
    WITH food_scores AS (
        SELECT 
            f.id,
            f.name,
            f.display_name,
            f.data_source,
            -- Calculate similarity using multiple methods
            GREATEST(
                -- Method 1: Direct similarity on name
                similarity(LOWER(f.name), LOWER(query_text)),
                -- Method 2: Direct similarity on display_name
                similarity(LOWER(COALESCE(f.display_name, f.name)), LOWER(query_text)),
                -- Method 3: Word overlap (simple but effective)
                CASE 
                    WHEN LOWER(f.name) LIKE '%' || LOWER(query_text) || '%' 
                    OR LOWER(COALESCE(f.display_name, f.name)) LIKE '%' || LOWER(query_text) || '%'
                    THEN 0.8
                    ELSE 0.0
                END
            ) AS score
        FROM FoodItems f
    )
    SELECT 
        food_scores.id::INT,
        food_scores.name::VARCHAR,
        food_scores.display_name::VARCHAR,
        food_scores.data_source::VARCHAR,
        food_scores.score::FLOAT
    FROM food_scores
    WHERE food_scores.score >= similarity_threshold
    ORDER BY food_scores.score DESC, food_scores.name
    LIMIT match_limit;
END;
$$ LANGUAGE plpgsql;

-- Step 2: Ensure pg_trgm extension for similarity()
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- Step 3: Create index for faster text search
CREATE INDEX IF NOT EXISTS fooditems_name_trgm_idx ON FoodItems USING gin (name gin_trgm_ops);
CREATE INDEX IF NOT EXISTS fooditems_display_name_trgm_idx ON FoodItems USING gin (display_name gin_trgm_ops);

-- Step 4: Add metadata columns for future pgvector upgrade
DO $$
BEGIN
    -- Add placeholder for embedding timestamp
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'fooditems' AND column_name = 'embedding_created_at'
    ) THEN
        ALTER TABLE FoodItems
        ADD COLUMN embedding_created_at TIMESTAMP;
        
        RAISE NOTICE '✅ Added embedding_created_at column (for future pgvector)';
    ELSE
        RAISE NOTICE '✓ embedding_created_at column already exists';
    END IF;
    
    -- Add placeholder for embedding model
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'fooditems' AND column_name = 'embedding_model'
    ) THEN
        ALTER TABLE FoodItems
        ADD COLUMN embedding_model VARCHAR(100);
        
        RAISE NOTICE '✅ Added embedding_model column (for future pgvector)';
    ELSE
        RAISE NOTICE '✓ embedding_model column already exists';
    END IF;
END $$;

-- Step 5: Test the text search function
DO $$
DECLARE
    test_result RECORD;
    result_count INT := 0;
BEGIN
    RAISE NOTICE '';
    RAISE NOTICE '========================================';
    RAISE NOTICE 'Testing Text-Based Food Search';
    RAISE NOTICE '========================================';
    
    -- Test search
    RAISE NOTICE '';
    RAISE NOTICE 'Query: "chicken"';
    FOR test_result IN 
        SELECT * FROM search_similar_foods_text('chicken', 3, 0.3)
    LOOP
        result_count := result_count + 1;
        RAISE NOTICE '  %. % (similarity: %)', 
            result_count, 
            test_result.display_name, 
            ROUND(test_result.similarity::numeric, 3);
    END LOOP;
    
    IF result_count = 0 THEN
        RAISE NOTICE '  (no matches found - this is OK for initial test)';
    END IF;
    
    RAISE NOTICE '';
    RAISE NOTICE '========================================';
    RAISE NOTICE 'Migration Summary';
    RAISE NOTICE '========================================';
    RAISE NOTICE '✅ Text-based RAG is ready!';
    RAISE NOTICE '✅ Can match foods using text similarity';
    RAISE NOTICE '⏳ pgvector can be added later for better matching';
    RAISE NOTICE '';
    RAISE NOTICE 'Next steps:';
    RAISE NOTICE '1. Test food analysis endpoint';
    RAISE NOTICE '2. See how well text matching works';
    RAISE NOTICE '3. Add pgvector when ready for semantic search';
    RAISE NOTICE '========================================';
END $$;
