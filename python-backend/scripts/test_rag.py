"""Test RAG matching with expanded food database"""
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

# Foods that Gemini would typically detect
TEST_QUERIES = [
    "scrambled eggs",
    "toast",
    "orange juice",
    "chicken breast",
    "rice",
    "salad",
    "ketchup",
    "pizza",
    "apple",
    "yogurt",
    "potato chips",
    "coffee",
    "pasta",
    "banana",
    "chocolate",
]

async def main():
    conn = await asyncpg.connect(**DB_CONFIG)
    
    print("🔍 Testing RAG Text Search with 1,246 foods")
    print("=" * 65)
    
    matches = 0
    total = len(TEST_QUERIES)
    
    for query in TEST_QUERIES:
        results = await conn.fetch(
            "SELECT * FROM search_similar_foods_text($1, 3, 0.3)",
            query
        )
        
        if results:
            matches += 1
            top = results[0]
            source = top['data_source'] or 'manual'
            score = round(float(top['similarity']), 2)
            print(f"✅ '{query}' → {top['display_name'][:45]:<45} ({source}, {score})")
            if len(results) > 1:
                for r in results[1:3]:
                    s = round(float(r['similarity']), 2)
                    print(f"   alt: {r['display_name'][:45]:<45} ({r['data_source'] or 'manual'}, {s})")
        else:
            print(f"❌ '{query}' → No match found")
    
    print()
    print("=" * 65)
    print(f"Match rate: {matches}/{total} ({matches/total*100:.0f}%)")
    print()
    
    # Summary stats
    total_foods = await conn.fetchval("SELECT COUNT(*) FROM FoodItems")
    usda = await conn.fetchval("SELECT COUNT(*) FROM FoodItems WHERE data_source = 'usda'")
    off = await conn.fetchval("SELECT COUNT(*) FROM FoodItems WHERE data_source = 'openfoodfacts'")
    manual = await conn.fetchval("SELECT COUNT(*) FROM FoodItems WHERE data_source IS NULL OR data_source = 'manual'")
    barcodes = await conn.fetchval("SELECT COUNT(*) FROM FoodItems WHERE barcode IS NOT NULL")
    
    print(f"📊 Database: {total_foods} foods ({usda} USDA, {off} OFF, {manual} manual)")
    print(f"📱 Barcode-scannable: {barcodes} products")
    
    await conn.close()

asyncio.run(main())
