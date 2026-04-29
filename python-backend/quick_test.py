import requests
import json

IMAGE_PATH = r"C:\Users\ASUS\.gemini\antigravity\brain\e1215a5a-c810-4bf3-a51f-9f9bf1c3d9c2\test_breakfast_meal_1769951034444.png"

print("Testing food analysis...")

with open(IMAGE_PATH, 'rb') as f:
    try:
        response = requests.post(
           "http://localhost:8000/analyze-food",
            files={'file': f},
            timeout=30
        )
        
        if response.status_code == 200:
            result = response.json()
            print("\n✅ SUCCESS!")
            print(json.dumps(result, indent=2))
            
            with open("success.json", "w") as out:
                json.dump(result, out, indent=2)
        else:
            print(f"\n❌ ERROR {response.status_code}")
            print(response.text)
            
            with open("error.txt", "w") as out:
                out.write(f"Status: {response.status_code}\n")
                out.write("=" * 60 + "\n\n")
                out.write(response.text)
            
            print("\nFull error saved to error.txt")
            
    except Exception as e:
        print(f"\n❌ Exception: {type(e).__name__}: {e}")
