"""
Simple script to check what GOOGLE_API_KEY is loaded from .env
"""
import os
from dotenv import load_dotenv

# Force reload
load_dotenv(override=True)

key = os.getenv("GOOGLE_API_KEY")

print(f"Loaded API key: ...{key[-15:] if key else 'NOT FOUND'}")
print(f"Full key starts with: {key[:20] if key else 'NOT FOUND'}...")
