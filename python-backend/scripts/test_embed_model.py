"""Test gemini-embedding-001 model dimensions"""
import os
from dotenv import load_dotenv
from google import genai

load_dotenv()
client = genai.Client(api_key=os.getenv("GOOGLE_API_KEY"))

result = client.models.embed_content(
    model='gemini-embedding-001',
    contents="chicken breast grilled",
)
vals = result.embeddings[0].values
print(f"Model: gemini-embedding-001")
print(f"Dimensions: {len(vals)}")
print(f"First 5: {vals[:5]}")
