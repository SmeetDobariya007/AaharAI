"""List all available Gemini models and test embedding"""
import os
from dotenv import load_dotenv
from google import genai

load_dotenv()
client = genai.Client(api_key=os.getenv("GOOGLE_API_KEY"))

print("Available models:")
print("=" * 60)
for model in client.models.list():
    name = model.name
    methods = getattr(model, 'supported_generation_methods', []) or []
    if 'embedContent' in methods or 'embed' in name.lower():
        print(f"  📐 {name}")
        print(f"     Methods: {methods}")
print()

# Try each embedding model
models_to_try = [
    'text-embedding-004',
    'models/text-embedding-004', 
    'embedding-001',
    'models/embedding-001',
    'text-embedding-005',
    'models/text-embedding-005',
]

print("Testing embedding models:")
print("=" * 60)
for model_name in models_to_try:
    try:
        result = client.models.embed_content(
            model=model_name,
            contents="test food chicken",
        )
        dims = len(result.embeddings[0].values)
        print(f"  ✅ {model_name} -> {dims} dimensions")
    except Exception as e:
        err = str(e)[:80]
        print(f"  ❌ {model_name} -> {err}")
