from flask import Flask, jsonify, request
from flask_cors import CORS
import os
import uuid
import hashlib

# Import blueprints AFTER app creation
from routes.tokens import tokens_bp
from routes.transactions import transactions_bp
from routes.users import users_bp
# Import DB connection
from utils.db import get_db_connection

app = Flask(__name__)
CORS(app)

# Secret key (optional, for sessions/JWT)
app.config['SECRET_KEY'] = b'\xfd\x03\x01H\x1e\xf0,\xef\xdf&\xe6:\x0f\xf4X\x0c\xda\n\x0c\xb9dB\xf1\x0c'

# Upload folder
UPLOAD_FOLDER = 'uploads'
os.makedirs(UPLOAD_FOLDER, exist_ok=True)
app.config['UPLOAD_FOLDER'] = UPLOAD_FOLDER

# ROOT route
@app.route('/')
def index():
    return "Backend is running!"

# REGISTER without KYC
@app.route('/register', methods=['POST'])
def register():
    data = request.get_json()
    name = data.get('name')
    email = data.get('email')
    password = data.get('password')

    if not name or not email or not password:
        return jsonify({'status': 'error', 'message': 'All fields are required'}), 400

    hashed_password = hashlib.sha256(password.encode()).hexdigest()

    conn = get_db_connection()
    cursor = conn.cursor()
    try:
        cursor.execute(
            "INSERT INTO users (name, email, password) VALUES (%s, %s, %s)",
            (name, email, hashed_password)
        )
        conn.commit()
        return jsonify({'status': 'success', 'message': 'User registered successfully'})
    except Exception as e:
        return jsonify({'status': 'error', 'message': str(e)}), 400
    finally:
        cursor.close()
        conn.close()

# REGISTER with KYC
@app.route('/register_kyc', methods=['POST'])
def register_kyc():
    name = request.form.get('name')
    email = request.form.get('email')
    password = request.form.get('password')
    role = request.form.get('role')  # 'raiser' or 'receiver'
    trade_permit = request.files.get('trade_permit')
    face_image = request.files.get('face_image')

    if not name or not email or not password or not role or not face_image:
        return jsonify({'status': 'error', 'message': 'All required fields and face image must be provided'}), 400

    if role == 'receiver' and not trade_permit:
        return jsonify({'status': 'error', 'message': 'Trade permit required for receivers'}), 400

    hashed_password = hashlib.sha256(password.encode()).hexdigest()

    # Save files
    trade_path = None
    if trade_permit:
        trade_path = os.path.join(app.config['UPLOAD_FOLDER'], f"{uuid.uuid4()}_{trade_permit.filename}")
        trade_permit.save(trade_path)

    face_path = os.path.join(app.config['UPLOAD_FOLDER'], f"{uuid.uuid4()}_{face_image.filename}")
    face_image.save(face_path)

    conn = get_db_connection()
    cursor = conn.cursor()
    try:
        cursor.execute("""
            INSERT INTO users (name, email, password, role, trade_permit, face_image)
            VALUES (%s, %s, %s, %s, %s, %s)
        """, (name, email, hashed_password, role, trade_path, face_path))
        conn.commit()
        return jsonify({'status': 'success', 'message': 'User registered with KYC successfully'})
    except Exception as e:
        return jsonify({'status': 'error', 'message': str(e)}), 400
    finally:
        cursor.close()
        conn.close()

# LOGIN
@app.route('/login', methods=['POST'])
def login():
    data = request.get_json()
    email = data.get('email')
    password = data.get('password')

    hashed_password = hashlib.sha256(password.encode()).hexdigest()

    conn = get_db_connection()
    cursor = conn.cursor()
    cursor.execute(
        "SELECT id, name, email, role FROM users WHERE email=%s AND password=%s",
        (email, hashed_password)
    )
    user = cursor.fetchone()
    cursor.close()
    conn.close()

    if user:
        return jsonify({'status': 'success', 'user': user})
    else:
        return jsonify({'status': 'error', 'message': 'Invalid credentials'}), 401


# Register blueprints
app.register_blueprint(tokens_bp, url_prefix='/tokens')
app.register_blueprint(transactions_bp, url_prefix='/transactions')
app.register_blueprint(users_bp, url_prefix='/users')

if __name__ == '__main__':
    app.run(debug=True)
