"""
Test latest Gemini models: 2.5 Flash and 3 Pro
Based on user's info that these are the newest available
"""


import requests
import os
import json
import base64
from dotenv import load_dotenv

load_dotenv()

API_KEY = os.getenv("GOOGLE_API_KEY")
IMAGE_PATH = r"C:\Users\ASUS\.gemini\antigravity\brain\e1215a5a-c810-4bf3-a51f-9f9bf1c3d9c2\test_breakfast_meal_1769951034444.png"

# Load and encode image
with open(IMAGE_PATH, 'rb') as f:
    image_data = base64.b64encode(f.read()).decode('utf-8')

# Test NEWEST Gemini models
tests = [
    ("gemini-2.5-flash", "v1beta"),
    ("gemini-2.5-flash", "v1"),
    ("gemini-3-pro", "v1beta"),
    ("gemini-pro-latest", "v1beta"),
    ("gemini-flash-latest", "v1beta"),
]

payload = {
    "contents": [{
        "parts": [
            {"text": "List the food items in this image."},
            {
                "inline_data": {
                    "mime_type": "image/png",
                    "data": image_data
                }
            }
        ]
    }]
}

print("Testing LATEST Gemini models...")
print(f"API Key: ...{API_KEY[-10:]}\n")

for model, version in tests:
    url = f"https://generativelanguage.googleapis.com/{version}/models/{model}:generateContent?key={API_KEY}"
    
    print(f"{'='*60}")
    print(f"Model: {model} ({version})")
    
    try:
        response = requests.post(url, json=payload, timeout=30)
        
        if response.status_code == 200:
            result = response.json()
            print(f"✅ SUCCESS!")
            
            text = result['candidates'][0]['content']['parts'][0]['text']
            print(f"\n📝 Response:\n{text[:300]}...")
            
            with open('working_model.json', 'w') as f:
                json.dump({"model": model, "version": version, "response": result}, f, indent=2)
            
            print(f"\n🎉 FOUND WORKING MODEL: {model} on {version}")
            print(f"💾 Saved to working_model.json")
            break
        else:
            error_msg = response.json().get('error', {}).get('message', 'Unknown')
            print(f"✗ {response.status_code}: {error_msg[:80]}")
            
    except Exception as e:
        print(f"✗ Exception: {str(e)[:80]}")

print(f"\n{'='*60}")
