"""
List all models available to this API key
This will tell us what we actually have access to
"""

import requests
import os
import json
from dotenv import load_dotenv

load_dotenv()

API_KEY = os.getenv("GOOGLE_API_KEY")

# List models endpoint
url = f"https://generativelanguage.googleapis.com/v1beta/models?key={API_KEY}"

print("Checking which models are available to this API key...")
print(f"Key: ...{API_KEY[-10:]}\n")

try:
    response = requests.get(url, timeout=10)
    
    if response.status_code == 200:
        result = response.json()
        
        if 'models' in result:
            print(f"✅ Found {len(result['models'])} available models:\n")
            
            for model in result['models']:
                name = model.get('name', 'unknown')
                display_name = model.get('displayName', '')
                methods = ', '.join(model.get('supportedGenerationMethods', []))
                
                print(f"  • {name}")
                if display_name:
                    print(f"    Display: {display_name}")
                if methods:
                    print(f"    Methods: {methods}")
                print()
            
            # Save full list
            with open('available_models.json', 'w') as f:
                json.dump(result, f, indent=2)
            print("💾 Saved to available_models.json")
        else:
            print("⚠️  No models found in response")
            print(json.dumps(result, indent=2))
    else:
        print(f"❌ Error {response.status_code}")
        print(response.text)
        
except Exception as e:
    print(f"❌ Exception: {e}")
