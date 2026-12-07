from typing import List, Optional, Dict, Any
from pydantic import BaseModel, Field


MAX_TEXT_LENGTH = 20000


class TextRequest(BaseModel):
    text: str = Field(..., min_length=1, max_length=MAX_TEXT_LENGTH, description="Texto para análise")
    remove_stopwords: bool = True


class MultiTextRequest(BaseModel):
    documents: List[str] = Field(..., min_length=2, max_length=50, description="Lista de documentos")
    top_n: int = Field(default=10, ge=1, le=50)


class SimilarityRequest(BaseModel):
    text_a: str = Field(..., min_length=1, max_length=MAX_TEXT_LENGTH)
    text_b: str = Field(..., min_length=1, max_length=MAX_TEXT_LENGTH)


class TopicRequest(BaseModel):
    documents: List[str] = Field(..., min_length=2, max_length=100)
    num_topics: int = Field(default=3, ge=2, le=10)
    top_words: int = Field(default=5, ge=2, le=15)


class ClassificationExample(BaseModel):
    text: str = Field(..., min_length=1, max_length=MAX_TEXT_LENGTH)
    label: str = Field(..., min_length=1, max_length=80)


class ClassificationRequest(BaseModel):
    examples: List[ClassificationExample] = Field(..., min_length=8, max_length=500)


class PreprocessResponse(BaseModel):
    original_text: str
    tokens: List[str]
    tokens_without_stopwords: List[str]
    stems: List[str]
    lemmas: List[str]
    steps_explanation: List[str]


class FrequencyItem(BaseModel):
    term: str
    count: int
    relative_frequency: float


class FrequencyResponse(BaseModel):
    total_tokens: int
    unique_tokens: int
    top_terms: List[FrequencyItem]


class TfidfItem(BaseModel):
    term: str
    score: float


class TfidfResponse(BaseModel):
    documents_count: int
    top_terms_per_doc: List[List[TfidfItem]]


class SimilarityResponse(BaseModel):
    cosine_similarity: float
    explanation: str


class SentimentResponse(BaseModel):
    label: str
    score: float
    positive_matches: List[str]
    negative_matches: List[str]
    method_note: str
    limitations: str


class EntityItem(BaseModel):
    text: str
    label: str
    description: str


class NerResponse(BaseModel):
    entities: List[EntityItem]
    method_note: str


class TopicItem(BaseModel):
    topic_id: int
    top_words: List[str]


class TopicResponse(BaseModel):
    topics: List[TopicItem]
    limitations: str
