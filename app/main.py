import os
import sqlite3
from contextlib import closing

from flask import Flask, jsonify, request

from app.expenses import clean_expense, total_paise


def create_app(db_path=None):
    app = Flask(__name__)
    app.config["MAX_CONTENT_LENGTH"] = 4096
    path = db_path or os.environ.get("DB_PATH", "expenses.db")
    version = os.environ.get("APP_VERSION", "dev")

    def query(sql, params=()):
        with closing(sqlite3.connect(path)) as db:
            db.row_factory = sqlite3.Row
            with db:
                cursor = db.execute(sql, params)
                return [dict(row) for row in cursor.fetchall()], cursor.rowcount

    query(
        "CREATE TABLE IF NOT EXISTS expenses ("
        "id INTEGER PRIMARY KEY, description TEXT NOT NULL, "
        "paise INTEGER NOT NULL, category TEXT NOT NULL)"
    )

    @app.get("/")
    def home():
        return app.send_static_file("index.html")

    @app.get("/health")
    def health():
        query("SELECT COUNT(*) FROM expenses")
        return jsonify(status="ok", version=version)

    @app.get("/api/expenses")
    def list_expenses():
        rows, _ = query("SELECT * FROM expenses ORDER BY id")
        return jsonify(expenses=rows, total_paise=total_paise(rows))

    @app.post("/api/expenses")
    def add_expense():
        try:
            values = clean_expense(request.get_json(silent=True))
        except ValueError as error:
            return jsonify(error=str(error)), 400
        query("INSERT INTO expenses (description, paise, category) VALUES (?, ?, ?)", values)
        return jsonify(status="created"), 201

    @app.delete("/api/expenses/<int:expense_id>")
    def delete_expense(expense_id):
        _, deleted = query("DELETE FROM expenses WHERE id = ?", (expense_id,))
        return ("", 204) if deleted else (jsonify(error="Not found"), 404)

    return app
