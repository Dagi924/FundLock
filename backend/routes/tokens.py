from flask import Blueprint, request, jsonify
from utils.db import get_db_connection
import uuid
import traceback

tokens_bp = Blueprint('tokens', __name__)

# ---------------------------
# Generate a token
# ---------------------------
@tokens_bp.route('/generate_token', methods=['POST'])
def generate_token():
    data = request.get_json()
    user_id = data.get('user_id')
    amount = data.get('amount')

    if not user_id or not amount:
        return jsonify({'status': 'error', 'message': 'User ID and amount are required'}), 400

    try:
        amount = float(amount)
    except ValueError:
        return jsonify({'status': 'error', 'message': 'Amount must be a number'}), 400

    token = str(uuid.uuid4())[:8]

    conn = get_db_connection()
    cursor = conn.cursor()
    try:
        # Insert token
        cursor.execute("""
            INSERT INTO tokens (user_id, token, amount, status)
            VALUES (%s, %s, %s, %s)
        """, (user_id, token, amount, 'pending'))

        # Update user balance
        cursor.execute("""
            UPDATE users
            SET balance = balance + %s
            WHERE id = %s
        """, (amount, user_id))

        conn.commit()
        print(f"DEBUG: Token {token} inserted for user {user_id} with amount {amount}")
    except Exception as e:
        conn.rollback()
        print("ERROR inserting token:", traceback.format_exc())
        return jsonify({'status': 'error', 'message': str(e)}), 500
    finally:
        cursor.close()
        conn.close()

    return jsonify({'status': 'success', 'token': token, 'token_status': 'pending'})

# ---------------------------
# Use a token
# ---------------------------
@tokens_bp.route('/use_token', methods=['POST'])
def use_token():
    data = request.get_json()
    user_id = data.get('user_id')
    token = data.get('token')
    amount = data.get('amount')

    if not user_id or not token or not amount:
        return jsonify({'status': 'error', 'message': 'User ID, token, and amount are required'}), 400

    try:
        user_id = int(user_id)
        amount = float(amount)
    except ValueError:
        return jsonify({'status': 'error', 'message': 'User ID must be an integer and amount must be a number'}), 400

    conn = get_db_connection()
    cursor = conn.cursor()
    try:
        # Fetch the token row
        cursor.execute("SELECT * FROM tokens WHERE token=%s", (token,))
        token_row = cursor.fetchone()
        if not token_row:
            return jsonify({'status': 'error', 'message': 'Token not found'}), 404

        # Check if token already used
        if token_row['status'] == 'used':
            cursor.execute("SELECT balance FROM users WHERE id=%s", (user_id,))
            user_balance = cursor.fetchone()['balance']
            return jsonify({
                'status': 'used',
                'token': token,
                'balance': user_balance,
                'message': 'This token has already been used'
            }), 200

        # Verify token belongs to the user
        if int(token_row['user_id']) != user_id:
            return jsonify({'status': 'error', 'message': 'This token does not belong to the user'}), 403

        # Check user balance
        cursor.execute("SELECT balance FROM users WHERE id=%s", (user_id,))
        balance = cursor.fetchone()['balance']
        if balance < amount:
            return jsonify({'status': 'error', 'message': 'Insufficient balance', 'balance': balance}), 400

        # Deduct amount from user balance
        cursor.execute("UPDATE users SET balance = balance - %s WHERE id=%s", (amount, user_id))

        # Mark token as used
        cursor.execute("UPDATE tokens SET status='used' WHERE token=%s", (token,))

        # Record transaction with token
        cursor.execute("""
            INSERT INTO transactions (sender_id, receiver_id, amount, status, token)
            VALUES (%s, %s, %s, %s, %s)
        """, (user_id, None, amount, 'completed', token))

        # Fetch updated balance
        cursor.execute("SELECT balance FROM users WHERE id=%s", (user_id,))
        updated_balance = cursor.fetchone()['balance']

        conn.commit()

    except Exception as e:
        conn.rollback()
        return jsonify({'status': 'error', 'message': str(e)}), 500
    finally:
        cursor.close()
        conn.close()

    return jsonify({
        'status': 'success',  # now truly successful
        'token': token,
        'balance': updated_balance,
        'message': 'Token used successfully'
    })
