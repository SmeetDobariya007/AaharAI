"""
Simpler test - just check if we can use the model to generate content
"""
import google.generativeai as genai
import os
from dotenv import load_dotenv
from PIL import Image

load_dotenv()

GOOGLE_API_KEY = os.getenv("GOOGLE_API_KEY")
genai.configure(api_key=GOOGLE_API_KEY)

print("Testing Gemini vision with a simple prompt...")

# Try different model formats
models_to_test = [
    'gemini-1.5-flash',
    'gemini-pro-vision',
    'models/gemini-1.5-flash',
]

test_image_path = r"C:\Users\ASUS\.gemini\antigravity\brain\e1215a5a-c810-4bf3-a51f-9f9bf1c3d9c2\test_breakfast_meal_1769951034444.png"
image = Image.open(test_image_path)

for model_name in models_to_test:
    print(f"\n{'='*60}")
    print(f"Testing: {model_name}")
    try:
        model = genai.GenerativeModel(model_name)
        response = model.generate_content(["What food is in this image?", image])
        print(f"✓ SUCCESS!")
        print(f"Response: {response.text[:200]}...")
        break
    except Exception as e:
        print(f"✗ FAILED: {str(e)[:150]}")
