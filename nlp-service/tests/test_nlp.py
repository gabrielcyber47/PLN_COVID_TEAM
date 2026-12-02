from fastapi.testclient import TestClient
from app.main import app

client = TestClient(app)


def test_health():
    res = client.get("/health")
    assert res.status_code == 200
    assert res.json() == {"status": "ok"}


def test_preprocess():
    res = client.post("/analyze/preprocess", json={"text": "A vacinação contra a COVID-19 avançou no Brasil."})
    assert res.status_code == 200
    data = res.json()
    assert "vacinação" in data["tokens"]
    assert "a" not in data["tokens_without_stopwords"]


def test_frequency():
    res = client.post("/analyze/frequency", json={"text": "vacina vacina saúde saúde saúde pandemia"})
    assert res.status_code == 200
    data = res.json()
    assert data["top_terms"][0]["term"] == "saúde"
    assert data["top_terms"][0]["count"] == 3


def test_similarity():
    res = client.post(
        "/analyze/similarity",
        json={
            "text_a": "Campanha de vacinação contra COVID-19 no Brasil",
            "text_b": "Vacinação contra COVID-19 avança nos estados",
        },
    )
    assert res.status_code == 200
    assert 0.0 <= res.json()["cosine_similarity"] <= 1.0


def test_sentiment():
    res = client.post("/analyze/sentiment", json={"text": "A vacina é segura e eficaz na proteção."})
    assert res.status_code == 200
    assert res.json()["label"] == "positivo"


def test_tfidf_and_topics():
    docs = [
        "Vacinação contra COVID-19 reduz internações em hospitais.",
        "Uso de máscaras e prevenção em escolas públicas.",
        "Boletim epidemiológico aponta queda de casos graves.",
    ]
    res_tfidf = client.post("/analyze/tfidf", json={"documents": docs, "top_n": 3})
    assert res_tfidf.status_code == 200
    assert res_tfidf.json()["documents_count"] == 3

    res_topics = client.post("/analyze/topics", json={"documents": docs, "num_topics": 2, "top_words": 3})
    assert res_topics.status_code == 200
    assert len(res_topics.json()["topics"]) == 2
