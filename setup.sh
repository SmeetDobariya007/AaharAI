#!/bin/bash
# Quick Setup Script for CalAI - Mac/Linux
# Run this script to set up the development environment

echo "========================================"
echo "   CalAI Zero-Cost Setup Script"
echo "========================================"
echo ""

# Check Python
echo "[1/6] Checking Python installation..."
if ! command -v python3 &> /dev/null; then
    echo "ERROR: Python not found! Please install Python 3.10+"
    exit 1
fi
echo "  ✅ Python found!"

# Check PostgreSQL
echo ""
echo "[2/6] Checking PostgreSQL..."
if ! command -v psql &> /dev/null; then
    echo "⚠️  PostgreSQL not found in PATH"
    echo "Please make sure PostgreSQL is installed"
else
    echo "  ✅ PostgreSQL found!"
fi

# Set up Python backend
echo ""
echo "[3/6] Setting up Python backend..."
cd python-backend
if [ ! -d "venv" ]; then
    echo "  Creating virtual environment..."
    python3 -m venv venv
fi

echo "  Activating virtual environment..."
source venv/bin/activate

echo "  Installing dependencies..."
pip install -r requirements.txt --quiet

# Create .env if not exists
if [ ! -f ".env" ]; then
    echo "  Creating .env file..."
    cp .env.example .env
    echo ""
    echo "  ⚠️  IMPORTANT: Please edit python-backend/.env and add your Google API key"
    echo "  Get it FREE from: https://ai.google.dev/"
fi

# Run database migrations
echo ""
echo "[4/6] Running database migrations..."
echo "  Please enter your PostgreSQL password when prompted"
cd ../database/migrations
psql -U postgres -d calai_db -f 001_add_pgvector.sql
psql -U postgres -d calai_db -f 002_users_auth.sql

echo ""
echo "[5/6] Setup complete!"
echo ""
echo "========================================"
echo "   Next Steps:"
echo "========================================"
echo ""
echo "1. Get FREE Google API key: https://ai.google.dev/"
echo "2. Edit python-backend/.env and add GOOGLE_API_KEY=your-key"
echo "3. Run: cd python-backend"
echo "4. Run: source venv/bin/activate"
echo "5. Run: python main.py"
echo "6. (Optional) Import USDA foods: python scripts/import_usda.py"
echo ""
echo "[6/6] Would you like to start the backend now? (y/n)"
read START_BACKEND

if [ "$START_BACKEND" = "y" ]; then
    cd ../python-backend
    source venv/bin/activate
    python main.py
fi
