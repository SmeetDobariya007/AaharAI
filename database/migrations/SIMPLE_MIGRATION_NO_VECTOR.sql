-- ============================================================
-- CalAI Migration - WITHOUT pgvector (Works Immediately!)
-- Database: calorie_tracker
-- This version skips vector embeddings - you can add them later
-- ============================================================
ROLLBACK;
BEGIN;

-- ============================================================
-- STEP 1: Add Basic Columns to FoodItems
-- ============================================================

DO $$
BEGIN
    -- data_source column
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'fooditems' AND column_name = 'data_source'
    ) THEN
        ALTER TABLE FoodItems ADD COLUMN data_source VARCHAR(50) DEFAULT 'manual';
        RAISE NOTICE '✅ Added data_source column';
    ELSE
        RAISE NOTICE '⏭️  data_source column already exists';
    END IF;
    
    -- source_priority column
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'fooditems' AND column_name = 'source_priority'
    ) THEN
        ALTER TABLE FoodItems ADD COLUMN source_priority INTEGER DEFAULT 4;
        RAISE NOTICE '✅ Added source_priority column';
    ELSE
        RAISE NOTICE '⏭️  source_priority column already exists';
    END IF;
    
    -- fdcId column
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'fooditems' AND column_name = 'fdcid'
    ) THEN
        ALTER TABLE FoodItems ADD COLUMN fdcId INTEGER;
        RAISE NOTICE '✅ Added fdcId column';
    ELSE
        RAISE NOTICE '⏭️  fdcId column already exists';
    END IF;
    
    -- verified column
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'fooditems' AND column_name = 'verified'
    ) THEN
        ALTER TABLE FoodItems ADD COLUMN verified BOOLEAN DEFAULT FALSE;
        RAISE NOTICE '✅ Added verified column';
    ELSE
        RAISE NOTICE '⏭️  verified column already exists';
    END IF;
    
    -- barcode column
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'fooditems' AND column_name = 'barcode'
    ) THEN
        ALTER TABLE FoodItems ADD COLUMN barcode VARCHAR(50);
        RAISE NOTICE '✅ Added barcode column';
    ELSE
        RAISE NOTICE '⏭️  barcode column already exists';
    END IF;
END $$;

-- Create basic indexes
CREATE INDEX IF NOT EXISTS idx_fooditems_data_source ON FoodItems(data_source);
CREATE INDEX IF NOT EXISTS idx_fooditems_verified ON FoodItems(verified) WHERE verified = TRUE;
CREATE INDEX IF NOT EXISTS idx_fooditems_barcode ON FoodItems(barcode) WHERE barcode IS NOT NULL;

-- ============================================================
-- STEP 2: Create Users Table
-- ============================================================

DO $$
BEGIN
    CREATE TABLE IF NOT EXISTS Users (
        id SERIAL PRIMARY KEY,
        email VARCHAR(255) UNIQUE NOT NULL,
        password_hash VARCHAR(255) NOT NULL,
        name VARCHAR(255),
        daily_calorie_goal INTEGER DEFAULT 2000,
        protein_goal_g INTEGER DEFAULT 50,
        carb_goal_g INTEGER DEFAULT 250,
        fat_goal_g INTEGER DEFAULT 70,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        last_login TIMESTAMP,
        is_active BOOLEAN DEFAULT TRUE,
        subscription_tier VARCHAR(20) DEFAULT 'free',
        subscription_expires_at TIMESTAMP
    );

    CREATE INDEX IF NOT EXISTS idx_users_email ON Users(email);
    CREATE INDEX IF NOT EXISTS idx_users_created_at ON Users(created_at);
    RAISE NOTICE '✅ Created Users table';

    INSERT INTO Users (email, name, password_hash)
    VALUES ('default@calai.local', 'Default User', 'N/A')
    ON CONFLICT (email) DO NOTHING;
    RAISE NOTICE '✅ Created default user';
END $$;

-- ============================================================
-- STEP 3: Update DailyLogs Table
-- ============================================================

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'dailylogs' AND column_name = 'user_id'
    ) THEN
        ALTER TABLE DailyLogs ADD COLUMN user_id INTEGER REFERENCES Users(id) ON DELETE CASCADE;
        RAISE NOTICE '✅ Added user_id to DailyLogs';
        
        UPDATE DailyLogs 
        SET user_id = (SELECT id FROM Users WHERE email = 'default@calai.local' LIMIT 1)
        WHERE user_id IS NULL;
    ELSE
        RAISE NOTICE '⏭️  user_id already exists in DailyLogs';
    END IF;
END $$;

-- ============================================================
-- STEP 4: Create UserCorrections Table
-- ============================================================

DO $$
BEGIN
    CREATE TABLE IF NOT EXISTS UserCorrections (
        id SERIAL PRIMARY KEY,
        user_id INTEGER REFERENCES Users(id) ON DELETE CASCADE,
        food_item_id INTEGER REFERENCES FoodItems(id) ON DELETE SET NULL,
        ai_detected_name VARCHAR(255),
        ai_confidence NUMERIC(3,2),
        corrected_name VARCHAR(255),
        corrected_quantity VARCHAR(100),
        image_hash VARCHAR(64),
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        used_for_training BOOLEAN DEFAULT FALSE
    );

    CREATE INDEX IF NOT EXISTS idx_user_corrections_user ON UserCorrections(user_id);
    RAISE NOTICE '✅ Created UserCorrections table';
END $$;

-- ============================================================
-- STEP 5: Create BarcodeCache Table
-- ============================================================

DO $$
BEGIN
    CREATE TABLE IF NOT EXISTS BarcodeCache (
        id SERIAL PRIMARY KEY,
        barcode VARCHAR(50) UNIQUE NOT NULL,
        food_item_id INTEGER REFERENCES FoodItems(id) ON DELETE CASCADE,
        source VARCHAR(50) NOT NULL,
        cached_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        last_accessed TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        access_count INTEGER DEFAULT 1,
        expires_at TIMESTAMP
    );

    CREATE INDEX IF NOT EXISTS idx_barcode_cache_barcode ON BarcodeCache(barcode);
    RAISE NOTICE '✅ Created BarcodeCache table';
END $$;

COMMIT;

-- Show summary
SELECT 
    '✅ MIGRATION COMPLETE (WITHOUT PGVECTOR)!' as status,
    (SELECT count(*) FROM FoodItems) as total_foods,
    (SELECT count(*) FROM Users) as total_users,
    (SELECT count(*) FROM BarcodeCache) as cached_barcodes;
