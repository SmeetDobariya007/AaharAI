"""
AaharAI Authentication Module
JWT-based auth with BMI-based smart goal calculation
"""
from fastapi import APIRouter, HTTPException, Depends, Header
from pydantic import BaseModel
from typing import Optional
import bcrypt
from jose import jwt, JWTError
from datetime import datetime, timedelta
import os
import math
import random
import smtplib
import asyncio
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
import httpx
# Google ID-token verification (from the google-auth package)
from google.oauth2 import id_token as google_id_token
from google.auth.transport import requests as google_requests

router = APIRouter(prefix="/auth", tags=["Authentication"])

# JWT Config
SECRET_KEY = os.getenv("JWT_SECRET", "calai-secret-key-change-in-production-2025")
ALGORITHM = "HS256"
TOKEN_EXPIRE_HOURS = 72

# Google OAuth: comma-separated list of accepted client IDs (web/android/ios).
# The ID token's `aud` claim must match one of these.
GOOGLE_OAUTH_CLIENT_IDS = [
    c.strip() for c in os.getenv("GOOGLE_OAUTH_CLIENT_IDS", "").split(",") if c.strip()
]

# ===== Pydantic Models =====

class RegisterRequest(BaseModel):
    email: str
    password: str
    name: str
    height_cm: Optional[float] = None
    weight_kg: Optional[float] = None
    age: Optional[int] = None
    gender: Optional[str] = "male"  # male, female, other
    activity_level: Optional[str] = "moderate"  # sedentary, light, moderate, active, very_active
    goal_type: Optional[str] = "maintenance"  # fat_loss, muscle_gain, maintenance, lean_bulk

class LoginRequest(BaseModel):
    email: str
    password: str

class ProfileUpdate(BaseModel):
    name: Optional[str] = None
    height_cm: Optional[float] = None
    weight_kg: Optional[float] = None
    age: Optional[int] = None
    gender: Optional[str] = None
    activity_level: Optional[str] = None
    goal_type: Optional[str] = None

class UserResponse(BaseModel):
    id: int
    email: str
    name: Optional[str]
    height_cm: Optional[float]
    weight_kg: Optional[float]
    age: Optional[int]
    gender: Optional[str]
    activity_level: Optional[str]
    goal_type: Optional[str]
    bmi: Optional[float]
    bmr: Optional[int]
    tdee: Optional[int]
    daily_calorie_goal: Optional[int]
    protein_goal_g: Optional[int]
    carb_goal_g: Optional[int]
    fat_goal_g: Optional[int]
    current_streak: Optional[int]
    longest_streak: Optional[int]

# ===== BMI & Goal Calculation =====

ACTIVITY_MULTIPLIERS = {
    "sedentary": 1.2,
    "light": 1.375,
    "moderate": 1.55,
    "active": 1.725,
    "very_active": 1.9,
}

# Goal adjustments (calories relative to TDEE)
GOAL_CALORIE_ADJUSTMENTS = {
    "fat_loss": -500,       # 500 cal deficit
    "maintenance": 0,       # eat at TDEE
    "lean_bulk": 250,       # 250 cal surplus
    "muscle_gain": 500,     # 500 cal surplus
}

# Macro splits as (protein%, carb%, fat%) of total calories
GOAL_MACRO_SPLITS = {
    "fat_loss": (0.35, 0.35, 0.30),      # high protein, moderate carb, moderate fat
    "maintenance": (0.25, 0.50, 0.25),    # balanced
    "lean_bulk": (0.30, 0.45, 0.25),      # high protein, high carb
    "muscle_gain": (0.30, 0.45, 0.25),    # high protein, high carb
}

def calculate_goals(height_cm: float, weight_kg: float, age: int, gender: str,
                    activity_level: str, goal_type: str) -> dict:
    """
    Calculate BMI, BMR (Mifflin-St Jeor), TDEE, and locked macro targets.
    """
    # BMI = weight(kg) / height(m)^2
    height_m = height_cm / 100
    bmi = round(weight_kg / (height_m ** 2), 1)

    # BMR (Mifflin-St Jeor equation)
    if gender == "female":
        bmr = round(10 * weight_kg + 6.25 * height_cm - 5 * age - 161)
    else:
        bmr = round(10 * weight_kg + 6.25 * height_cm - 5 * age + 5)

    # TDEE = BMR × activity multiplier
    multiplier = ACTIVITY_MULTIPLIERS.get(activity_level, 1.55)
    tdee = round(bmr * multiplier)

    # Daily calorie goal (locked to goal type)
    adjustment = GOAL_CALORIE_ADJUSTMENTS.get(goal_type, 0)
    daily_calories = max(1200, tdee + adjustment)  # never below 1200

    # Macro targets (locked)
    p_ratio, c_ratio, f_ratio = GOAL_MACRO_SPLITS.get(goal_type, (0.25, 0.50, 0.25))
    protein_g = round((daily_calories * p_ratio) / 4)   # 4 cal/g protein
    carb_g = round((daily_calories * c_ratio) / 4)       # 4 cal/g carb
    fat_g = round((daily_calories * f_ratio) / 9)        # 9 cal/g fat

    return {
        "bmi": bmi,
        "bmr": bmr,
        "tdee": tdee,
        "daily_calorie_goal": daily_calories,
        "protein_goal_g": protein_g,
        "carb_goal_g": carb_g,
        "fat_goal_g": fat_g,
    }

# ===== JWT Helpers =====

def create_token(user_id: int, email: str) -> str:
    payload = {
        "sub": str(user_id),
        "email": email,
        "exp": datetime.utcnow() + timedelta(hours=TOKEN_EXPIRE_HOURS),
    }
    return jwt.encode(payload, SECRET_KEY, algorithm=ALGORITHM)

def verify_token(token: str) -> dict:
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        return payload
    except JWTError:
        raise HTTPException(status_code=401, detail="Invalid or expired token")

async def get_current_user(authorization: str = Header(None)):
    """Dependency: extract user_id from Bearer token"""
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Missing authorization header")
    token = authorization.replace("Bearer ", "")
    payload = verify_token(token)
    return int(payload["sub"])

# ===== Endpoints =====
# db_pool and redis_client are injected from main.py
_db_pool = None
_redis_client = None

def set_db_pool(pool):
    global _db_pool
    _db_pool = pool

def set_redis_client(client):
    global _redis_client
    _redis_client = client

def get_pool():
    if not _db_pool:
        raise HTTPException(status_code=500, detail="Database not connected")
    return _db_pool

# ===== Email Helper =====

def _send_email_sync(to_email: str, subject: str, body: str):
    """Synchronous email sender — run via asyncio.to_thread."""
    smtp_host = os.getenv("SMTP_HOST", "smtp.gmail.com")
    smtp_port = int(os.getenv("SMTP_PORT", "587"))
    smtp_user = os.getenv("SMTP_USER", "")
    smtp_pass = os.getenv("SMTP_PASSWORD", "")

    if not smtp_user or not smtp_pass:
        print(f"[DEV] OTP email to {to_email}: {body}")
        return  # In dev, just log the OTP

    msg = MIMEMultipart("alternative")
    msg["Subject"] = subject
    msg["From"] = smtp_user
    msg["To"] = to_email
    msg.attach(MIMEText(body, "plain"))

    with smtplib.SMTP(smtp_host, smtp_port) as server:
        server.starttls()
        server.login(smtp_user, smtp_pass)
        server.sendmail(smtp_user, to_email, msg.as_string())

async def send_otp_email(email: str, otp: str):
    subject = "AaharAI — Password Reset OTP"
    body = (
        f"Your OTP for resetting your AaharAI password is:\n\n"
        f"  {otp}\n\n"
        f"This code expires in 10 minutes. Do not share it with anyone."
    )
    await asyncio.to_thread(_send_email_sync, email, subject, body)

# ===== Password Reset Pydantic Models =====

class ForgotPasswordRequest(BaseModel):
    email: str

class VerifyOTPRequest(BaseModel):
    email: str
    otp: str

class ResetPasswordRequest(BaseModel):
    reset_token: str
    new_password: str

@router.post("/register")
async def register(req: RegisterRequest):
    pool = get_pool()

    # Hash password
    password_hash = bcrypt.hashpw(req.password.encode('utf-8'), bcrypt.gensalt()).decode('utf-8')

    # Calculate goals if body metrics provided
    goals = {}
    if req.height_cm and req.weight_kg and req.age:
        goals = calculate_goals(
            req.height_cm, req.weight_kg, req.age,
            req.gender or "male", req.activity_level or "moderate",
            req.goal_type or "maintenance"
        )

    async with pool.acquire() as conn:
        # Check if email exists
        existing = await conn.fetchval("SELECT id FROM Users WHERE email = $1", req.email)
        if existing:
            raise HTTPException(status_code=400, detail="Email already registered")

        user_id = await conn.fetchval("""
            INSERT INTO Users (email, password_hash, name, 
                height_cm, weight_kg, age, gender, activity_level, goal_type,
                bmi, bmr, tdee, daily_calorie_goal, protein_goal_g, carb_goal_g, fat_goal_g)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16)
            RETURNING id
        """, req.email, password_hash, req.name,
            req.height_cm, req.weight_kg, req.age, req.gender,
            req.activity_level, req.goal_type,
            goals.get("bmi"), goals.get("bmr"), goals.get("tdee"),
            goals.get("daily_calorie_goal", 2000),
            goals.get("protein_goal_g", 50),
            goals.get("carb_goal_g", 250),
            goals.get("fat_goal_g", 70))

    token = create_token(user_id, req.email)
    return {
        "token": token,
        "user_id": user_id,
        "goals": goals or {"daily_calorie_goal": 2000, "protein_goal_g": 50, "carb_goal_g": 250, "fat_goal_g": 70},
        "message": "Registration successful"
    }

@router.post("/login")
async def login(req: LoginRequest):
    pool = get_pool()

    async with pool.acquire() as conn:
        user = await conn.fetchrow(
            "SELECT id, email, password_hash FROM Users WHERE email = $1", req.email
        )

    if not user:
        raise HTTPException(status_code=401, detail="Invalid email or password")

    if not bcrypt.checkpw(req.password.encode('utf-8'), user['password_hash'].encode('utf-8')):
        raise HTTPException(status_code=401, detail="Invalid email or password")

    # Update last login
    async with pool.acquire() as conn:
        await conn.execute("UPDATE Users SET last_login = NOW() WHERE id = $1", user['id'])

    token = create_token(user['id'], user['email'])
    return {"token": token, "user_id": user['id']}

# ===== Social Login (Google) =====

class ProviderTokenRequest(BaseModel):
    id_token: Optional[str] = None      # native Android/iOS google_sign_in
    access_token: Optional[str] = None  # web google_sign_in (no id_token)

async def _find_or_create_social_user(conn, provider: str, sub: str,
                                      email: str, name: Optional[str],
                                      avatar: Optional[str] = None) -> int:
    """Find a user by (provider, sub); else link by email; else create one."""
    # 1. Already linked to this provider account
    row = await conn.fetchrow(
        "SELECT id FROM Users WHERE auth_provider = $1 AND provider_sub = $2",
        provider, sub,
    )
    if row:
        return row["id"]

    # 2. Existing email/password account with the same email -> link it
    row = await conn.fetchrow("SELECT id FROM Users WHERE email = $1", email)
    if row:
        await conn.execute(
            """UPDATE Users SET auth_provider = $1, provider_sub = $2,
                   email_verified = TRUE, avatar_url = COALESCE(avatar_url, $3)
               WHERE id = $4""",
            provider, sub, avatar, row["id"],
        )
        return row["id"]

    # 3. Brand-new social user (no password; goals default until onboarding)
    return await conn.fetchval(
        """INSERT INTO Users (email, name, auth_provider, provider_sub,
               email_verified, avatar_url,
               daily_calorie_goal, protein_goal_g, carb_goal_g, fat_goal_g)
           VALUES ($1, $2, $3, $4, TRUE, $5, 2000, 50, 250, 70)
           RETURNING id""",
        email, name, provider, sub, avatar,
    )

async def _verify_google_id_token(token: str) -> dict:
    """Offline-verify a Google ID token (native Android/iOS path)."""
    try:
        info = await asyncio.to_thread(
            google_id_token.verify_oauth2_token, token, google_requests.Request(),
        )
    except ValueError:
        raise HTTPException(status_code=401, detail="Invalid Google token")
    # We must check the audience ourselves (multiple accepted client IDs)
    if info.get("aud") not in GOOGLE_OAUTH_CLIENT_IDS:
        raise HTTPException(status_code=401, detail="Google token audience mismatch")
    if info.get("iss") not in ("https://accounts.google.com", "accounts.google.com"):
        raise HTTPException(status_code=401, detail="Invalid token issuer")
    return info

async def _profile_from_google_access_token(access_token: str) -> dict:
    """Resolve the verified profile for a Google access token (web path — the
    google_sign_in web plugin returns an access token, not an ID token)."""
    async with httpx.AsyncClient(timeout=10) as client:
        resp = await client.get(
            "https://www.googleapis.com/oauth2/v3/userinfo",
            headers={"Authorization": f"Bearer {access_token}"},
        )
    if resp.status_code != 200:
        raise HTTPException(status_code=401, detail="Invalid Google access token")
    return resp.json()  # sub, email, email_verified, name, picture

@router.post("/google")
async def google_auth(req: ProviderTokenRequest):
    """Sign in with Google. Accepts an ID token (native) or access token (web),
    verifies it with Google, then issues our own app JWT."""
    if not GOOGLE_OAUTH_CLIENT_IDS:
        raise HTTPException(status_code=503,
                            detail="Google sign-in is not configured on the server")

    if req.id_token:
        info = await _verify_google_id_token(req.id_token)
    elif req.access_token:
        info = await _profile_from_google_access_token(req.access_token)
    else:
        raise HTTPException(status_code=400, detail="Missing Google token")

    email = info.get("email")
    sub = info.get("sub")
    if not email or not sub:
        raise HTTPException(status_code=401, detail="Google token has no email")

    pool = get_pool()
    async with pool.acquire() as conn:
        user_id = await _find_or_create_social_user(
            conn, "google", sub, email,
            info.get("name"), info.get("picture"),
        )
        await conn.execute("UPDATE Users SET last_login = NOW() WHERE id = $1", user_id)

    return {"token": create_token(user_id, email), "user_id": user_id}

@router.get("/me")
async def get_profile(user_id: int = Depends(get_current_user)):
    pool = get_pool()

    async with pool.acquire() as conn:
        user = await conn.fetchrow("""
            SELECT id, email, name, height_cm, weight_kg, age, gender,
                activity_level, goal_type, bmi, bmr, tdee,
                daily_calorie_goal, protein_goal_g, carb_goal_g, fat_goal_g,
                current_streak, longest_streak
            FROM Users WHERE id = $1
        """, user_id)

    if not user:
        raise HTTPException(status_code=404, detail="User not found")

    # BMI classification
    bmi = float(user['bmi']) if user['bmi'] else None
    bmi_class = None
    if bmi:
        if bmi < 18.5:
            bmi_class = "Underweight"
        elif bmi < 25:
            bmi_class = "Normal"
        elif bmi < 30:
            bmi_class = "Overweight"
        else:
            bmi_class = "Obese"

    return {
        **dict(user),
        "height_cm": float(user['height_cm']) if user['height_cm'] else None,
        "weight_kg": float(user['weight_kg']) if user['weight_kg'] else None,
        "bmi": bmi,
        "bmi_classification": bmi_class,
    }

@router.post("/forgot-password")
async def forgot_password(req: ForgotPasswordRequest):
    pool = get_pool()

    # Verify email exists (don't reveal whether it does or not in the response)
    async with pool.acquire() as conn:
        exists = await conn.fetchval("SELECT id FROM Users WHERE email = $1", req.email)

    if not exists:
        # Return success anyway to prevent email enumeration
        return {"message": "If that email is registered, an OTP has been sent."}

    otp = str(random.randint(100000, 999999))

    if _redis_client:
        await _redis_client.setex(f"otp:{req.email}", 600, otp)  # 10 min TTL
    else:
        # Fallback: store in DB temp table not implemented — log for dev
        print(f"[DEV] OTP for {req.email}: {otp}")

    await send_otp_email(req.email, otp)
    return {"message": "If that email is registered, an OTP has been sent."}


@router.post("/verify-otp")
async def verify_otp(req: VerifyOTPRequest):
    if not _redis_client:
        raise HTTPException(status_code=503, detail="Password reset unavailable (Redis not connected)")

    stored_otp = await _redis_client.get(f"otp:{req.email}")
    if not stored_otp or stored_otp != req.otp:
        raise HTTPException(status_code=400, detail="Invalid or expired OTP")

    # OTP is valid — delete it and issue a short-lived reset token
    await _redis_client.delete(f"otp:{req.email}")

    reset_token = jwt.encode(
        {"email": req.email, "purpose": "reset", "exp": datetime.utcnow() + timedelta(minutes=15)},
        SECRET_KEY,
        algorithm=ALGORITHM,
    )
    # Store token in Redis so it can be invalidated after single use
    await _redis_client.setex(f"reset:{reset_token}", 900, req.email)

    return {"reset_token": reset_token}


@router.post("/reset-password")
async def reset_password(req: ResetPasswordRequest):
    if not _redis_client:
        raise HTTPException(status_code=503, detail="Password reset unavailable (Redis not connected)")

    email = await _redis_client.get(f"reset:{req.reset_token}")
    if not email:
        raise HTTPException(status_code=400, detail="Reset link is invalid or has expired")

    if len(req.new_password) < 6:
        raise HTTPException(status_code=400, detail="Password must be at least 6 characters")

    pool = get_pool()
    password_hash = bcrypt.hashpw(req.new_password.encode("utf-8"), bcrypt.gensalt()).decode("utf-8")

    async with pool.acquire() as conn:
        updated = await conn.fetchval(
            "UPDATE Users SET password_hash = $1 WHERE email = $2 RETURNING id",
            password_hash, email,
        )

    if not updated:
        raise HTTPException(status_code=404, detail="User not found")

    # Invalidate the reset token — single use only
    await _redis_client.delete(f"reset:{req.reset_token}")

    return {"message": "Password updated successfully"}


@router.put("/profile")
async def update_profile(req: ProfileUpdate, user_id: int = Depends(get_current_user)):
    pool = get_pool()

    async with pool.acquire() as conn:
        # Get current user data
        user = await conn.fetchrow("SELECT * FROM Users WHERE id = $1", user_id)
        if not user:
            raise HTTPException(status_code=404, detail="User not found")

        # Merge updates
        name = req.name or user['name']
        height = req.height_cm or (float(user['height_cm']) if user['height_cm'] else None)
        weight = req.weight_kg or (float(user['weight_kg']) if user['weight_kg'] else None)
        age = req.age or user['age']
        gender = req.gender or user['gender']
        activity = req.activity_level or user['activity_level']
        goal = req.goal_type or user['goal_type']

        # Recalculate goals if body metrics available
        goals = {}
        if height and weight and age:
            goals = calculate_goals(height, weight, age, gender or "male",
                                    activity or "moderate", goal or "maintenance")

        await conn.execute("""
            UPDATE Users SET
                name = $1, height_cm = $2, weight_kg = $3, age = $4,
                gender = $5, activity_level = $6, goal_type = $7,
                bmi = $8, bmr = $9, tdee = $10,
                daily_calorie_goal = $11, protein_goal_g = $12,
                carb_goal_g = $13, fat_goal_g = $14
            WHERE id = $15
        """, name, height, weight, age, gender, activity, goal,
            goals.get("bmi"), goals.get("bmr"), goals.get("tdee"),
            goals.get("daily_calorie_goal", user['daily_calorie_goal']),
            goals.get("protein_goal_g", user['protein_goal_g']),
            goals.get("carb_goal_g", user['carb_goal_g']),
            goals.get("fat_goal_g", user['fat_goal_g']),
            user_id)

    return {"message": "Profile updated", "goals": goals}
