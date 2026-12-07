from fastapi import FastAPI, HTTPException
from app.schemas import (
    TextRequest,
    MultiTextRequest,
    SimilarityRequest,
    TopicRequest,
    ClassificationRequest,
    PreprocessResponse,
    FrequencyResponse,
    TfidfResponse,
    SimilarityResponse,
    SentimentResponse,
    NerResponse,
    TopicResponse,
)
from app import nlp_engine

app = FastAPI(
    title="PLN_COVID — Serviço de Processamento de Linguagem Natural",
    description="Microsserviço de PLN para a plataforma educacional de Mineração de Texto.",
    version="1.0.0",
)


@app.get("/health")
def health():
    return {"status": "ok"}


@app.post("/analyze/preprocess", response_model=PreprocessResponse)
def preprocess(req: TextRequest):
    return nlp_engine.preprocess_text(req.text)


@app.post("/analyze/frequency", response_model=FrequencyResponse)
def frequency(req: TextRequest):
    return nlp_engine.analyze_frequency(req.text, remove_stopwords=req.remove_stopwords)


@app.post("/analyze/tfidf", response_model=TfidfResponse)
def tfidf(req: MultiTextRequest):
    return nlp_engine.analyze_tfidf(req.documents, top_n=req.top_n)


@app.post("/analyze/similarity", response_model=SimilarityResponse)
def similarity(req: SimilarityRequest):
    return nlp_engine.analyze_similarity(req.text_a, req.text_b)


@app.post("/analyze/sentiment", response_model=SentimentResponse)
def sentiment(req: TextRequest):
    return nlp_engine.analyze_sentiment(req.text)


@app.post("/analyze/ner", response_model=NerResponse)
def ner(req: TextRequest):
    return nlp_engine.analyze_ner(req.text)


@app.post("/analyze/topics", response_model=TopicResponse)
def topics(req: TopicRequest):
    return nlp_engine.analyze_topics(req.documents, num_topics=req.num_topics, top_words=req.top_words)


@app.post("/analyze/classification")
def classification(req: ClassificationRequest):
    examples = [example.model_dump() for example in req.examples]
    try:
        return nlp_engine.analyze_classification(examples)
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc
