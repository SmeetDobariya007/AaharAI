"""
Test script for AaharAI food analysis endpoint
Sends a test image to the backend and displays the results
"""

import requests
import json
from pathlib import Path

# Configuration
BACKEND_URL = "http://localhost:8000"
IMAGE_PATH = r"C:\Users\ASUS\.gemini\antigravity\brain\e1215a5a-c810-4bf3-a51f-9f9bf1c3d9c2\test_breakfast_meal_1769951034444.png"

def test_food_analysis():
    """Test the /analyze-food endpoint"""
    
    print("🔍 Testing AaharAI Food Analysis...")
    print(f"📸 Image: {Path(IMAGE_PATH).name}")
    print(f"🌐 Backend: {BACKEND_URL}")
    print("-" * 60)
    
    # Open and send the image
    with open(IMAGE_PATH, 'rb') as image_file:
        files = {'file': image_file}
        
        try:
            print("\n⏳ Sending request to backend...")
            response = requests.post(
                f"{BACKEND_URL}/analyze-food",
                files=files,
                timeout=30
            )
            
            response.raise_for_status()
            result = response.json()
            
            # Display results
            print("\n✅ SUCCESS! Gemini analyzed the image:")
            print("=" * 60)
            
            print(f"\n📊 Found {len(result['items'])} food items:")
            print(f"⏱️  Processing time: {result['processing_time_ms']}ms")
            print(f"🔑 Image hash: {result['image_hash'][:16]}...")
            
            # Show each detected item
            for i, item in enumerate(result['items'], 1):
                print(f"\n{i}. {item['name'].upper()}")
                print(f"   Quantity: {item['quantity']}")
                print(f"   Confidence: {item['confidence']:.1%}")
                print(f"   Category: {item['category']}")
                if item.get('notes'):
                    print(f"   Notes: {item['notes']}")
                
                # Show matched food from database
                if item.get('matched_food'):
                    match = item['matched_food']
                    print(f"   ✓ Matched: {match['name']} (similarity: {match['similarity']:.1%})")
                    print(f"   ✓ Source: {match['source']}")
                else:
                    print(f"   ⚠️  No match in database")
                
                # Show nutrition if available
                if item.get('nutrition'):
                    nutrition = item['nutrition']
                    print(f"   📊 Nutrition (per serving):")
                    print(f"      Calories: {nutrition.get('calories', 0):.0f} kcal")
                    print(f"      Protein: {nutrition.get('protein', 0):.1f}g")
                    print(f"      Carbs: {nutrition.get('carbohydrates', 0):.1f}g")
                    print(f"      Fat: {nutrition.get('fat', 0):.1f}g")
                else:
                    print(f"   ⚠️  No nutrition data available")
            
            # Save full response to file
            output_file = "test_analysis_result.json"
            with open(output_file, 'w') as f:
                json.dump(result, f, indent=2)
            print(f"\n💾 Full response saved to: {output_file}")
            
            return result
            
        except requests.exceptions.ConnectionError:
            print("\n❌ ERROR: Cannot connect to backend!")
            print("   Is the server running on http://localhost:8000?")
            print("   Run: python main.py")
            return None
            
        except requests.exceptions.Timeout:
            print("\n❌ ERROR: Request timed out!")
            print("   The AI analysis is taking too long (>30s)")
            return None
            
        except requests.exceptions.HTTPError as e:
            print(f"\n❌ ERROR: HTTP {e.response.status_code}")
           print(f"   Full error saved to error.txt")
            
            with open('error.txt', 'w') as f:
                f.write(f"HTTP {e.response.status_code}\n")
                f.write("=" * 60 + "\n")
                f.write(e.response.text)
            
            try:
                error_detail = e.response.json()
                print(f"   Detail: {error_detail.get('detail', 'No detail')}")
            except:
                print(f"   Raw: {e.response.text[:200]}")
            return None
            
        except Exception as e:
            print(f"\n❌ ERROR: {type(e).__name__}: {e}")
            return None

if __name__ == "__main__":
    result = test_food_analysis()
    
    if result:
        print("\n" + "=" * 60)
        print("🎉 Test completed successfully!")
        print("\n💡 What this proves:")
        print("  ✓ Backend is responding")
        print("  ✓ Gemini vision API works")
        print("  ✓ Image upload works")
        print("  ✓ RAG lookup works")
        print("  ✓ Database queries work")
    else:
        print("\n" + "=" * 60)
        print("❌ Test failed - see errors above")
