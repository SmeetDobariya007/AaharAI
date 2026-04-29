"""
Import USDA FoodData Central foods into AaharAI database
Downloads common whole foods with complete nutrition data
"""

import asyncpg
import requests
import os
from dotenv import load_dotenv
from datetime import datetime
import asyncio
import time

load_dotenv()

# USDA API Configuration
USDA_API_KEY = os.getenv("USDA_API_KEY")
USDA_BASE_URL = "https://api.nal.usda.gov/fdc/v1"

# Database config
DB_CONFIG = {
    "host": os.getenv("DB_HOST", "localhost"),
    "port": int(os.getenv("DB_PORT", 5432)),
    "user": os.getenv("DB_USER", "postgres"),
    "password": os.getenv("DB_PASSWORD"),
    "database": os.getenv("DB_DATABASE", "calorie_tracker"),
}

# Focus on these food groups (most common in photos)
FOOD_GROUPS = {
    "Dairy and Egg Products": 50,
    "Spices and Herbs": 30,
    "Baby Foods": 0,  # Skip
    "Fats and Oils": 40,
    "Poultry Products": 60,
    "Soups, Sauces, and Gravies": 30,
    "Sausages and Luncheon Meats": 40,
    "Breakfast Cereals": 50,
    "Fruits and Fruit Juices": 80,
    "Pork Products": 50,
    "Vegetables and Vegetable Products": 100,
    "Nut and Seed Products": 60,
    "Beef Products": 60,
    "Beverages": 70,
    "Finfish and Shellfish Products": 50,
    "Legumes and Legume Products": 60,
    "Lamb, Veal, and Game Products": 30,
    "Baked Products": 80,
    "Sweets": 60,
    "Cereal Grains and Pasta": 60,
    "Fast Foods": 70,
    "Meals, Entrees, and Side Dishes": 50,
    "Snacks": 60,
}

def search_usda_foods(query: str, page_size: int = 50) -> list:
    """Search USDA foods by category"""
    url = f"{USDA_BASE_URL}/foods/search"
    params = {
        "api_key": USDA_API_KEY,
        "query": query,
        "dataType": ["Survey (FNDDS)", "Foundation", "SR Legacy"],
        "pageSize": page_size,
        "pageNumber": 1
    }
    
    try:
        response = requests.get(url, params=params)
        response.raise_for_status()
        data = response.json()
        return data.get('foods', [])
    except Exception as e:
        print(f"❌ Error searching USDA: {e}")
        return []

def get_food_details(fdc_id: int) -> dict:
    """Get detailed nutrition for a specific food"""
    url = f"{USDA_BASE_URL}/food/{fdc_id}"
    params = {"api_key": USDA_API_KEY}
    
    try:
        response = requests.get(url, params=params)
        response.raise_for_status()
        return response.json()
    except Exception as e:
        print(f"❌ Error getting food {fdc_id}: {e}")
        return None

def extract_nutrition(food_data: dict) -> dict:
    """Extract key nutrition values from USDA data"""
    nutrients = {}
    
    # Map USDA nutrient names to our database
    nutrient_map = {
        "Energy": "calories",
        "Protein": "protein",
        "Carbohydrate, by difference": "carbohydrates",
        "Total lipid (fat)": "fat",
        "Fiber, total dietary": "fiber",
        "Sugars, total including NLEA": "sugar",
    }
    
    for nutrient in food_data.get('foodNutrients', []):
        name = nutrient.get('nutrient', {}).get('name')
        if name in nutrient_map:
            our_name = nutrient_map[name]
            amount = nutrient.get('amount', 0)
            nutrients[our_name] = float(amount)
    
    # Set defaults for missing nutrients
    for key in nutrient_map.values():
        if key not in nutrients:
            nutrients[key] = 0.0
    
    return nutrients

async def import_food(conn, food_data: dict) -> bool:
    """Import a single food item with nutrition"""
    
    try:
        fdc_id = food_data.get('fdcId')
        description = food_data.get('description', 'Unknown')
        
        # Get detailed nutrition data
        details = get_food_details(fdc_id)
        if not details:
            return False
        
        nutrition = extract_nutrition(details)
        
        # Check if already exists
        existing = await conn.fetchval(
            "SELECT id FROM FoodItems WHERE external_id = $1 AND data_source = 'usda'",
            str(fdc_id)
        )
        
        if existing:
            return False  # Skip duplicates
        
        # Insert food item
        # Extract category safely - foodCategory might be dict or string
        food_category = details.get('foodCategory', 'General')
        if isinstance(food_category, dict):
            food_category = food_category.get('description', 'General')
        
        food_id = await conn.fetchval("""
            INSERT INTO FoodItems (
                name, display_name, food_category,
                serving_size, data_source, external_id, source_priority,
                created_at
            ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
            RETURNING id
        """,
            description,  # name
            description,  # display_name
            food_category,  # food_category
            "100g",  # serving_size (USDA standard)
            "usda",  # data_source
            str(fdc_id),  # external_id
            2,  # source_priority (high quality)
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
            if key in nutrient_ids:
                await conn.execute("""
                    INSERT INTO FoodNutrientValues (food_item_id, nutrient_id, amount)
                    VALUES ($1, $2, $3)
                """, food_id, nutrient_ids[key], value)
        
        return True
        
    except Exception as e:
        print(f"  Error importing {food_data.get('description', 'unknown')}: {e}")
        return False

async def main():
    print("🔄 Importing USDA Foods...")
    print(f"API Key: ...{USDA_API_KEY[-10:]}")
    print()
    
    # Connect to database
    conn = await asyncpg.connect(**DB_CONFIG)
    
    try:
        total_imported = 0
        total_skipped = 0
        
        for category, limit in FOOD_GROUPS.items():
            if limit == 0:
                continue
            
            print(f"\n📦 {category} (target: {limit} foods)")
            
            # Search for foods in this category
            foods = search_usda_foods(category, limit)
            
            imported_in_category = 0
            for i, food in enumerate(foods[:limit], 1):
                food_name = food.get('description', 'Unknown')[:50]
                print(f"  [{i}/{min(len(foods), limit)}] {food_name:<50}", end=" ")
                
                success = await import_food(conn, food)
                
                if success:
                    imported_in_category += 1
                    total_imported += 1
                    print("✅")
                else:
                    total_skipped += 1
                    print("⏭️")
                
                # Rate limiting - be nice to free API
                time.sleep(0.5)
            
            print(f"  ✅ Imported {imported_in_category} foods from {category}")
        
        print()
        print("=" * 60)
        print(f"✅ USDA Import Complete!")
        print(f"   Imported: {total_imported} foods")
        print(f"   Skipped: {total_skipped} (duplicates/errors)")
        print("=" * 60)
        
    finally:
        await conn.close()
    
    print("\nNext: Import Open Food Facts packaged products!")

if __name__ == "__main__":
    asyncio.run(main())
