"""One-time: replace the plaintext sample passwords in Login with hashes.

Run once after 02_migration.sql, with an account that can UPDATE Login.Password
(the yams_web app account can). Rows that are already hashed are skipped.

    python hash_existing_passwords.py
"""
import os

import pymysql
from werkzeug.security import generate_password_hash

try:
    from dotenv import load_dotenv
    load_dotenv()
except ImportError:
    pass

conn = pymysql.connect(host=os.environ.get("DB_HOST", "127.0.0.1"),
                       port=int(os.environ.get("DB_PORT", "3306")),
                       user=os.environ.get("DB_USER", "yams_web"),
                       password=os.environ.get("DB_PASSWORD", ""),
                       database=os.environ.get("DB_NAME", "yamsmazing_cafes"))
with conn, conn.cursor() as cur:
    cur.execute("SELECT LoginID, Password FROM Login")
    n = 0
    for login_id, pw in cur.fetchall():
        if pw and not pw.startswith(("scrypt:", "pbkdf2:")):
            cur.execute("UPDATE Login SET Password=%s WHERE LoginID=%s",
                        (generate_password_hash(pw), login_id))
            n += 1
    conn.commit()
print(f"Hashed {n} password(s).")
