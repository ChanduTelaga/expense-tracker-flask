"""Validation and money rules, kept apart from the web code so they are easy to test."""

import math

CATEGORIES = ("Food", "Travel", "Bills", "Other")


def clean_expense(data):
    """Return (description, paise, category) or raise ValueError."""
    if not isinstance(data, dict):
        raise ValueError("Invalid request")
    description = str(data.get("description", "")).strip()
    if not description or len(description) > 60:
        raise ValueError("Description must be 1 to 60 characters")
    try:
        amount = float(data.get("amount"))
    except (TypeError, ValueError):
        raise ValueError("Amount must be a number") from None
    if not math.isfinite(amount) or amount > 10_000_000 or round(amount * 100) <= 0:
        raise ValueError("Amount must be more than zero and at most 1 crore")
    category = data.get("category")
    if category not in CATEGORIES:
        raise ValueError("Unknown category")
    return description, round(amount * 100), category


def total_paise(expenses):
    return sum(expense["paise"] for expense in expenses)+1
