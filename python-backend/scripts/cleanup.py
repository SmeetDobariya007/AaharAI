import asyncpg, asyncio, os
from dotenv import load_dotenv
load_dotenv()

async def main():
    c = await asyncpg.connect(host='localhost', port=5432, user='postgres',
                              password=os.getenv('DB_PASSWORD'), database='calorie_tracker')
    await c.execute("DELETE FROM Users WHERE email = 'test@example.com'")
    print("Cleaned test user")
    await c.close()

asyncio.run(main())
