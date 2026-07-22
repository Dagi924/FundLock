import hashlib
import secrets

def hash_password(password):
    return hashlib.sha256(password.encode()).hexdigest()

def verify_password(password, hashed):
    return hash_password(password) == hashed

def generate_token(length=6):
    return secrets.token_hex(length)# utils.py
from app import get_db_connection

def check_balance(user_id: int) -> float:
    """
    Calculates the current balance of a user based on transactions.
    Returns the numeric balance.
    """
    conn = get_db_connection()
    cursor = conn.cursor()
    cursor.execute("""
        SELECT 
            COALESCE(SUM(CASE WHEN receiver_id IS NULL THEN amount ELSE 0 END), 0) -
            COALESCE(SUM(CASE WHEN receiver_id IS NOT NULL THEN amount ELSE 0 END), 0) AS balance
        FROM transactions
        WHERE sender_id=%s
    """, (user_id,))
    result = cursor.fetchone()
    cursor.close()
    conn.close()
    return result['balance'] if result else 0.0

