"""
Test with gemini-1.5-flash and v1beta endpoint
Maybe gemini-pro-vision is deprecated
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

# Test different model/endpoint combinations
tests = [
    {
        "name": "gemini-1.5-flash with v1beta",
        "url": f"https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key={API_KEY}"
    },
    {
        "name": "gemini-1.5-flash with v1",
        "url": f"https://generativelanguage.googleapis.com/v1/models/gemini-1.5-flash:generateContent?key={API_KEY}"
    },
    {
        "name": "gemini-pro with v1",
        "url": f"https://generativelanguage.googleapis.com/v1/models/gemini-pro:generateContent?key={API_KEY}"
    }
]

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

for test in tests:
    print(f"\n{'='*60}")
    print(f"Testing: {test['name']}")
    print(f"URL: {test['url'][:80]}...")
    
    try:
        response = requests.post(test['url'], json=payload, timeout=30)
        
        print(f"Status: {response.status_code}")
        
        if response.status_code == 200:
            result = response.json()
            print(f"✅ SUCCESS!")
            
            if 'candidates' in result:
                text = result['candidates'][0]['content']['parts'][0]['text']
                print(f"\n📝 Gemini says:\n{text[:200]}...")
                
                with open(f'working_config.json', 'w') as f:
                    json.dump({
                        "working_model": test['name'],
                        "url": test['url'],
                        "response": result
                    }, f, indent=2)
                print(f"💾 Saved winning config to working_config.json")
                break
        else:
            error = response.json()
            print(f"✗ {error.get('error', {}).get('message', 'Unknown error')[:100]}")
            
    except Exception as e:
        print(f"✗ Exception: {str(e)[:100]}")

print(f"\n{'='*60}")
print("Testing complete!")
