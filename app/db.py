"""Database access with plain T-SQL over pymssql (no ORM).

query() runs a read and rolls back; execute() commits a write and rolls back on error.
Values are always passed as %s parameters, never formatted into the SQL text.
"""
import os
import time
from pathlib import Path

import pymssql
from dotenv import load_dotenv
from flask import g, has_request_context

load_dotenv(Path(__file__).with_name(".env"), interpolate=False)


def connect():
    # Azure SQL serverless pauses when idle; the first login after a pause fails
    # while the database resumes, so retry a few times before giving up.
    attempts = int(os.getenv("DB_CONNECT_ATTEMPTS", "4"))
    for attempt in range(1, attempts + 1):
        try:
            return pymssql.connect(
                server=os.environ["DB_SERVER"],
                port=os.getenv("DB_PORT", "1433"),
                user=os.environ["DB_USER"],
                password=os.environ["DB_PASSWORD"],
                database=os.environ["DB_NAME"],
                charset="UTF-8",
                tds_version="7.4",
                encryption="require" if os.getenv("DB_ENCRYPT", "false").lower() == "true" else "off",
                as_dict=True,
                autocommit=False,
                login_timeout=15,
            )
        except pymssql.OperationalError:
            if attempt == attempts:
                raise
            time.sleep(min(2 * attempt, 6))


def _run(sql, params, write):
    if has_request_context():
        g.setdefault("statements", []).append(sql.strip())
    conn = connect()
    try:
        cur = conn.cursor()
        cur.execute(sql, params)
        rows = cur.fetchall() if cur.description else []
        if write:
            conn.commit()
        else:
            conn.rollback()
        return rows
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def query(sql, params=None):
    return _run(sql, params, write=False)


def execute(sql, params=None):
    return _run(sql, params, write=True)
