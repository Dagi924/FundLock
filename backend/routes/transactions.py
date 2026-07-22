from flask import Blueprint, request, jsonify
from utils.db import get_db_connection
from utils.check_balance import check_balance

transactions_bp = Blueprint('transactions', __name__)

# Create transaction
@transactions_bp.route('/transaction', methods=['POST'])
def create_transaction():
    data = request.get_json()
    sender_id = data.get('sender_id')
    receiver_id = data.get('receiver_id')
    amount = data.get('amount')

    if not amount:
        return jsonify({'status': 'error', 'message': 'Amount is required'}), 400

    try:
        amount = float(amount)
        if sender_id:
            sender_id = int(sender_id)
        if receiver_id:
            receiver_id = int(receiver_id)
    except ValueError:
        return jsonify({'status': 'error', 'message': 'IDs must be integers and amount must be a number'}), 400

    # Check sender balance
    if sender_id:
        balance = check_balance(sender_id)
        if balance < amount:
            return jsonify({'status': 'error', 'message': 'Insufficient balance'}), 400

    conn = get_db_connection()
    cursor = conn.cursor()
    try:
        # Insert transaction
        cursor.execute("""
            INSERT INTO transactions (sender_id, receiver_id, amount, status)
            VALUES (%s, %s, %s, %s)
        """, (sender_id, receiver_id, amount, 'completed' if sender_id else 'pending'))

        # If sender exists, deduct balance
        if sender_id:
            cursor.execute("UPDATE users SET balance = balance - %s WHERE id = %s", (amount, sender_id))

        # If receiver exists, add balance
        if receiver_id:
            cursor.execute("UPDATE users SET balance = balance + %s WHERE id = %s", (amount, receiver_id))

        conn.commit()

    except Exception as e:
        conn.rollback()
        return jsonify({'status': 'error', 'message': str(e)}), 500
    finally:
        cursor.close()
        conn.close()

    return jsonify({'status': 'success', 'message': 'Transaction created successfully'})


# ✅ Get all transactions of a user
@transactions_bp.route('/<int:user_id>', methods=['GET'])
def get_transactions(user_id):
    conn = get_db_connection()
    cursor = conn.cursor()
    try:
        cursor.execute("""
            SELECT id, sender_id, receiver_id, amount, status, created_at
            FROM transactions
            WHERE sender_id = %s OR receiver_id = %s
            ORDER BY created_at DESC
        """, (user_id, user_id))

        transactions = cursor.fetchall()
        return jsonify({'status': 'success', 'transactions': transactions})
    except Exception as e:
        return jsonify({'status': 'error', 'message': str(e)}), 500
    finally:
        cursor.close()
        conn.close()
