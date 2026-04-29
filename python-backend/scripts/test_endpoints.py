"""Clean endpoint test - one endpoint at a time with clear output"""
import requests, json

BASE = "http://localhost:8000"

# Test 1: Stats
print("=== /stats ===")
r = requests.get(f"{BASE}/stats")
print(json.dumps(r.json(), indent=2))

# Test 2: Search food
print("\n=== /search-food?query=scrambled eggs ===")
r = requests.get(f"{BASE}/search-food", params={"query": "scrambled eggs", "limit": 3})
data = r.json()
for item in data['results']:
    n = item.get('nutrition')
    print(f"  {item['display_name'][:55]}")
    print(f"    source={item['data_source']}, sim={item['similarity']}")
    if n:
        print(f"    {n['calories']:.0f} kcal | {n['protein']:.1f}g P | {n['carbohydrates']:.1f}g C | {n['fat']:.1f}g F")

# Test 3: Search ketchup (OFF product)
print("\n=== /search-food?query=ketchup ===")
r = requests.get(f"{BASE}/search-food", params={"query": "ketchup", "limit": 3})
data = r.json()
for item in data['results']:
    n = item.get('nutrition')
    print(f"  {item['display_name'][:55]}")
    print(f"    source={item['data_source']}, sim={item['similarity']}")
    if n:
        print(f"    {n['calories']:.0f} kcal | {n['protein']:.1f}g P | {n['carbohydrates']:.1f}g C | {n['fat']:.1f}g F")

# Test 4: Get a real barcode
import asyncpg, asyncio, os
from dotenv import load_dotenv
load_dotenv()
async def get_bc():
    c = await asyncpg.connect(host='localhost', port=5432, user='postgres',
        password=os.getenv("DB_PASSWORD"), database='calorie_tracker')
    rows = await c.fetch("SELECT barcode, name, brand FROM FoodItems WHERE barcode IS NOT NULL LIMIT 3")
    await c.close()
    return rows
barcodes = asyncio.run(get_bc())

print("\n=== /barcode/{code} ===")
for bc_row in barcodes:
    barcode = bc_row['barcode']
    r = requests.get(f"{BASE}/barcode/{barcode}")
    if r.status_code == 200:
        d = r.json()
        p = d['product']
        n = d.get('nutrition')
        print(f"  [{barcode}] {p.get('brand','')} {p['display_name'][:40]}")
        if n:
            print(f"    {n['calories']:.0f} kcal | {n['protein']:.1f}g P | {n['carbohydrates']:.1f}g C | {n['fat']:.1f}g F")
        if p.get('product_image_url'):
            print(f"    img: {p['product_image_url'][:60]}")
    else:
        print(f"  [{barcode}] {r.status_code} not found")

# Test 5: Invalid barcode
print("\n=== /barcode/0000000000000 (expect 404) ===")
r = requests.get(f"{BASE}/barcode/0000000000000")
print(f"  Status: {r.status_code} ✅" if r.status_code == 404 else f"  Status: {r.status_code} ❌")

print("\n✅ All tests done!")
