import asyncio, asyncpg

async def main():
    conn = await asyncpg.connect('postgresql://postgres:postgres@localhost:5432/calorie_tracker')
    rows = await conn.fetch('''
        SELECT id, name, email, bmi, bmr, tdee, daily_calorie_goal, 
               protein_goal_g, carb_goal_g, fat_goal_g, 
               height_cm, weight_kg, age, gender, activity_level, goal_type
        FROM Users ORDER BY id DESC LIMIT 3
    ''')
    for r in rows:
        d = dict(r)
        print(f"User: {d['name']} ({d['email']})")
        print(f"  BMI: {d['bmi']} (type: {type(d['bmi']).__name__})")
        print(f"  Height: {d['height_cm']}, Weight: {d['weight_kg']}, Age: {d['age']}")
        print(f"  Goals: cal={d['daily_calorie_goal']}, p={d['protein_goal_g']}, c={d['carb_goal_g']}, f={d['fat_goal_g']}")
        print(f"  TDEE: {d['tdee']}, BMR: {d['bmr']}")
        print()
    await conn.close()

asyncio.run(main())
