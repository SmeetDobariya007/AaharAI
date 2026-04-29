-- Migration 002: Add Users table and authentication support

-- Create Users table
CREATE TABLE IF NOT EXISTS Users (
    id SERIAL PRIMARY KEY,
    email VARCHAR(255) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    name VARCHAR(255),
    
    -- Goals and preferences
    daily_calorie_goal INTEGER DEFAULT 2000,
    protein_goal_g INTEGER DEFAULT 50,
    carb_goal_g INTEGER DEFAULT 250,
    fat_goal_g INTEGER DEFAULT 70,
    
    -- Tracking
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_login TIMESTAMP,
    is_active BOOLEAN DEFAULT TRUE,
    
    -- Premium features
    subscription_tier VARCHAR(20) DEFAULT 'free',
    subscription_expires_at TIMESTAMP,
    
    CONSTRAINT valid_email CHECK (email ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z]{2,}$')
);

-- Add user_id foreign key to DailyLogs if not exists
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.table_constraints 
        WHERE constraint_name = 'fk_user_dailylog'
    ) THEN
        ALTER TABLE DailyLogs 
        ADD CONSTRAINT fk_user_dailylog 
        FOREIGN KEY (user_id) REFERENCES Users(id) ON DELETE CASCADE;
    END IF;
END $$;

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_users_email ON Users(email);
CREATE INDEX IF NOT EXISTS idx_users_created_at ON Users(created_at);

-- Create user_corrections table for feedback loop
CREATE TABLE IF NOT EXISTS UserCorrections (
    id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES Users(id) ON DELETE CASCADE,
    food_item_id INTEGER REFERENCES FoodItems(id) ON DELETE SET NULL,
    
    -- What the AI detected
    ai_detected_name VARCHAR(255),
    ai_confidence NUMERIC(3,2),
    
    -- User's correction
    corrected_name VARCHAR(255),
    corrected_quantity VARCHAR(100),
    
    -- Metadata
    image_hash VARCHAR(64),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    -- For retraining
    used_for_training BOOLEAN DEFAULT FALSE
);

CREATE INDEX IF NOT EXISTS idx_user_corrections_user ON UserCorrections(user_id);
CREATE INDEX IF NOT EXISTS idx_user_corrections_training ON UserCorrections(used_for_training) WHERE used_for_training = FALSE;

-- Create barcode_cache table
CREATE TABLE IF NOT EXISTS BarcodeCache (
    id SERIAL PRIMARY KEY,
    barcode VARCHAR(50) UNIQUE NOT NULL,
    food_item_id INTEGER REFERENCES FoodItems(id) ON DELETE CASCADE,
    
    -- Source tracking
    source VARCHAR(50) NOT NULL, -- 'OpenFoodFacts', 'Nutritionix', etc.
    
    -- Cache metadata
    cached_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_accessed TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    access_count INTEGER DEFAULT 1,
    
    -- Data freshness
    expires_at TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_barcode_cache_barcode ON BarcodeCache(barcode);
CREATE INDEX IF NOT EXISTS idx_barcode_cache_food ON BarcodeCache(food_item_id);

-- Insert a default user for existing data
INSERT INTO Users (email, name, password_hash)
VALUES ('default@calai.local', 'Default User', 'N/A')
ON CONFLICT (email) DO NOTHING;

-- Update existing DailyLogs to use default user
UPDATE DailyLogs 
SET user_id = (SELECT id FROM Users WHERE email = 'default@calai.local' LIMIT 1)
WHERE user_id IS NULL OR user_id = 1;

-- Show summary
SELECT 
    'Migration 002 completed' as status,
    (SELECT count(*) FROM Users) as total_users,
    (SELECT count(*) FROM UserCorrections) as total_corrections,
    (SELECT count(*) FROM BarcodeCache) as cached_barcodes;
