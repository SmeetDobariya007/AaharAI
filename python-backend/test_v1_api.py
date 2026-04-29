"""
Test with v1 API endpoint instead of v1beta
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

# Try v1 API endpoint instead of v1beta
url = f"https://generativelanguage.googleapis.com/v1/models/gemini-pro-vision:generateContent?key={API_KEY}"

payload = {
    "contents": [{
        "parts": [
            {"text": "List all the food items you see in this image."},
            {
                "inline_data": {
                    "mime_type": "image/png",
                    "data": image_data
                }
            }
        ]
    }]
}

print("Testing Gemini via v1 API (instead of v1beta)...")
print(f"Key: ...{API_KEY[-10:]}")

try:
    response = requests.post(url, json=payload, timeout=30)
    
    print(f"\nStatus: {response.status_code}")
    
    if response.status_code == 200:
        result = response.json()
        print("\n✅ SUCCESS with v1 API!")
        
        # Extract text
        if 'candidates' in result:
            text = result['candidates'][0]['content']['parts'][0]['text']
            print(f"\n📝 Gemini detected:\n{text}")
           
            with open('v1_success.json', 'w') as f:
                json.dump(result, f, indent=2)
            print("\n💾 Saved to v1_success.json")
    else:
        print(f"\n❌ ERROR")
        print(response.text[:500])
        
except Exception as e:
    print(f"\n❌ Exception: {e}")
