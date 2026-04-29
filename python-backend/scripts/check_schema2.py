import asyncpg, asyncio, os
from dotenv import load_dotenv
load_dotenv()

async def main():
    c = await asyncpg.connect(host='localhost', port=5432, user='postgres',
                              password=os.getenv('DB_PASSWORD'), database='calorie_tracker')
    
    tables = await c.fetch("""
        SELECT table_name FROM information_schema.tables 
        WHERE table_schema='public' ORDER BY table_name
    """)
    print("All tables:")
    for t in tables:
        print(f"  {t['table_name']}")
    
    # Check food items columns
    cols = await c.fetch("""
        SELECT column_name FROM information_schema.columns 
        WHERE table_name='fooditems' ORDER BY ordinal_position
    """)
    print(f"\nfooditems columns: {[c['column_name'] for c in cols]}")
    
    await c.close()

asyncio.run(main())
