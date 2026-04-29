"""Test pgvector semantic search via the AaharAI API"""
import requests, json, sys

# Fix Windows encoding
sys.stdout.reconfigure(encoding='utf-8')

BASE = "http://localhost:8000"

print("=" * 60)
print("Testing pgvector Semantic Search")
print("=" * 60)

test_queries = [
    "apple",
    "banana",
    "chicken breast",
    "OJ",
    "grilled meat",
    "Indian flatbread",
    "morning cereal",
    "protein shake",
    "brocoli",
    "chiken tikka",
    "paneer tikka",
    "dal makhani",
]

for query in test_queries:
    try:
        r = requests.get(f"{BASE}/search-food", params={"query": query, "limit": 3}, timeout=15)
        data = r.json()
        
        results = data.get('results', [])
        match_type = results[0].get('match_type', '?') if results else 'none'
        
        print(f"\n>> \"{query}\" -> {len(results)} results [{match_type}]")
        for item in results[:3]:
            sim = item.get('similarity', 0)
            mt = item.get('match_type', '?')
            print(f"   {sim:.3f} [{mt}] {item['name']}")
    except Exception as e:
        print(f"\n>> \"{query}\" -> ERROR: {e}")

print("\n" + "=" * 60)
print("Search tests complete")
print("=" * 60)
