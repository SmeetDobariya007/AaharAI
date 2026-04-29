@echo off
REM Quick Setup Script for CalAI - Windows
REM Run this script to set up the development environment

echo ========================================
echo   CalAI Zero-Cost Setup Script
echo ========================================
echo.

REM Check Python
echo [1/6] Checking Python installation...
python --version >nul 2>&1
if errorlevel 1 (
    echo ERROR: Python not found! Please install Python 3.10+
    pause
    exit /b 1
)
echo   Python found!

REM Check PostgreSQL
echo.
echo [2/6] Checking PostgreSQL...
psql --version >nul 2>&1
if errorlevel 1 (
    echo WARNING: PostgreSQL not found in PATH
    echo Please make sure PostgreSQL is installed
) else (
    echo   PostgreSQL found!
)

REM Set up Python backend
echo.
echo [3/6] Setting up Python backend...
cd python-backend
if not exist "venv" (
    echo   Creating virtual environment...
    python -m venv venv
)

echo   Activating virtual environment...
call venv\Scripts\activate

echo   Installing dependencies...
pip install -r requirements.txt --quiet

REM Create .env if not exists
if not exist ".env" (
    echo   Creating .env file...
    copy .env.example .env
    echo.
    echo   IMPORTANT: Please edit python-backend/.env and add your Google API key
    echo   Get it FREE from: https://ai.google.dev/
)

REM Run database migrations
echo.
echo [4/6] Running database migrations...
echo   Please enter your PostgreSQL password when prompted
cd ..\database\migrations
psql -U postgres -d calai_db -f 001_add_pgvector.sql
psql -U postgres -d calai_db -f 002_users_auth.sql

echo.
echo [5/6] Setup complete!
echo.
echo ========================================
echo   Next Steps:
echo ========================================
echo.
echo 1. Get FREE Google API key: https://ai.google.dev/
echo 2. Edit python-backend\.env and add GOOGLE_API_KEY=your-key
echo 3. Run: cd python-backend
echo 4. Run: python main.py
echo 5. (Optional) Import USDA foods: python scripts/import_usda.py
echo.
echo [6/6] Would you like to start the backend now? (y/n)
set /p START_BACKEND=

if /i "%START_BACKEND%"=="y" (
    cd ..\python-backend
    python main.py
)

pause
