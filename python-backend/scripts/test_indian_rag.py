"""
Comprehensive RAG test for Indian cuisines.
Tests: exact names, colloquial, Gemini-style, misspellings, synonyms.
Hits the /search-food API endpoint.
"""
import requests, sys, json
sys.stdout.reconfigure(encoding='utf-8')

BASE = "http://localhost:8000"

# (query, expected_substring_in_result) - expected is case-insensitive substring
TEST_CASES = [
    # === EXACT MATCH (display_name) ===
    ("Butter Chicken",         "butter chicken"),
    ("Masala Dosa",            "dosa"),
    ("Gulab Jamun",            "gulab jamun"),
    ("Paneer Butter Masala",   "paneer"),
    ("Dal Makhani",            "dal makhani"),
    ("Chicken Biryani",        "biryani"),
    ("Samosa",                 "samosa"),
    ("Idli",                   "idli"),
    ("Chole Bhature",          "chole"),
    ("Palak Paneer",           "palak paneer"),

    # === CASUAL / SHORT QUERIES ===
    ("dal",                    "dal"),
    ("roti",                   "roti"),
    ("biryani",                "biryani"),
    ("naan",                   "naan"),
    ("paratha",                "paratha"),
    ("kheer",                  "kheer"),
    ("dosa",                   "dosa"),

    # === GEMINI-STYLE DESCRIPTIONS ===
    ("Indian flatbread",       "roti"),
    ("lentil curry",           "dal"),
    ("cottage cheese curry",   "paneer"),
    ("fried dough in syrup",   "jalebi"),
    ("rice pudding",           "kheer"),
    ("yogurt drink",           "lassi"),
    ("spiced tea",             "chai"),

    # === MISSPELLINGS ===
    ("paneer tikka masla",     "paneer"),
    ("rasgula",                "rasgulla"),
    ("chole bhature",          "chole"),
    ("aloo paratha",           "paratha"),

    # === ENGLISH-HINDI SYNONYMS ===
    ("okra",                   "bhindi"),
    ("bitter gourd",           "karela"),
]

def run_tests():
    print("INDIAN CUISINE RAG VERIFICATION TEST")
    
    # Check backend health first
    try:
        r = requests.get(f"{BASE}/health", timeout=5)
        health = r.json()
        print(f"Backend: {health.get('status', '?')}")
    except Exception as e:
        print(f"Backend not reachable at {BASE}: {e}")
        return

    print(f"Running {len(TEST_CASES)} test queries...")

    passed = 0
    failed = 0
    match_types = {"vector": 0, "text": 0, "ilike": 0, "none": 0}
    details = []

    for query, expected in TEST_CASES:
        try:
            r = requests.get(
                f"{BASE}/search-food",
                params={"query": query, "limit": 3},
                timeout=15
            )
            data = r.json()
            results = data.get("results", [])

            if results:
                top = results[0]
                name = top.get("display_name", top.get("name", "?"))
                sim = float(top.get("similarity", 0))
                mt = top.get("match_type", "?")
                match_types[mt] = match_types.get(mt, 0) + 1

                ok = False
                for res in results[:3]:
                    res_name = (res.get("display_name", "") + " " + res.get("name", "")).lower()
                    if expected.lower() in res_name:
                        ok = True
                        break

                status = "PASS" if ok else "FAIL"
                if ok:
                    passed += 1
                else:
                    failed += 1
                
                print(f"  {status} | {query} -> {name} [{mt}, {sim:.2f}]")
                details.append({
                    "query": query, "expected": expected, "result": name,
                    "similarity": sim, "match_type": mt, "status": status,
                    "all_results": [r.get("display_name", r.get("name", "?")) for r in results[:3]]
                })
            else:
                failed += 1
                match_types["none"] += 1
                print(f"  FAIL | {query} -> (no results)")
                details.append({
                    "query": query, "expected": expected, "result": None,
                    "similarity": 0, "match_type": "none", "status": "FAIL",
                    "all_results": []
                })

        except Exception as e:
            failed += 1
            print(f"  ERROR | {query} -> {e}")
            details.append({
                "query": query, "expected": expected, "result": None,
                "similarity": 0, "match_type": "error", "status": "ERROR",
                "all_results": []
            })

    total = passed + failed
    rate = (passed / total * 100) if total > 0 else 0

    summary = {
        "passed": passed, "failed": failed, "total": total,
        "rate_pct": round(rate, 1), "match_types": match_types,
        "verdict": "PASS" if rate >= 80 else "FAIL",
        "details": details
    }

    # Write JSON results
    import os
    out_path = os.path.join(os.path.dirname(__file__), "indian_rag_results.json")
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(summary, f, indent=2, ensure_ascii=False)

    print(f"\nRESULTS: {passed}/{total} passed ({rate:.0f}%)")
    print(f"Vector: {match_types.get('vector', 0)} | Text: {match_types.get('text', 0)} | ILIKE: {match_types.get('ilike', 0)} | None: {match_types.get('none', 0)}")
    print(f"Verdict: {'PASS' if rate >= 80 else 'FAIL'}")
    print(f"Details saved to: {out_path}")

if __name__ == "__main__":
    run_tests()
