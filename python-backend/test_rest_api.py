"""
Test Gemini API directly using REST API instead of SDK
This bypasses any SDK version issues
"""

import requests
import os
import json
import base64
from dotenv import load_dotenv
from PIL import Image
import io

load_dotenv()

API_KEY = os.getenv("GOOGLE_API_KEY")
IMAGE_PATH = r"C:\Users\ASUS\.gemini\antigravity\brain\e1215a5a-c810-4bf3-a51f-9f9bf1c3d9c2\test_breakfast_meal_1769951034444.png"

# Load and encode image
with open(IMAGE_PATH, 'rb') as f:
    image_data = base64.b64encode(f.read()).decode('utf-8')

# REST API endpoint
url = f"https://generativelanguage.googleapis.com/v1beta/models/gemini-pro-vision:generateContent?key={API_KEY}"

# Request payload
payload = {
    "contents": [{
        "parts": [
            {"text": "What food items are in this image?"},
            {
                "inline_data": {
                    "mime_type": "image/png",
                    "data": image_data
                }
            }
        ]
    }]
}

print("Testing Gemini via REST API...")
print(f"URL: {url[:80]}...")

try:
    response = requests.post(url, json=payload, timeout=30)
    
    print(f"\nStatus: {response.status_code}")
    
    if response.status_code == 200:
        result = response.json()
        print("\n✅ SUCCESS via REST API!")
        print(json.dumps(result, indent=2))
        
        # Extract text
        if 'candidates' in result:
            text = result['candidates'][0]['content']['parts'][0]['text']
            print(f"\n📝 Gemini says:\n{text}")
    else:
        print(f"\n❌ ERROR")
        print(response.text)
        
        # Save error
        with open('rest_api_error.txt', 'w') as f:
            f.write(f"Status: {response.status_code}\n")
            f.write("=" * 60 + "\n\n")
            f.write(response.text)
        
except Exception as e:
    print(f"\n❌ Exception: {e}")
