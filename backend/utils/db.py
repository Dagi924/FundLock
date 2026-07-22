import pymysql

def get_db_connection():
    return pymysql.connect(
        host="localhost",
        user="root",
        password="",
        database="fraud_app_db",
        cursorclass=pymysql.cursors.DictCursor
    )
