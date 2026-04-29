# 🎉 CalAI - FREE Development Setup with Google Gemini

## 💰 ZERO Cost Development!

Using **Google's Gemini API** (completely FREE):
- ✅ **Gemini 1.5 Flash** - Free vision model with 1500 requests/day
- ✅ **Gemini Embeddings** - Free text embeddings
- ✅ **USDA API** - Free nutrition data
- ✅ **No credit card required** for development!

---

## 🚀 Quick Start (5 Steps)

### 1. Get FREE Google API Key (2 minutes)

```bash
# Visit Google AI Studio
https://ai.google.dev/

# Steps:
1. Click "Get API Key in Google AI Studio"
2. Click "Create API Key"
3. Copy your key (starts with "AIza...")
4. Done! No credit card required
```

### 2. Set Up Database

```bash
# Install pgvector extension
# Ubuntu/Debian:
sudo apt install postgresql-15-pgvector

# macOS:
brew install pgvector

# Windows: Download from
https://github.com/pgvector/pgvector/releases

# Run migrations
psql -U postgres -d calai_db -f database/migrations/001_add_pgvector.sql
psql -U postgres -d calai_db -f database/migrations/002_users_auth.sql
```

### 3. Set Up Python Backend

```bash
cd python-backend

# Create virtual environment
python -m venv venv

# Activate
venv\Scripts\activate  # Windows
source venv/bin/activate  # Mac/Linux

# Install dependencies
pip install -r requirements.txt

# Configure environment
copy .env.example .env  # Windows
cp .env.example .env    # Mac/Linux

# Edit .env and add:
GOOGLE_API_KEY=AIza...your-key-here
USDA_API_KEY=your-usda-key  # Optional (also free)
```

### 4. Start Backend

```bash
# Start Python backend
python main.py

# You should see:
# ✅ Google Gemini API configured
# ✅ Connected to PostgreSQL
# INFO: Uvicorn running on http://0.0.0.0:8000
```

### 5. Import Foods (Optional)

```bash
# Import top 500 foods from USDA with embeddings
python scripts/import_usda.py

# Takes ~10-15 minutes
# Creates embeddings using FREE Google Gemini API
```

---

## 🧪 Test It!

```bash
# Health check
curl http://localhost:8000/health

# Response:
{
  "status": "healthy",
  "google_gemini": true,
  "cost": "FREE (Development Mode)"
}

# Analyze food image
curl -X POST http://localhost:8000/analyze-food \
  -F "file=@pizza.jpg" | jq

# Response:
{
  "items": [
    {
      "name": "cheese pizza",
      "quantity": "2 slices",
      "confidence": 0.92,
      "nutrition": {
        "calories": 570,
        "protein": 24,
        ...
      }
    }
  ],
  "processing_time_ms": 1234
}
```

---

## 📊 Free Tier Limits

| Service | Free Limit | Cost After |
|---------|------------|------------|
| Google Gemini Vision | 1500 requests/day | $0.00 |
| Google Embeddings | Unlimited | $0.00 |
| USDA API | Unlimited | $0.00 |
| PostgreSQL (local) | Unlimited | $0.00 |
| Redis (local) | Unlimited | $0.00 |

**Total Monthly Cost: $0** 🎉

---

## ⚙️ Optional: Redis Cache (Recommended)

```bash
# Using Docker
docker run -d -p 6379:6379 redis:alpine

# Or install locally
# Windows: https://github.com/tporadowski/redis/releases
# Mac: brew install redis && brew services start redis
# Linux: sudo apt install redis-server

# App works fine without Redis, just slower
```

---

## 🐛 Troubleshooting

### "Google API key error"
```bash
# Verify key is set
cat python-backend/.env | grep GOOGLE

# Make sure it starts with "AIza"
# Get new key: https://ai.google.dev/
```

### "pgvector not found"
```bash
# Install pgvector extension
# See: https://github.com/pgvector/pgvector#installation
```

### "USDA import fails"
```bash
# Get free USDA API key
https://fdc.nal.usda.gov/api-key-signup.html

# Add to .env
USDA_API_KEY=your-key-here
```

---

## 🔄 Migrate to Production Later

When ready for production, you can easily switch:

```python
# Option 1: Keep using Gemini (still free with higher limits)
# No changes needed

# Option 2: Upgrade to Claude/OpenAI
# Just change API keys in .env
ANTHROPIC_API_KEY=sk-ant-...  # ~$10-60/month
```

---

## ✅ Verification Checklist

- [ ] Got Google API key from https://ai.google.dev/
- [ ] PostgreSQL running with pgvector
- [ ] Python backend starts successfully
- [ ] `/health` returns `"google_gemini": true`
- [ ] Can analyze test image
- [ ] (Optional) USDA foods imported

---

## 🎯 Next Steps

1. ✅ **Backend running** (you're here!)
2. ⏳ **Update Flutter app** to connect to Python backend
3. ⏳ **Add barcode scanning**
4. ⏳ **Add depth sensing** (ARCore/ARKit)
5. ⏳ **Deploy to production** (when ready)

---

## 💡 Pro Tips

- **Rate Limits**: 1500 requests/day is ~62/hour - perfect for development
- **Caching**: Use Redis to cache results and save API calls
- **Testing**: Test with small dataset first before importing all 500 foods
- **Production**: When ready, upgrade to paid tier for unlimited requests

Enjoy zero-cost development with Google Gemini! 🚀
