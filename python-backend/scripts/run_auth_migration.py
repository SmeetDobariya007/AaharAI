"""Run auth migration with BMI-based smart goals support"""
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
        # 1. Create Users table with BMI fields
        print("1. Creating Users table...")
        await conn.execute("""
            CREATE TABLE IF NOT EXISTS Users (
                id SERIAL PRIMARY KEY,
                email VARCHAR(255) UNIQUE NOT NULL,
                password_hash VARCHAR(255) NOT NULL,
                name VARCHAR(255),
                
                -- Body metrics for BMI calculation
                height_cm NUMERIC(5,1),         -- e.g. 175.5
                weight_kg NUMERIC(5,1),          -- e.g. 72.3
                age INTEGER,
                gender VARCHAR(10),              -- male, female, other
                activity_level VARCHAR(20) DEFAULT 'moderate',  -- sedentary, light, moderate, active, very_active
                
                -- Goal type (locks calorie/macro targets)
                goal_type VARCHAR(20) DEFAULT 'maintenance',    -- fat_loss, muscle_gain, maintenance, lean_bulk
                
                -- Auto-calculated from BMI + goal (locked)
                bmi NUMERIC(4,1),
                bmr INTEGER,                     -- Basal Metabolic Rate
                tdee INTEGER,                    -- Total Daily Energy Expenditure
                daily_calorie_goal INTEGER DEFAULT 2000,
                protein_goal_g INTEGER DEFAULT 50,
                carb_goal_g INTEGER DEFAULT 250,
                fat_goal_g INTEGER DEFAULT 70,
                
                -- Tracking
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                last_login TIMESTAMP,
                is_active BOOLEAN DEFAULT TRUE,
                
                -- Streak
                current_streak INTEGER DEFAULT 0,
                longest_streak INTEGER DEFAULT 0,
                last_log_date DATE
            );
        """)
        print("  OK: Users table created")
        
        # 2. Create UserCorrections table
        print("2. Creating UserCorrections table...")
        await conn.execute("""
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
        """)
        print("  OK: UserCorrections table created")
        
        # 3. Create BarcodeCache table
        print("3. Creating BarcodeCache table...")
        await conn.execute("""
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
        """)
        print("  OK: BarcodeCache table created")
        
        # 4. Ensure DailyLogs has user_id column
        print("4. Checking DailyLogs.user_id...")
        has_user_id = await conn.fetchval("""
            SELECT EXISTS (
                SELECT 1 FROM information_schema.columns
                WHERE table_name = 'dailylogs' AND column_name = 'user_id'
            )
        """)
        if not has_user_id:
            await conn.execute("ALTER TABLE DailyLogs ADD COLUMN user_id INTEGER REFERENCES Users(id)")
            print("  OK: Added user_id to DailyLogs")
        else:
            print("  OK: user_id already exists")
        
        # 5. Create indexes
        print("5. Creating indexes...")
        await conn.execute("CREATE INDEX IF NOT EXISTS idx_users_email ON Users(email)")
        await conn.execute("CREATE INDEX IF NOT EXISTS idx_corrections_user ON UserCorrections(user_id)")
        await conn.execute("CREATE INDEX IF NOT EXISTS idx_barcode_cache ON BarcodeCache(barcode)")
        print("  OK: Indexes created")
        
        # 6. Insert default user
        print("6. Creating default user...")
        await conn.execute("""
            INSERT INTO Users (email, name, password_hash, height_cm, weight_kg, age, gender, goal_type)
            VALUES ('default@calai.local', 'Default User', 'N/A', 170, 70, 25, 'male', 'maintenance')
            ON CONFLICT (email) DO NOTHING
        """)
        print("  OK: Default user created")
        
        # Summary
        users = await conn.fetchval("SELECT COUNT(*) FROM Users")
        foods = await conn.fetchval("SELECT COUNT(*) FROM FoodItems")
        print(f"\n{'='*50}")
        print(f"Auth migration complete!")
        print(f"  Users: {users}")
        print(f"  Foods: {foods}")
        print(f"{'='*50}")
        
    finally:
        await conn.close()

asyncio.run(main())
