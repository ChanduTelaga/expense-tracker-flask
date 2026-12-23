import pytest

from app.expenses import clean_expense, total_paise
from app.main import create_app


@pytest.fixture
def client(tmp_path):
    return create_app(str(tmp_path / "test.db")).test_client()


def good(**changes):
    return {"description": "Tea", "amount": "12.50", "category": "Food", **changes}


def test_total_adds_without_rounding_errors():
    assert total_paise([{"paise": 10}, {"paise": 20}]) == 30


@pytest.mark.parametrize(
    "changes",
    [{"description": "  "}, {"amount": 0}, {"amount": "abc"}, {"amount": "nan"}, {"category": "X"}],
)
def test_bad_input_is_rejected(changes):
    with pytest.raises(ValueError):
        clean_expense(good(**changes))


def test_add_list_and_delete(client):
    assert client.post("/api/expenses", json=good()).status_code == 201
    data = client.get("/api/expenses").get_json()
    assert data["total_paise"] == 1250
    assert client.delete(f"/api/expenses/{data['expenses'][0]['id']}").status_code == 204
    assert client.get("/api/expenses").get_json()["expenses"] == []


def test_invalid_post_returns_400(client):
    assert client.post("/api/expenses", data="junk").status_code == 400


def test_page_and_health(client):
    assert client.get("/").status_code == 200
    assert client.get("/static/app.js").status_code == 200
    assert client.get("/health").get_json()["status"] == "ok"
