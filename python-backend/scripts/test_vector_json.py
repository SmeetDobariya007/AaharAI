"""Test vector search and save results as JSON"""
import requests, json

BASE = "http://localhost:8000"
queries = [
    "apple", "banana", "chicken breast", "OJ",
    "grilled meat", "Indian flatbread", "morning cereal",
    "protein shake", "brocoli", "chiken tikka",
    "paneer tikka", "dal makhani",
]

results = {}
for q in queries:
    try:
        r = requests.get(f"{BASE}/search-food", params={"query": q, "limit": 3}, timeout=15)
        data = r.json()
        items = data.get('results', [])
        results[q] = [
            {"name": i["name"], "sim": round(i.get("similarity",0), 3), "type": i.get("match_type","?")}
            for i in items[:3]
        ]
    except Exception as e:
        results[q] = [{"error": str(e)}]

with open("vector_test_results.json", "w", encoding="utf-8") as f:
    json.dump(results, f, indent=2, ensure_ascii=False)

print("Saved to vector_test_results.json")
