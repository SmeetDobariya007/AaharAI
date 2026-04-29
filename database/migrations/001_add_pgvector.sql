-- Migration 001: Add pgvector extension and embeddings support
-- Run this migration on your PostgreSQL database

-- Enable pgvector extension for vector similarity search
CREATE EXTENSION IF NOT EXISTS vector;

-- Add embedding column to FoodItems table
DO $$ 
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'fooditems' AND column_name = 'name_embedding'
    ) THEN
        ALTER TABLE FoodItems ADD COLUMN name_embedding vector(1536);
    END IF;
END $$;

-- Add metadata columns for data source tracking
ALTER TABLE FoodItems 
    ADD COLUMN IF NOT EXISTS data_source VARCHAR(50) DEFAULT 'manual',
    ADD COLUMN IF NOT EXISTS source_priority INTEGER DEFAULT 4,
    ADD COLUMN IF NOT EXISTS fdcId INTEGER UNIQUE,
    ADD COLUMN IF NOT EXISTS verified BOOLEAN DEFAULT FALSE;

-- Create index for fast vector similarity search
-- Using ivfflat for approximate nearest neighbor search
CREATE INDEX IF NOT EXISTS fooditems_embedding_idx 
ON FoodItems USING ivfflat (name_embedding vector_cosine_ops)
WITH (lists = 100);

-- Create index on data source for filtering
CREATE INDEX IF NOT EXISTS idx_fooditems_data_source 
ON FoodItems(data_source);

-- Create index on verified flag
CREATE INDEX IF NOT EXISTS idx_fooditems_verified 
ON FoodItems(verified) WHERE verified = TRUE;

-- Add comments for documentation
COMMENT ON COLUMN FoodItems.name_embedding IS 'OpenAI text-embedding-3-small vector (1536 dimensions)';
COMMENT ON COLUMN FoodItems.data_source IS 'Source: USDA, OpenFoodFacts, Nutritionix, AI, manual';
COMMENT ON COLUMN FoodItems.source_priority IS 'Priority: 1=USDA (highest), 2=Nutritionix, 3=OpenFoodFacts, 4=AI estimate, 5=manual';
COMMENT ON COLUMN FoodItems.fdcId IS 'USDA FoodData Central ID for reference';
COMMENT ON COLUMN FoodItems.verified IS 'Whether nutrition data has been manually verified';

-- Show summary
SELECT 
    'Migration 001 completed' as status,
    count(*) as total_foods,
    count(name_embedding) as foods_with_embeddings,
    count(DISTINCT data_source) as unique_sources
FROM FoodItems;
