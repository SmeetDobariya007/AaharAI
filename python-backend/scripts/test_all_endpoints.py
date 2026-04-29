"""Test all new CRUD and auth endpoints"""
import requests, json, sys
sys.stdout.reconfigure(encoding='utf-8')

BASE = "http://localhost:8000"

def test(method, path, data=None, headers=None, params=None):
    try:
        r = getattr(requests, method)(f"{BASE}{path}", json=data, headers=headers, params=params, timeout=10)
        status = r.status_code
        body = r.json() if r.headers.get('content-type','').startswith('application/json') else r.text
        return status, body
    except Exception as e:
        return 0, str(e)

results = {}

# 1. Root
s, b = test("get", "/")
results["GET /"] = {"status": s, "version": b.get("version","?") if isinstance(b,dict) else "?"}
print(f"1. GET / -> {s} (v{results['GET /']['version']})")

# 2. Health
s, b = test("get", "/health")
results["GET /health"] = {"status": s}
print(f"2. GET /health -> {s}")

# 3. Register 
s, b = test("post", "/auth/register", {
    "email": "test@example.com",
    "password": "Test1234!",
    "name": "Test User",
    "height_cm": 175.5,
    "weight_kg": 72.0,
    "age": 25,
    "gender": "male",
    "activity_level": "moderate",
    "goal_type": "fat_loss"
})
results["POST /auth/register"] = {"status": s}
token = b.get("token") if isinstance(b, dict) else None
goals = b.get("goals", {}) if isinstance(b, dict) else {}
print(f"3. POST /auth/register -> {s}")
if goals:
    print(f"   BMI: {goals.get('bmi')}, TDEE: {goals.get('tdee')}, Calories: {goals.get('daily_calorie_goal')}")
    print(f"   Protein: {goals.get('protein_goal_g')}g, Carbs: {goals.get('carb_goal_g')}g, Fat: {goals.get('fat_goal_g')}g")

# 4. Login
s, b = test("post", "/auth/login", {"email": "test@example.com", "password": "Test1234!"})
results["POST /auth/login"] = {"status": s}
token = b.get("token") if isinstance(b, dict) else token
print(f"4. POST /auth/login -> {s}")

auth_headers = {"Authorization": f"Bearer {token}"} if token else {}

# 5. Get profile
s, b = test("get", "/auth/me", headers=auth_headers)
results["GET /auth/me"] = {"status": s}
if isinstance(b, dict):
    print(f"5. GET /auth/me -> {s} (BMI: {b.get('bmi')}, Class: {b.get('bmi_classification')})")
else:
    print(f"5. GET /auth/me -> {s}")

# 6. Update profile (change goal)
s, b = test("put", "/auth/profile", {"goal_type": "muscle_gain", "weight_kg": 75}, headers=auth_headers)
results["PUT /auth/profile"] = {"status": s}
new_goals = b.get("goals", {}) if isinstance(b, dict) else {}
print(f"6. PUT /auth/profile -> {s}")
if new_goals:
    print(f"   New goals (muscle_gain): Cal={new_goals.get('daily_calorie_goal')}, P={new_goals.get('protein_goal_g')}g")

# 7. List food items
s, b = test("get", "/food-items", params={"limit": 3})
results["GET /food-items"] = {"status": s}
items = b.get("items", []) if isinstance(b, dict) else []
total = b.get("total", 0) if isinstance(b, dict) else 0
print(f"7. GET /food-items -> {s} ({total} total, showing {len(items)})")

# 8. Get single food item
if items:
    fid = items[0]["id"]
    s, b = test("get", f"/food-items/{fid}")
    results["GET /food-items/:id"] = {"status": s}
    print(f"8. GET /food-items/{fid} -> {s} ({b.get('name','?') if isinstance(b,dict) else '?'})")

# 9. Get food nutrition
s, b = test("get", f"/food-items/{fid}/nutrition")
results["GET /food-items/:id/nutrition"] = {"status": s}
print(f"9. GET /food-items/{fid}/nutrition -> {s}")

# 10. Search
s, b = test("get", "/search", params={"q": "chicken"})
results["GET /search"] = {"status": s}
sr = b.get("results", []) if isinstance(b, dict) else []
print(f"10. GET /search?q=chicken -> {s} ({len(sr)} results)")

# 11. Daily log
s, b = test("get", "/daily-log", params={"date": "2026-02-19"})
results["GET /daily-log"] = {"status": s}
print(f"11. GET /daily-log -> {s}")

# 12. Add to daily log  
s, b = test("post", "/daily-log", {"food_id": fid, "meal_type": "lunch", "servings": 1.5})
results["POST /daily-log"] = {"status": s}
print(f"12. POST /daily-log -> {s} ({b.get('message','') if isinstance(b,dict) else ''})")

# 13. Get daily log again (should have the entry)
s, b = test("get", "/daily-log")
results["GET /daily-log (after)"] = {"status": s}
mc = b.get("meal_count", 0) if isinstance(b, dict) else 0
totals = b.get("totals", {}) if isinstance(b, dict) else {}
print(f"13. GET /daily-log (after) -> {s} ({mc} meals, {totals.get('calories',0):.0f} cal)")

# 14. Nutrients list
s, b = test("get", "/nutrients")
results["GET /nutrients"] = {"status": s}
print(f"14. GET /nutrients -> {s} ({len(b) if isinstance(b,list) else 0} nutrients)")

# 15. Stats
s, b = test("get", "/stats")
results["GET /stats"] = {"status": s}
print(f"15. GET /stats -> {s}")

# Summary
print(f"\n{'='*50}")
passed = sum(1 for v in results.values() if v["status"] in (200, 201))
print(f"Results: {passed}/{len(results)} passed")
failed = [k for k, v in results.items() if v["status"] not in (200, 201)]
if failed:
    print(f"Failed: {failed}")
print(f"{'='*50}")

# Save results
with open("test_crud_results.json", "w") as f:
    json.dump(results, f, indent=2)
