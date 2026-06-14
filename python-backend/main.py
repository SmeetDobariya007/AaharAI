from fastapi import FastAPI, File, UploadFile, HTTPException, BackgroundTasks, Query
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from typing import List, Optional
import google.generativeai as genai
from auth import router as auth_router, set_db_pool, set_redis_client
from google import genai as genai_new
import numpy as np
import base64
import os
from dotenv import load_dotenv
import json
import asyncio
import hashlib
import asyncpg
from datetime import datetime
import redis.asyncio as redis
from PIL import Image
import io
from pgvector.asyncpg import register_vector
import sys

# Windows console safety: when stdout/stderr are redirected (service, Docker,
# piped logs) they default to the cp1252 locale codec, which raises
# UnicodeEncodeError on the ✅/⚠️/❌ emojis used in log prints below and
# crashes startup. Force UTF-8 so logging never takes down the server.
for _stream in (sys.stdout, sys.stderr):
    try:
        _stream.reconfigure(encoding="utf-8", errors="replace")
    except Exception:
        pass

# Load environment variables from .env file
load_dotenv()

# Initialize FastAPI app
app = FastAPI(title="AaharAI Backend", version="3.0.0 (Gemini + pgvector + Auth)")

# Include auth router
app.include_router(auth_router)

# CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Initialize Google Gemini
GOOGLE_API_KEY = os.getenv("GOOGLE_API_KEY")
if GOOGLE_API_KEY:
    genai.configure(api_key=GOOGLE_API_KEY)
    # Use Gemini 2.5 Flash - Latest stable multimodal model (June 2025)
    # supports up to 1M tokens, vision, and generateContent
    vision_model = genai.GenerativeModel('gemini-2.5-flash')
    # Use embedding model (FREE)
    embedding_model = 'models/text-embedding-004'
    print("✅ Google Gemini API configured (2.5 Flash)")
else:
    print("⚠️  GOOGLE_API_KEY not found")

# Redis client for caching
redis_client = None

# PostgreSQL connection pool
db_pool = None

# Pydantic models
class FoodItem(BaseModel):
    name: str
    quantity: str
    confidence: float
    category: str
    notes: Optional[str] = None

class AnalysisResult(BaseModel):
    items: List[FoodItem]
    image_hash: str
    timestamp: str
    processing_time_ms: int

class NutritionData(BaseModel):
    calories: float
    protein: float
    carbohydrates: float
    fat: float
    fiber: float
    sugar: float

# Startup event
@app.on_event("startup")
async def startup():
    global db_pool, redis_client
    
    # Connect to PostgreSQL
    db_pool = await asyncpg.create_pool(
        host=os.getenv("DB_HOST", "localhost"),
        port=int(os.getenv("DB_PORT", 5432)),
        user=os.getenv("DB_USER", "postgres"),
        password=os.getenv("DB_PASSWORD"),
        database=os.getenv("DB_DATABASE", "calorie_tracker"),
        min_size=5,
        max_size=20,
        init=register_vector,  # Register pgvector type on each connection
    )
    set_db_pool(db_pool)  # Inject pool into auth module
    print("✅ Connected to PostgreSQL (pgvector enabled)")
    
    # Connect to Redis
    try:
        redis_client = await redis.from_url(
            os.getenv("REDIS_URL", "redis://localhost:6379"),
            encoding="utf-8",
            decode_responses=True
        )
        await redis_client.ping()
        set_redis_client(redis_client)
        print("✅ Connected to Redis")
    except Exception as e:
        print(f"⚠️  Redis not available: {e}")
        redis_client = None

@app.on_event("shutdown")
async def shutdown():
    if db_pool:
        await db_pool.close()
    if redis_client:
        await redis_client.close()

# Utility functions
def hash_image(image_bytes: bytes) -> str:
    """Generate SHA256 hash of image for caching/deduplication"""
    return hashlib.sha256(image_bytes).hexdigest()

# New Gemini client for embeddings
genai_client = genai_new.Client(api_key=os.getenv("GOOGLE_API_KEY"))
EMBEDDING_MODEL = 'gemini-embedding-001'

async def generate_embedding(text: str) -> List[float]:
    """Generate text embedding using Gemini embedding model (FREE!)"""
    try:
        result = genai_client.models.embed_content(
            model=EMBEDDING_MODEL,
            contents=text,
        )
        return result.embeddings[0].values
    except Exception as e:
        print(f"Embedding error: {e}")
        return []

# Cached list of known dish names. Injecting these into the Gemini prompt
# "grounds" identification on foods we actually have nutrition data for — a big
# accuracy win for Indian dishes, at near-zero cost.
_grounding_food_list: Optional[str] = None

async def get_grounding_food_list(limit: int = 400) -> str:
    """Comma-separated known Indian dish names, cached after the first DB read."""
    global _grounding_food_list
    if _grounding_food_list is not None:
        return _grounding_food_list
    if db_pool is None:
        return ""
    try:
        async with db_pool.acquire() as conn:
            rows = await conn.fetch(
                """SELECT DISTINCT display_name FROM FoodItems
                   WHERE data_source = 'IFCT-IndianDB' AND display_name IS NOT NULL
                   ORDER BY display_name LIMIT $1""",
                limit,
            )
        _grounding_food_list = ", ".join(r['display_name'] for r in rows if r['display_name'])
    except Exception as e:
        print(f"Grounding list error: {e}")
        _grounding_food_list = ""
    return _grounding_food_list

async def gemini_analyze_food(image_bytes: bytes, depth_data: Optional[dict] = None) -> dict:
    """Analyze food image using Google Gemini 2.5 Flash (FREE!)"""

    depth_instruction = ""
    if depth_data:
        depth_instruction = """
Use the provided depth data to estimate portion sizes more accurately.
Depth data format: {min_depth_cm, max_depth_cm, avg_depth_cm}
"""
    
    grounding = await get_grounding_food_list()
    grounding_instruction = ""
    if grounding:
        grounding_instruction = (
            "\nKNOWN DISHES — our nutrition database contains these Indian dishes. "
            "When a detected food clearly matches one, use that EXACT name so we can "
            "pull accurate nutrition; otherwise use a specific descriptive name:\n"
            f"{grounding}\n"
        )

    prompt = f"""Analyze this food image carefully and identify ALL food items visible.

For each item, provide:
- name: specific food name (e.g., "methi thepla", "chicken biryani", "dal makhani")
- estimated_weight_grams: estimated TOTAL weight in grams of the visible portion as a NUMBER (e.g., 85, 150, 400).
- estimated_volume_ml: estimated TOTAL food volume in millilitres as a NUMBER. Use a visible size reference for scale (dinner plate ~27cm, katori/bowl ~11cm, tablespoon ~15ml). Reason about bowl DEPTH and food HEIGHT, not just the top-down area.
- reference_object: the object you used for scale (e.g., "dinner plate ~27cm", "katori ~11cm", "hand")
- quantity: human-readable amount (e.g., "2 pieces", "1 bowl", "1 plate")
- confidence: 0-1 score of identification certainty
- category: food category (Protein, Grain, Vegetable, Fruit, Dairy, Fat, Dessert, Snack)
- notes: cooking method or relevant details
- estimated_nutrition: estimate the TOTAL nutrition for the visible portion (as fallback)
  - calories: total kcal
  - protein: grams
  - carbohydrates: grams 
  - fat: grams
  - fiber: grams

{depth_instruction}{grounding_instruction}

Return ONLY valid JSON in this exact format:
{{
  "items": [
    {{
      "name": "food name",
      "estimated_weight_grams": 150,
      "estimated_volume_ml": 180,
      "reference_object": "dinner plate ~27cm",
      "quantity": "2 pieces",
      "confidence": 0.92,
      "category": "category",
      "notes": "pan-fried with oil",
      "estimated_nutrition": {{
        "calories": 250,
        "protein": 8,
        "carbohydrates": 30,
        "fat": 12,
        "fiber": 3
      }}
    }}
  ]
}}

IMPORTANT: estimated_weight_grams must be a NUMBER (integer), not a string.
Be as accurate as possible with the gram estimate based on visual portion size. No other text."""

    try:
        image = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        # Downscale large photos before sending to Gemini: lower upload + inference
        # latency with no meaningful loss for food recognition (long edge ~1024px).
        image.thumbnail((1024, 1024))

        response = vision_model.generate_content(
            [prompt, image],
            generation_config={
                # Native JSON mode — the model is constrained to emit valid JSON,
                # so we no longer depend on fragile ```json``` fence stripping.
                "response_mime_type": "application/json",
                "temperature": 0.4,
            },
        )
        response_text = response.text

        # JSON mode returns clean JSON; strip code fences only as a safety net.
        if "```json" in response_text:
            response_text = response_text.split("```json")[1].split("```")[0].strip()
        elif "```" in response_text:
            response_text = response_text.split("```")[1].split("```")[0].strip()

        return json.loads(response_text)
        
    except json.JSONDecodeError as e:
        raise HTTPException(status_code=500, detail=f"Invalid JSON from Gemini: {str(e)}")
    except Exception as e:
        print(f"❌ GEMINI ERROR DETAILS:")
        print(f"   Type: {type(e).__name__}")
        print(f"   Message: {str(e)}")
        import traceback
        traceback.print_exc()
        raise HTTPException(status_code=500, detail=f"Gemini API error: {str(e)}")

async def rag_lookup(food_name: str, limit: int = 5) -> list:
    """
    RAG lookup for food items.
    Strategy: vector similarity (pgvector) → text search → ILIKE fallback
    """
    # Try 1: Vector similarity search (best quality)
    try:
        embedding = await generate_embedding(food_name)
        if embedding and len(embedding) > 0:
            vec = np.array(embedding, dtype=np.float32)
            async with db_pool.acquire() as conn:
                rows = await conn.fetch(
                    "SELECT * FROM search_similar_foods_vector($1, $2, 0.3)",
                    vec, limit
                )
                if rows:
                    results = []
                    for row in rows:
                        results.append({
                            'id': row['food_id'],
                            'name': row['food_name'],
                            'display_name': row['display_name'],
                            'data_source': row['data_source'],
                            'similarity': float(row['similarity']),
                            'match_type': 'vector'
                        })
                    return results
    except Exception as e:
        print(f"Vector search error: {e}")
    
    # Try 2: Text similarity search (good fallback)
    try:
        async with db_pool.acquire() as conn:
            rows = await conn.fetch(
                "SELECT * FROM search_similar_foods_text($1, $2, 0.3)",
                food_name, limit
            )
            if rows:
                results = []
                for row in rows:
                    results.append({
                        'id': row['food_id'],
                        'name': row['food_name'],
                        'display_name': row['display_name'],
                        'data_source': row['data_source'],
                        'similarity': float(row['similarity']),
                        'match_type': 'text'
                    })
                return results
    except Exception as e:
        print(f"Text search error: {e}")
    
    # Try 3: Simple ILIKE (last resort)
    try:
        async with db_pool.acquire() as conn:
            rows = await conn.fetch("""
                SELECT id, name, display_name, data_source, 0.5 as similarity
                FROM FoodItems
                WHERE LOWER(name) LIKE LOWER($1) 
                OR LOWER(display_name) LIKE LOWER($1)
                LIMIT $2
            """, f'%{food_name}%', limit)
            results = []
            for row in rows:
                results.append({
                    'id': row['id'],
                    'name': row['name'],
                    'display_name': row['display_name'],
                    'data_source': row['data_source'],
                    'similarity': 0.5,
                    'match_type': 'ilike'
                })
            return results
    except:
        return []


async def get_nutrition_data(food_item_id: int) -> Optional[dict]:
    """Fetch nutrition data for a food item, including per_amount_g for ratio calculation"""
    
    query = """
        SELECT 
            n.name as nutrient,
            fnv.amount,
            fnv.per_amount_g
        FROM FoodNutrientValues fnv
        JOIN Nutrients n ON fnv.nutrient_id = n.id
        WHERE fnv.food_item_id = $1
    """
    
    try:
        async with db_pool.acquire() as conn:
            rows = await conn.fetch(query, food_item_id)
            
            if not rows:
                return None
            
            nutrition = {}
            per_amount_g = 100  # Default
            
            for row in rows:
                nutrient = row['nutrient'].lower()
                amount = float(row['amount'])
                if row['per_amount_g']:
                    per_amount_g = float(row['per_amount_g'])
                
                if nutrient in ('calories', 'protein', 'carbohydrates', 'fat', 'fiber', 'sugar'):
                    nutrition[nutrient] = amount
            
            if nutrition:
                return {
                    'values': nutrition,
                    'per_amount_g': per_amount_g,
                }
            return None
            
    except Exception as e:
        print(f"Nutrition data error: {e}")
        return None


def calculate_portion_nutrition(db_nutrition: dict, estimated_grams: float) -> dict:
    """
    Calculate actual nutrition for a portion based on database values.
    
    Example:
      DB says: per 100g → calories=300, protein=7, carbs=42, fat=12
      User portion: 85g
      Result: calories=255, protein=5.95, carbs=35.7, fat=10.2
    
    The math: estimated_grams / per_amount_g × nutrient_value
    """
    values = db_nutrition['values']
    per_amount_g = db_nutrition['per_amount_g']
    
    ratio = estimated_grams / per_amount_g
    
    calculated = {}
    for nutrient, amount in values.items():
        calculated[nutrient] = round(amount * ratio, 1)
    
    return {
        'nutrients': calculated,
        'source': 'database_calculated',
        'per_amount_g': per_amount_g,
        'estimated_grams': estimated_grams,
        'ratio': round(ratio, 2),
        'per_serving_values': values,  # Original DB values for transparency
    }

# API Endpoints

@app.get("/")
async def root():
    return {
        "service": "AaharAI Python Backend",
        "version": "3.0.0",
        "status": "running",
        "features": ["gemini_vision", "rag_lookup", "pgvector_search", "nutrition_db", "auth", "bmi_goals"]
    }

@app.get("/health")
async def health_check():
    health = {
        "status": "healthy",
        "database": db_pool is not None,
        "redis": redis_client is not None,
        "google_gemini": bool(GOOGLE_API_KEY),
        "cost": "FREE (Development Mode)"
    }
    return health

# Approximate cooked-food densities (grams per millilitre) by category — used to
# cross-check Gemini's eyeballed grams against a volume-based mass estimate.
# Coarse priors; refine per-dish later (e.g. from Nutrition5k / MetaFood3D).
_FOOD_DENSITY_G_PER_ML = {
    "grain": 0.85,      # rice, biryani, poha
    "protein": 1.0,     # paneer, dal, meat, egg
    "vegetable": 0.9,   # sabzi, salad
    "fruit": 0.9,
    "dairy": 1.03,      # milk, curd, lassi
    "fat": 0.92,        # ghee, oil, butter
    "dessert": 1.1,     # halwa, kheer, sweets
    "snack": 0.5,       # fried/airy: samosa, pakora, chips
}
_DEFAULT_DENSITY = 0.9

def _mass_from_volume(category: str, volume_ml) -> Optional[float]:
    """Convert an estimated volume (ml) to mass (g) via a category density prior."""
    try:
        vol = float(volume_ml)
    except (TypeError, ValueError):
        return None
    if vol <= 0:
        return None
    density = _FOOD_DENSITY_G_PER_ML.get((category or "").strip().lower(), _DEFAULT_DENSITY)
    return vol * density

def _reconcile_portion(gemini_grams: float, volume_mass: Optional[float]):
    """Ensemble Gemini's direct gram estimate with the volume×density estimate.
    Averaging two independent estimates is more robust than either alone — unless
    they disagree wildly, in which case we trust the direct visual estimate.
    Returns (final_grams, method)."""
    if volume_mass is None:
        return round(gemini_grams, 1), "visual_only"
    if gemini_grams * 0.4 <= volume_mass <= gemini_grams * 2.5:
        return round((gemini_grams + volume_mass) / 2, 1), "visual+volume_avg"
    return round(gemini_grams, 1), "visual_only_volume_outlier"

async def _enrich_detected_item(item: dict) -> dict:
    """Match one Gemini-detected item against the food DB and compute
    portion-based nutrition. Pure per-item work, safe to run concurrently."""
    food_name = item.get('name', 'Unknown')
    estimated_grams = item.get('estimated_weight_grams', 100)
    if isinstance(estimated_grams, str):
        try:
            estimated_grams = float(''.join(c for c in estimated_grams if c.isdigit() or c == '.'))
        except Exception:
            estimated_grams = 100

    # Cross-check the visual gram estimate against a volume×density estimate.
    volume_mass = _mass_from_volume(item.get('category', ''), item.get('estimated_volume_ml'))
    estimated_grams, portion_method = _reconcile_portion(float(estimated_grams), volume_mass)

    # RAG lookup → best DB match → portion-based nutrition math
    similar_foods = await rag_lookup(food_name, limit=3)
    matched_food = None
    nutrition_result = None
    if similar_foods:
        best_match = similar_foods[0]
        matched_food = {
            "id": best_match['id'],
            "name": best_match['display_name'],
            "similarity": float(best_match['similarity']),
            "source": best_match['data_source'],
        }
        db_nutrition = await get_nutrition_data(best_match['id'])
        if db_nutrition:
            nutrition_result = calculate_portion_nutrition(db_nutrition, estimated_grams)

    # Fallback to Gemini's own estimate if no DB match
    gemini_nutrition = item.get('estimated_nutrition')
    if not nutrition_result and gemini_nutrition:
        nutrition_result = {
            'nutrients': gemini_nutrition,
            'source': 'gemini_estimated',
            'per_amount_g': None,
            'estimated_grams': estimated_grams,
            'ratio': None,
            'per_serving_values': None,
        }

    return {
        'name': food_name,
        'estimated_weight_grams': estimated_grams,
        'estimated_volume_ml': item.get('estimated_volume_ml'),
        'reference_object': item.get('reference_object'),
        'portion_method': portion_method,
        'quantity': item.get('quantity', f'{estimated_grams}g'),
        'confidence': item.get('confidence', 0.85),
        'category': item.get('category', 'detected'),
        'notes': item.get('notes', ''),
        'matched_food': matched_food,
        'nutrition': nutrition_result,
        'gemini_estimate': gemini_nutrition,
    }

@app.post("/analyze-food")
async def analyze_food(
    file: UploadFile = File(...),
    depth_data: Optional[str] = None
):
    """
    Analyze food image using Google Gemini 1.5 Flash + RAG enhancement
    
    This is the main endpoint that:
    1. Analyzes image with Gemini (FREE!)
    2. Performs RAG lookup for each detected item
    3. Returns enriched nutrition data
    """
    
    start_time = datetime.now()
    
    try:
        # Read image
        image_bytes = await file.read()
        image_hash = hash_image(image_bytes)
        
        # Check Redis cache
        if redis_client:
            cached = await redis_client.get(f"analysis:{image_hash}")
            if cached:
                print(f"✅ Cache hit for {image_hash[:8]}")
                return json.loads(cached)
        
        # Parse depth data if provided
        depth_dict = None
        if depth_data:
            try:
                depth_dict = json.loads(depth_data)
            except:
                pass
        
        # Analyze with Gemini
        gemini_result = await gemini_analyze_food(image_bytes, depth_dict)
        
        # Enrich each detected item concurrently. RAG + nutrition lookups are
        # independent per item, so a multi-item meal no longer pays N× latency.
        items = gemini_result.get('items', [])
        enriched_items = list(await asyncio.gather(
            *(_enrich_detected_item(it) for it in items)
        ))

        # Build result
        processing_time = (datetime.now() - start_time).total_seconds() * 1000
        result = {
            "items": enriched_items,
            "image_hash": image_hash,
            "timestamp": datetime.now().isoformat(),
            "processing_time_ms": int(processing_time)
        }
        
        # Cache result
        if redis_client:
            await redis_client.setex(
                f"analysis:{image_hash}",
                3600,  # 1 hour TTL
                json.dumps(result)
            )
        
        return result
        
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/generate-embedding")
async def create_embedding(text: str):
    """Generate embedding for text (debugging/utility)"""
    embedding = await generate_embedding(text)
    return {"text": text, "embedding": embedding, "dimension": len(embedding)}

@app.get("/barcode/{barcode}")
async def lookup_barcode(barcode: str):
    """Look up food item by barcode (for scanning packaged products)"""
    try:
        async with db_pool.acquire() as conn:
            row = await conn.fetchrow("""
                SELECT f.id, f.name, f.display_name, f.brand, f.barcode,
                       f.product_image_url, f.data_source, f.food_category
                FROM FoodItems f
                WHERE f.barcode = $1
                LIMIT 1
            """, barcode)
            
            if not row:
                raise HTTPException(status_code=404, detail=f"No product found for barcode: {barcode}")
            
            food = dict(row)
            nutrition = await get_nutrition_data(food['id'])
            
            return {
                "product": food,
                "nutrition": nutrition if nutrition else None
            }
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/search-food")
async def search_food(query: str, limit: int = 5):
    """Search for foods by name using RAG text similarity"""
    results = await rag_lookup(query, limit)
    
    enriched = []
    for food in results:
        nutrition = await get_nutrition_data(food['id'])
        enriched.append({
            **food,
            "nutrition": nutrition if nutrition else None
        })
    
    return {
        "query": query,
        "results": enriched,
        "total": len(enriched)
    }

@app.get("/stats")
async def database_stats():
    """Get database statistics"""
    async with db_pool.acquire() as conn:
        total = await conn.fetchval("SELECT COUNT(*) FROM FoodItems")
        usda = await conn.fetchval("SELECT COUNT(*) FROM FoodItems WHERE data_source = 'usda'")
        off = await conn.fetchval("SELECT COUNT(*) FROM FoodItems WHERE data_source = 'openfoodfacts'")
        manual = await conn.fetchval("SELECT COUNT(*) FROM FoodItems WHERE data_source IS NULL OR data_source = 'manual'")
        barcodes = await conn.fetchval("SELECT COUNT(*) FROM FoodItems WHERE barcode IS NOT NULL")
        
        return {
            "total_foods": total,
            "sources": {"usda": usda, "openfoodfacts": off, "manual": manual},
            "barcode_scannable": barcodes,
            "nutrients_tracked": 6
        }

# ===== CRUD Endpoints (Flutter compatibility) =====

@app.get("/food-items")
async def list_food_items(page: int = 1, limit: int = 50, search: Optional[str] = None):
    """List food items with pagination (Flutter: fetchFoodItems)"""
    offset = (page - 1) * limit
    async with db_pool.acquire() as conn:
        if search:
            rows = await conn.fetch("""
                SELECT id, name, display_name, food_category, brand, data_source, barcode
                FROM FoodItems
                WHERE LOWER(name) LIKE LOWER($1) OR LOWER(display_name) LIKE LOWER($1)
                ORDER BY name LIMIT $2 OFFSET $3
            """, f"%{search}%", limit, offset)
        else:
            rows = await conn.fetch("""
                SELECT id, name, display_name, food_category, brand, data_source, barcode
                FROM FoodItems ORDER BY name LIMIT $1 OFFSET $2
            """, limit, offset)
        total = await conn.fetchval("SELECT COUNT(*) FROM FoodItems")
    return {"items": [dict(r) for r in rows], "total": total, "page": page}

@app.get("/food-items/{food_id}")
async def get_food_item(food_id: int):
    """Get single food item with nutrition (Flutter: getFoodItem)"""
    async with db_pool.acquire() as conn:
        row = await conn.fetchrow("""
            SELECT id, name, display_name, food_category, brand, data_source, barcode,
                   product_image_url
            FROM FoodItems WHERE id = $1
        """, food_id)
    if not row:
        raise HTTPException(status_code=404, detail="Food item not found")
    
    food = dict(row)
    nutrition = await get_nutrition_data(food_id)
    food["nutrition"] = nutrition if nutrition else None
    return food

@app.post("/food-items")
async def create_food_item(item: dict):
    """Create a custom food item (Flutter: createFoodItem)"""
    async with db_pool.acquire() as conn:
        food_id = await conn.fetchval("""
            INSERT INTO FoodItems (name, display_name, food_category, data_source)
            VALUES ($1, $2, $3, 'manual') RETURNING id
        """, item.get("name"), item.get("display_name", item.get("name")),
            item.get("food_category", "Custom"))
        
        # If nutrition provided, insert it
        if "nutrition" in item:
            n = item["nutrition"]
            nutrient_map = {
                "calories": 1008, "protein": 1003, "fat": 1004,
                "carbohydrates": 1005, "fiber": 1079, "sugar": 2000
            }
            for key, nutrient_id in nutrient_map.items():
                if key in n and n[key]:
                    await conn.execute("""
                        INSERT INTO FoodNutrientValues (food_item_id, nutrient_id, amount, source)
                        VALUES ($1, $2, $3, 'manual')
                        ON CONFLICT (food_item_id, nutrient_id) DO UPDATE SET amount = $3
                    """, food_id, nutrient_id, float(n[key]))
    
    return {"id": food_id, "name": item.get("name"), "message": "Created"}

@app.delete("/food-items/{food_id}")
async def delete_food_item(food_id: int):
    """Delete a food item (Flutter: deleteFoodItem)"""
    async with db_pool.acquire() as conn:
        result = await conn.execute("DELETE FROM FoodItems WHERE id = $1", food_id)
    if result == "DELETE 0":
        raise HTTPException(status_code=404, detail="Food item not found")
    return {"message": "Deleted", "id": food_id}

@app.get("/food-items/{food_id}/nutrition")
async def get_food_nutrition(food_id: int):
    """Get nutrition for a food item (Flutter: getFoodNutrition)"""
    nutrition = await get_nutrition_data(food_id)
    if not nutrition:
        raise HTTPException(status_code=404, detail="No nutrition data")
    return nutrition

@app.post("/food-items/{food_id}/nutrition")
async def add_food_nutrition(food_id: int, data: dict):
    """Add a nutrition value (Flutter: addNutritionValue)"""
    async with db_pool.acquire() as conn:
        await conn.execute("""
            INSERT INTO FoodNutrientValues (food_item_id, nutrient_id, amount, source, confidence_score)
            VALUES ($1, $2, $3, $4, $5)
            ON CONFLICT (food_item_id, nutrient_id) DO UPDATE SET amount = $3
        """, food_id, data["nutrient_id"], float(data["amount"]),
            data.get("source", "manual"), float(data.get("confidence_score", 1.0)))
    return {"message": "Nutrition added"}

@app.get("/daily-log")
async def get_daily_log(date: str = None):
    """Get daily food log (Flutter: fetchDailyLog)"""
    from datetime import date as date_type
    if not date:
        date_str = datetime.now().strftime("%Y-%m-%d")
    else:
        date_str = date
    
    # Parse to datetime.date for asyncpg
    date_obj = date_type.fromisoformat(date_str)
    
    async with db_pool.acquire() as conn:
        meals = await conn.fetch("""
            SELECT dl.id, dl.meal_type, dl.portion_multiplier, dl.logged_at, dl.log_date,
                   f.id as food_id, f.name, f.display_name, f.food_category
            FROM DailyLogs dl
            JOIN FoodItems f ON dl.food_item_id = f.id
            WHERE dl.log_date = $1 OR DATE(dl.logged_at) = $1
            ORDER BY dl.logged_at DESC
        """, date_obj)
        
        # Get nutrition totals for each meal entry
        enriched_meals = []
        daily_totals = {"calories": 0, "protein": 0, "carbohydrates": 0, "fat": 0}
        
        for meal in meals:
            nutrition = await get_nutrition_data(meal['food_id'])
            n_dict = nutrition if nutrition else {}
            n_values = n_dict.get('values', {})
            servings = float(meal['portion_multiplier']) if meal['portion_multiplier'] else 1.0

            for key in daily_totals:
                if key in n_values:
                    daily_totals[key] += n_values[key] * servings
            
            enriched_meals.append({
                "id": meal['id'],
                "food_id": meal['food_id'],
                "food_name": meal['display_name'] or meal['name'],
                "meal_type": meal['meal_type'],
                "servings": servings,
                "logged_at": meal['logged_at'].isoformat() if meal['logged_at'] else None,
                "nutrition": n_dict,
            })
    
    return {
        "date": date_str,
        "meals": enriched_meals,
        "totals": {k: round(v, 1) for k, v in daily_totals.items()},
        "meal_count": len(enriched_meals),
    }

@app.post("/daily-log")
async def add_to_daily_log(data: dict):
    """Log a food to daily log (Flutter: addToDailyLog)"""
    from datetime import date as date_type
    food_id = data["food_id"]
    meal_type = data.get("meal_type", "snack")
    servings = data.get("servings", 1.0)
    date_str = data.get("date", datetime.now().strftime("%Y-%m-%d"))
    date_obj = date_type.fromisoformat(date_str)
    
    async with db_pool.acquire() as conn:
        # Verify food exists
        exists = await conn.fetchval("SELECT id FROM FoodItems WHERE id = $1", food_id)
        if not exists:
            raise HTTPException(status_code=404, detail="Food item not found")
        
        log_id = await conn.fetchval("""
            INSERT INTO DailyLogs (food_item_id, meal_type, portion_multiplier, logged_at, log_date)
            VALUES ($1, $2, $3, NOW(), $4)
            RETURNING id
        """, food_id, meal_type, servings, date_obj)
    
    return {"id": log_id, "message": "Logged successfully"}

@app.delete("/daily-log/{log_id}")
async def delete_daily_log_entry(log_id: int):
    """Delete a food entry from the daily log"""
    async with db_pool.acquire() as conn:
        deleted = await conn.fetchval(
            "DELETE FROM DailyLogs WHERE id = $1 RETURNING id", log_id
        )
        if not deleted:
            raise HTTPException(status_code=404, detail="Log entry not found")
    return {"message": "Deleted successfully"}

@app.get("/nutrients")
async def list_nutrients():
    """List all tracked nutrients (Flutter: fetchNutrients)"""
    async with db_pool.acquire() as conn:
        rows = await conn.fetch("""
            SELECT id, name, unit FROM Nutrients ORDER BY id
        """)
    return [dict(r) for r in rows]

@app.get("/search")
async def search_alias(q: str = "", limit: int = 5):
    """Alias for /search-food (Flutter: searchFood)"""
    if not q:
        return {"results": []}
    return await search_food(query=q, limit=limit)

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(
        "main:app",
        host="0.0.0.0",
        port=8000,
        reload=True,
        log_level="info"
    )
