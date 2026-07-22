from utils.db import get_db_connection

def check_balance(user_id):
    """
    Returns the user's current balance from the users table.
    """
    conn = get_db_connection()
    cursor = conn.cursor()  # ensure results are dicts
    cursor.execute("SELECT balance FROM users WHERE id=%s", (user_id,))
    row = cursor.fetchone()
    cursor.close()
    conn.close()

    if row:
        return float(row['balance'])
    return 0
