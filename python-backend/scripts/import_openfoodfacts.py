"""
Import Open Food Facts packaged products into AaharAI database
Downloads popular branded foods with barcodes, images, and nutrition
"""

import asyncpg
import requests
import os
from dotenv import load_dotenv
from datetime import datetime
import asyncio
import time

load_dotenv()

# Open Food Facts API Configuration
OFF_BASE_URL = "https://world.openfoodfacts.org/api/v2"
USER_AGENT = "AaharAI/1.0 (contact@aaharai.com)"

# Database config
DB_CONFIG = {
    "host": os.getenv("DB_HOST", "localhost"),
    "port": int(os.getenv("DB_PORT", 5432)),
    "user": os.getenv("DB_USER", "postgres"),
    "password": os.getenv("DB_PASSWORD"),
    "database": os.getenv("DB_DATABASE", "calorie_tracker"),
}

# Categories to import (popular in food photos)
CATEGORIES = [
    "beverages",
    "snacks",
    "cereals-and-potatoes",
    "fruits-and-vegetables",
    "dairy",
    "meat",
    "seafood",
    "meals",
    "desserts",
    "sauces",
]

def search_off_products(category: str, page: int = 1, page_size: int = 50) -> list:
    """Search Open Food Facts by category"""
    url = f"{OFF_BASE_URL}/search"
    params = {
        "categories_tags": category,
        "page": page,
        "page_size": page_size,
        "fields": "code,product_name,brands,image_url,nutriments,nutrition_grade_fr,categories,countries_tags"
    }
    headers = {"User-Agent": USER_AGENT}
    
    try:
        response = requests.get(url, params=params, headers=headers)
        response.raise_for_status()
        data = response.json()
        return data.get('products', [])
    except Exception as e:
        print(f"❌ Error searching OFF: {e}")
        return []

def extract_nutrition_off(product: dict) -> dict:
    """Extract nutrition from Open Food Facts product"""
    nutriments = product.get('nutriments', {})
    
    return {
        'calories': nutriments.get('energy-kcal_100g', 0),
        'protein': nutriments.get('proteins_100g', 0),
        'carbohydrates': nutriments.get('carbohydrates_100g', 0),
        'fat': nutriments.get('fat_100g', 0),
        'fiber': nutriments.get('fiber_100g', 0),
        'sugar': nutriments.get('sugars_100g', 0),
    }

def is_valid_product(product: dict) -> bool:
    """Check if product has minimum required data"""
    # Must have name and barcode
    if not product.get('product_name') or not product.get('code'):
        return False
    
    # Must have some nutrition data
    nutriments = product.get('nutriments', {})
    if not nutriments.get('energy-kcal_100g'):
        return False
    
    return True

async def import_product(conn, product: dict) -> bool:
    """Import a single Open Food Facts product"""
    
    try:
        barcode = product.get('code')
        name = product.get('product_name', 'Unknown Product')
        brand = product.get('brands', '').split(',')[0].strip() if product.get('brands') else ''
        
        # Check if already exists
        existing = await conn.fetchval(
            "SELECT id FROM FoodItems WHERE barcode = $1",
            barcode
        )
        
        if existing:
            return False  # Skip duplicates
        
        nutrition = extract_nutrition_off(product)
        
        # Insert food item
        food_id = await conn.fetchval("""
            INSERT INTO FoodItems (
                name, display_name, food_category,
                serving_size, data_source, external_id, source_priority,
                barcode, brand, product_image_url, categories, countries,
                created_at
            ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13)
            RETURNING id
        """,
            name,  # name
            f"{brand} {name}" if brand else name,  # display_name
            product.get('categories', '').split(',')[0] if product.get('categories') else 'Packaged',  # food_category
            "100g",  # serving_size
            "openfoodfacts",  # data_source
            barcode,  # external_id
            3,  # source_priority (crowdsourced, lower than USDA)
            barcode,  # barcode
            brand,  # brand
            product.get('image_url'),  # product_image_url
            product.get('categories'),  # categories
            ','.join(product.get('countries_tags', [])),  # countries
            datetime.now()
        )
        
        # Get or create nutrient IDs
        nutrient_ids = {}
        for nutrient_name in ['Calories', 'Protein', 'Carbohydrates', 'Fat', 'Fiber', 'Sugar']:
            nutrient_id = await conn.fetchval(
                "SELECT id FROM Nutrients WHERE name = $1",
                nutrient_name
            )
            if not nutrient_id:
                nutrient_id = await conn.fetchval(
                    "INSERT INTO Nutrients (name, unit) VALUES ($1, $2) RETURNING id",
                    nutrient_name,
                    'g' if nutrient_name != 'Calories' else 'kcal'
                )
            nutrient_ids[nutrient_name.lower()] = nutrient_id
        
        # Insert nutrition values
        for key, value in nutrition.items():
            if key in nutrient_ids and value > 0:
                await conn.execute("""
                    INSERT INTO FoodNutrientValues (food_item_id, nutrient_id, amount)
                    VALUES ($1, $2, $3)
                """, food_id, nutrient_ids[key], value)
        
        return True
        
    except Exception as e:
        print(f"  Error importing {product.get('product_name', 'unknown')}: {e}")
        return False

async def main():
    print("🔄 Importing Open Food Facts Products...")
    print("Source: Open Food Facts (crowdsourced, free)")
    print()
    
    # Connect to database
    conn = await asyncpg.connect(**DB_CONFIG)
    
    try:
        total_imported = 0
        total_skipped = 0
        
        for category in CATEGORIES:
            print(f"\n📦 {category.replace('-', ' ').title()}")
            
            # Get first 50 products from category
            products = search_off_products(category, page=1, page_size=50)
            
            imported_in_category = 0
            for i, product in enumerate(products, 1):
                if not is_valid_product(product):
                    continue
                
                product_name = product.get('product_name', 'Unknown')[:50]
                brand = product.get('brands', '').split(',')[0][:20] if product.get('brands') else ''
                
                print(f"  [{i}/50] {brand:<20} {product_name:<30}", end=" ")
                
                success = await import_product(conn, product)
                
                if success:
                    imported_in_category += 1
                    total_imported += 1
                    print("✅")
                else:
                    total_skipped += 1
                    print("⏭️")
                
                # Rate limiting - be polite
                time.sleep(0.3)
            
            print(f"  ✅ Imported {imported_in_category} products from {category}")
        
        print()
        print("=" * 60)
        print(f"✅ Open Food Facts Import Complete!")
        print(f"   Imported: {total_imported} products")
        print(f"   Skipped: {total_skipped} (duplicates/invalid)")
        print("=" * 60)
        
        # Show summary
        total_foods = await conn.fetchval("SELECT COUNT(*) FROM FoodItems")
        usda_count = await conn.fetchval("SELECT COUNT(*) FROM FoodItems WHERE data_source = 'usda'")
        off_count = await conn.fetchval("SELECT COUNT(*) FROM FoodItems WHERE data_source = 'openfoodfacts'")
        barcode_count = await conn.fetchval("SELECT COUNT(*) FROM FoodItems WHERE barcode IS NOT NULL")
        
        print()
        print("📊 Database Summary:")
        print(f"   Total foods: {total_foods}")
        print(f"   USDA (whole foods): {usda_count}")
        print(f"   Open Food Facts (packaged): {off_count}")
        print(f"   Products with barcodes: {barcode_count}")
        
    finally:
        await conn.close()
    
    print("\n🎉 Food database import complete!")
    print("   Ready to test RAG matching with expanded database!")

if __name__ == "__main__":
    asyncio.run(main())
