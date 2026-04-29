# AaharAI — AI-Powered Calorie Tracker

AaharAI is a full-stack mobile application that uses **Google Gemini Vision AI** and **RAG (Retrieval-Augmented Generation)** to identify Indian and international foods from photos and track daily nutrition automatically.

---

## Features

- **AI Food Recognition** — Snap a photo; Gemini Vision identifies food items, quantities, and nutrition
- **Indian Food RAG** — pgvector-powered semantic search for accurate Indian food nutrition data
- **Daily Calorie Log** — Track meals, calories, protein, carbs, and fats per day
- **User Authentication** — JWT-based secure login and registration
- **Manual Food Search** — Search and add foods from the built-in database
- **Profile & Goals** — Set calorie targets based on BMI and activity level
- **Cross-Platform** — Flutter app runs on Android, iOS, and Web
- **100% Free to Run** — Gemini API free tier (1500 requests/day), local PostgreSQL, no paid services required

---

## Tech Stack

| Layer | Technology |
|---|---|
| Mobile App | Flutter 3.x (Dart) |
| Backend API | FastAPI (Python) |
| Database | PostgreSQL + pgvector |
| AI Vision | Google Gemini 1.5 Flash |
| Embeddings | Google Gemini Embeddings |
| Food Search | pgvector semantic similarity |
| Auth | JWT (python-jose) |
| Caching | Redis (optional) |

---

## Project Structure

```
AaharAI/
├── calorie_tracker_flutter/    # Flutter mobile app
│   ├── lib/
│   │   ├── main.dart
│   │   ├── models/             # Data models
│   │   ├── screens/            # UI screens
│   │   └── services/           # API service layer
│   └── pubspec.yaml
│
├── python-backend/             # FastAPI backend
│   ├── main.py                 # API routes + Gemini integration
│   ├── auth.py                 # JWT authentication
│   ├── requirements.txt
│   ├── .env.example            # Environment variable template
│   └── scripts/                # DB import & utility scripts
│
├── database/
│   └── migrations/             # PostgreSQL migration SQL files
│
├── setup.sh                    # Unix setup script
├── setup.bat                   # Windows setup script
└── SETUP.md                    # Detailed setup guide
```

---

## Getting Started

### Prerequisites

- Python 3.10+
- Flutter 3.x SDK
- PostgreSQL 14+ with [pgvector](https://github.com/pgvector/pgvector) extension
- Google Gemini API key — free at [ai.google.dev](https://ai.google.dev/)
- Redis (optional, for caching)

---

### 1. Clone the Repository

```bash
git clone https://github.com/SmeetDobariya007/AaharAI.git
cd AaharAI
```

---

### 2. Set Up the Database

```bash
# Create database
psql -U postgres -c "CREATE DATABASE calai_db;"

# Run migrations in order
psql -U postgres -d calai_db -f database/migrations/001_add_pgvector.sql
psql -U postgres -d calai_db -f database/migrations/002_users_auth.sql
psql -U postgres -d calai_db -f database/migrations/003_add_pgvector.sql
psql -U postgres -d calai_db -f database/migrations/004_openfoodfacts_support.sql
```

---

### 3. Set Up the Python Backend

```bash
cd python-backend

# Create and activate virtual environment
python -m venv venv
source venv/bin/activate        # Mac/Linux
venv\Scripts\activate           # Windows

# Install dependencies
pip install -r requirements.txt

# Configure environment variables
cp .env.example .env            # Mac/Linux
copy .env.example .env          # Windows

# Edit .env and fill in your values:
# GOOGLE_API_KEY=AIza...
# DATABASE_URL=postgresql://...
# JWT_SECRET_KEY=your-secret-key
```

---

### 4. Start the Backend

```bash
python main.py
# Server starts at http://localhost:8000
# Docs available at http://localhost:8000/docs
```

**Verify it's working:**
```bash
curl http://localhost:8000/health
# {"status":"healthy","google_gemini":true,"cost":"FREE"}
```

---

### 5. (Optional) Import Indian Food Database

```bash
# Import Indian foods with semantic embeddings
python scripts/import_indian_foods.py

# Import USDA foods (~500 items)
python scripts/import_usda.py
```

---

### 6. Run the Flutter App

```bash
cd calorie_tracker_flutter

# Install dependencies
flutter pub get

# Update the API base URL in lib/services/api_service.dart
# Change: static const String baseUrl = 'http://localhost:8000';

# Run the app
flutter run
```

---

## API Endpoints

| Method | Endpoint | Description |
|---|---|---|
| `POST` | `/auth/register` | Register a new user |
| `POST` | `/auth/login` | Login, returns JWT token |
| `POST` | `/analyze-food` | Analyze food image with Gemini |
| `GET` | `/food/search` | Search food database |
| `GET` | `/daily-log/{date}` | Get daily nutrition log |
| `POST` | `/daily-log` | Add food entry to log |
| `DELETE` | `/daily-log/{id}` | Remove food entry |
| `GET` | `/profile` | Get user profile & goals |
| `PUT` | `/profile` | Update profile & calorie targets |
| `GET` | `/health` | Health check |

Full interactive API docs: `http://localhost:8000/docs`

---

## Environment Variables

Create `python-backend/.env` from `.env.example`:

```env
# Required
GOOGLE_API_KEY=AIza...                          # Gemini API key (free)
DATABASE_URL=postgresql://user:pass@localhost/calai_db
JWT_SECRET_KEY=your-random-secret-key

# Optional
USDA_API_KEY=your-usda-key                      # Free at fdc.nal.usda.gov
REDIS_URL=redis://localhost:6379
```

---

## Free Tier Limits

| Service | Free Allowance |
|---|---|
| Google Gemini Vision | 1,500 requests/day |
| Google Gemini Embeddings | Unlimited |
| USDA Nutrition API | Unlimited |
| PostgreSQL (self-hosted) | Unlimited |

**Total monthly cost: $0** for development.

---

## Roadmap

- [x] AI food photo analysis (Gemini Vision)
- [x] Indian food RAG with pgvector
- [x] User authentication (JWT)
- [x] Daily nutrition logging
- [x] Profile & calorie goals
- [ ] Password recovery via email
- [ ] JWT token refresh
- [ ] Multi-item meal UI
- [ ] Barcode scanner integration
- [ ] Progress charts & weekly summaries
- [ ] Manual food entry editing

---

## Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/your-feature`
3. Commit your changes: `git commit -m "Add your feature"`
4. Push and open a Pull Request

---

## License

MIT License — see [LICENSE](LICENSE) for details.

---

Built with Google Gemini AI for smart Indian food nutrition tracking.
