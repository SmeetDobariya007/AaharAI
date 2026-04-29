import asyncpg, asyncio, os
from dotenv import load_dotenv
load_dotenv()

async def main():
    c = await asyncpg.connect(host='localhost', port=5432, user='postgres',
                              password=os.getenv('DB_PASSWORD'), database='calorie_tracker')
    
    # Add missing BMI columns to Users table
    columns_to_add = [
        ("height_cm", "NUMERIC(5,1)"),
        ("weight_kg", "NUMERIC(5,1)"),
        ("age", "INTEGER"),
        ("gender", "VARCHAR(10)"),
        ("activity_level", "VARCHAR(20) DEFAULT 'moderate'"),
        ("goal_type", "VARCHAR(20) DEFAULT 'maintenance'"),
        ("bmi", "NUMERIC(4,1)"),
        ("bmr", "INTEGER"),
        ("tdee", "INTEGER"),
        ("current_streak", "INTEGER DEFAULT 0"),
        ("longest_streak", "INTEGER DEFAULT 0"),
        ("last_log_date", "DATE"),
    ]
    
    for col_name, col_type in columns_to_add:
        exists = await c.fetchval("""
            SELECT EXISTS (SELECT 1 FROM information_schema.columns
            WHERE table_name='users' AND column_name=$1)
        """, col_name)
        if not exists:
            await c.execute(f"ALTER TABLE Users ADD COLUMN {col_name} {col_type}")
            print(f"  Added {col_name} ({col_type})")
        else:
            print(f"  {col_name} already exists")
    
    # Show final schema
    cols = await c.fetch("""
        SELECT column_name, data_type FROM information_schema.columns
        WHERE table_name='users' ORDER BY ordinal_position
    """)
    print(f"\nUsers table: {len(cols)} columns")
    for col in cols:
        print(f"  {col['column_name']}: {col['data_type']}")
    
    await c.close()
    print("\nDone!")

asyncio.run(main())
