"""
Quick test to check available Gemini models
"""

import google.generativeai as genai
import os
from dotenv import load_dotenv

load_dotenv()

GOOGLE_API_KEY = os.getenv("GOOGLE_API_KEY")
genai.configure(api_key=GOOGLE_API_KEY)

print("🔍 Checking available Gemini models...")
print("=" * 60)

try:
    # List available models
    for model in genai.list_models():
        if 'generateContent' in model.supported_generation_methods:
            print(f"✓ {model.name}")
            print(f"  Display: {model.display_name}")
            print(f"  Methods: {', '.join(model.supported_generation_methods)}")
            print()
except Exception as e:
    print(f"❌ Error listing models: {e}")
    
print("\n" + "=" * 60)
print("Trying specific models...")

# Test specific models
models_to_try = [
    'gemini-1.5-flash',
   'gemini-1.5-flash-latest',
    'gemini-pro-vision',
    'gemini-pro',
    'models/gemini-1.5-flash',
]

for model_name in models_to_try:
    try:
        model = genai.GenerativeModel(model_name)
        print(f"✓ {model_name} - EXISTS")
    except Exception as e:
        print(f"✗ {model_name} - ERROR: {str(e)[:100]}")
