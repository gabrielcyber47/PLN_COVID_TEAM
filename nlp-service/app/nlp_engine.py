import re
from collections import Counter
from typing import List, Dict, Any

from sklearn.feature_extraction.text import TfidfVectorizer, CountVectorizer
from sklearn.metrics.pairwise import cosine_similarity
from sklearn.decomposition import LatentDirichletAllocation
from sklearn.linear_model import LogisticRegression
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.metrics import accuracy_score, classification_report, confusion_matrix, f1_score

# Stopwords básicas em português para fallback imediato sem depender de download externo
PT_STOPWORDS = {
    "a", "o", "as", "os", "um", "uma", "uns", "umas", "de", "do", "da", "dos", "das",
    "em", "no", "na", "nos", "nas", "por", "para", "com", "sem", "sob", "sobre",
    "e", "ou", "mas", "porém", "contudo", "todavia", "que", "se", "como", "quando",
    "onde", "quem", "qual", "quais", "cujo", "cuja", "ao", "aos", "à", "às", "pelo",
    "pela", "pelos", "pelas", "num", "numa", "nuns", "numas", "dum", "duma", "este",
    "esta", "estes", "estas", "esse", "essa", "esses", "essas", "aquele", "aquela",
    "isso", "isto", "aquilo", "eu", "tu", "ele", "ela", "nós", "vós", "eles", "elas",
    "me", "te", "se", "nos", "vos", "lhe", "lhes", "meu", "minha", "seu", "sua",
    "foi", "é", "são", "era", "eram", "ser", "estar", "está", "estão", "ter", "tem",
    "têm", "há", "não", "sim", "mais", "menos", "muito", "muita", "muitos", "muitas",
    "já", "ainda", "também", "só", "apenas", "entre", "até", "após", "desde"
}

POSITIVE_LEXICON = {
    "eficaz", "eficácia", "segura", "seguro", "proteção", "protege", "aprovação",
    "aprovada", "avanço", "recuperação", "redução", "queda", "melhora", "imunização",
    "vacinação", "sucesso", "esperança", "salva", "positivo", "positiva", "benefício"
}

NEGATIVE_LEXICON = {
    "grave", "óbito", "óbitos", "morte", "mortes", "colapso", "risco", "crise",
    "infecção", "contágio", "internação", "uti", "pandemia", "negacionismo",
    "falso", "falsa", "efeito", "adverso", "preocupação", "alerta", "aumento"
}


def _load_spacy_model():
    try:
        import spacy
        return spacy.load("pt_core_news_sm")
    except Exception:
        return None


_NLP_SPACY = _load_spacy_model()


def _get_stemmer():
    try:
        from nltk.stem import RSLPStemmer
        return RSLPStemmer()
    except Exception:
        return None


_STEMMER = _get_stemmer()


def tokenize_simple(text: str) -> List[str]:
    return re.findall(r"[a-zA-ZÀ-ÿ0-9]+", text.lower())


def preprocess_text(text: str) -> Dict[str, Any]:
    tokens = tokenize_simple(text)
    tokens_no_stop = [t for t in tokens if t not in PT_STOPWORDS and len(t) > 1]

    if _STEMMER is not None:
        try:
            stems = [_STEMMER.stem(t) for t in tokens_no_stop]
        except LookupError:
            stems = [t[:5] if len(t) > 5 else t for t in tokens_no_stop]
    else:
        stems = [t[:5] if len(t) > 5 else t for t in tokens_no_stop]

    if _NLP_SPACY is not None:
        doc = _NLP_SPACY(" ".join(tokens_no_stop))
        lemmas = [token.lemma_ for token in doc if not token.is_space]
    else:
        lemmas = tokens_no_stop

    steps = [
        f"1. Tokenização: {len(tokens)} unidades extraídas em minúsculas.",
        f"2. Remoção de stopwords: {len(tokens_no_stop)} termos mantidos.",
        "3. Stemming: redução morfológica por radical (RSLP / heurística).",
        "4. Lematização: normalização lexical (spaCy pt_core_news_sm ou fallback)."
    ]

    return {
        "original_text": text,
        "tokens": tokens,
        "tokens_without_stopwords": tokens_no_stop,
        "stems": stems,
        "lemmas": lemmas,
        "steps_explanation": steps,
    }


def analyze_frequency(text: str, remove_stopwords: bool = True, top_n: int = 15) -> Dict[str, Any]:
    tokens = tokenize_simple(text)
    if remove_stopwords:
        tokens = [t for t in tokens if t not in PT_STOPWORDS and len(t) > 1]

    total = len(tokens)
    counts = Counter(tokens)
    top_terms = [
        {
            "term": term,
            "count": count,
            "relative_frequency": round(count / total, 4) if total > 0 else 0.0,
        }
        for term, count in counts.most_common(top_n)
    ]
    return {
        "total_tokens": total,
        "unique_tokens": len(counts),
        "top_terms": top_terms,
    }


def analyze_tfidf(documents: List[str], top_n: int = 10) -> Dict[str, Any]:
    vectorizer = TfidfVectorizer(
        stop_words=list(PT_STOPWORDS),
        token_pattern=r"(?u)\b[a-zA-ZÀ-ÿ0-9]{2,}\b",
    )
    matrix = vectorizer.fit_transform(documents)
    feature_names = vectorizer.get_feature_names_out()

    top_terms_per_doc = []
    for row_idx in range(matrix.shape[0]):
        row = matrix[row_idx].toarray().flatten()
        top_indices = row.argsort()[::-1][:top_n]
        doc_terms = [
            {"term": str(feature_names[i]), "score": round(float(row[i]), 4)}
            for i in top_indices
            if row[i] > 0
        ]
        top_terms_per_doc.append(doc_terms)

    return {
        "documents_count": len(documents),
        "top_terms_per_doc": top_terms_per_doc,
    }


def analyze_similarity(text_a: str, text_b: str) -> Dict[str, Any]:
    vectorizer = TfidfVectorizer(
        stop_words=list(PT_STOPWORDS),
        token_pattern=r"(?u)\b[a-zA-ZÀ-ÿ0-9]{2,}\b",
    )
    matrix = vectorizer.fit_transform([text_a, text_b])
    sim = float(cosine_similarity(matrix[0:1], matrix[1:2])[0][0])
    return {
        "cosine_similarity": round(sim, 4),
        "explanation": (
            "Calculada via vetorização TF-IDF dos dois textos e produto escalar "
            "normalizado (cosseno do ângulo entre os vetores, variando de 0 a 1)."
        ),
    }


def analyze_sentiment(text: str) -> Dict[str, Any]:
    tokens = tokenize_simple(text)
    pos_matches = [t for t in tokens if t in POSITIVE_LEXICON]
    neg_matches = [t for t in tokens if t in NEGATIVE_LEXICON]

    raw_score = len(pos_matches) - len(neg_matches)
    if raw_score > 0:
        label = "positivo"
    elif raw_score < 0:
        label = "negativo"
    else:
        label = "neutro"

    norm_score = round(raw_score / max(len(tokens), 1), 4)
    return {
        "label": label,
        "score": norm_score,
        "positive_matches": pos_matches,
        "negative_matches": neg_matches,
        "method_note": "Classificação baseada em léxico de domínio (contagem de termos positivos vs. negativos).",
        "limitations": (
            "Abordagens lexicais não capturam ironia, negações complexas ('não é eficaz') "
            "ou contexto pragmático. O resultado não representa a opinião real da população."
        ),
    }


def analyze_ner(text: str) -> Dict[str, Any]:
    if _NLP_SPACY is not None:
        doc = _NLP_SPACY(text)
        entities = [
            {
                "text": ent.text,
                "label": ent.label_,
                "description": f"Entidade reconhecida pelo modelo spaCy ({ent.label_})",
            }
            for ent in doc.ents
        ]
        note = "Extração realizada com modelo spaCy (pt_core_news_sm)."
    else:
        # Fallback heurístico simples para ambiente sem modelo spaCy instalado
        matches = re.findall(r"\b[A-ZÁÉÍÓÚÂÊÔÃÕÇ][a-záéíóúâêôãõç]+(?:\s+[A-ZÁÉÍÓÚÂÊÔÃÕÇ][a-záéíóúâêôãõç]+)*", text)
        entities = [
            {
                "text": m,
                "label": "ENT_CANDIDATE",
                "description": "Candidato a entidade nomeada (capitalização)",
            }
            for m in dict.fromkeys(matches)
        ]
        note = "Fallback heurístico por capitalização (modelo spaCy pt_core_news_sm não carregado)."

    return {
        "entities": entities,
        "method_note": note,
    }


def analyze_topics(documents: List[str], num_topics: int = 3, top_words: int = 5) -> Dict[str, Any]:
    vectorizer = CountVectorizer(
        stop_words=list(PT_STOPWORDS),
        token_pattern=r"(?u)\b[a-zA-ZÀ-ÿ0-9]{2,}\b",
    )
    dtm = vectorizer.fit_transform(documents)
    feature_names = vectorizer.get_feature_names_out()

    lda = LatentDirichletAllocation(
        n_components=min(num_topics, len(documents)),
        random_state=42,
    )
    lda.fit(dtm)

    topics = []
    for idx, topic_weights in enumerate(lda.components_):
        top_indices = topic_weights.argsort()[::-1][:top_words]
        words = [str(feature_names[i]) for i in top_indices]
        topics.append({"topic_id": idx + 1, "top_words": words})

    return {
        "topics": topics,
        "limitations": (
            "A modelagem de tópicos (LDA) depende do tamanho do corpus e da escolha do número "
            "de tópicos. Em conjuntos muito pequenos, os agrupamentos são apenas ilustrativos."
        ),
    }


def analyze_classification(examples: List[Dict[str, str]]) -> Dict[str, Any]:
    """Train and evaluate an educational text classifier without leaking test data."""
    texts = [str(example.get("text", "")).strip() for example in examples]
    labels = [str(example.get("label", "")).strip() for example in examples]
    if any(not text or not label for text, label in zip(texts, labels)):
        raise ValueError("Cada exemplo precisa conter texto e categoria.")

    label_counts = Counter(labels)
    if len(label_counts) < 2:
        raise ValueError("Informe pelo menos duas categorias diferentes.")
    if any(count < 4 for count in label_counts.values()):
        raise ValueError("Use pelo menos quatro exemplos para cada categoria para separar treino e teste.")

    x_train, x_test, y_train, y_test = train_test_split(
        texts,
        labels,
        test_size=0.25,
        random_state=42,
        stratify=labels,
    )
    model = Pipeline([
        ("tfidf", TfidfVectorizer(
            stop_words=list(PT_STOPWORDS),
            token_pattern=r"(?u)\b[a-zA-ZÀ-ÿ0-9]{2,}\b",
        )),
        ("classifier", LogisticRegression(max_iter=1000, class_weight="balanced", random_state=42)),
    ])
    model.fit(x_train, y_train)
    predictions = model.predict(x_test)
    classes = sorted(set(labels))
    matrix = confusion_matrix(y_test, predictions, labels=classes)
    report = classification_report(y_test, predictions, labels=classes, output_dict=True, zero_division=0)

    return {
        "examples_count": len(texts),
        "train_count": len(x_train),
        "test_count": len(x_test),
        "classes": classes,
        "accuracy": round(float(accuracy_score(y_test, predictions)), 4),
        "macro_f1": round(float(f1_score(y_test, predictions, average="macro", zero_division=0)), 4),
        "confusion_matrix": matrix.tolist(),
        "classification_report": {
            label: {
                "precision": round(float(report[label]["precision"]), 4),
                "recall": round(float(report[label]["recall"]), 4),
                "f1_score": round(float(report[label]["f1-score"]), 4),
                "support": int(report[label]["support"]),
            }
            for label in classes
        },
        "test_examples": [
            {"text": text, "expected": expected, "predicted": predicted, "correct": expected == predicted}
            for text, expected, predicted in zip(x_test, y_test, predictions)
        ],
        "method_note": "Pipeline TF-IDF + Regressão Logística; divisão estratificada de 75% treino e 25% teste. O vetorizador é ajustado apenas nos dados de treino.",
        "limitations": "O resultado depende do tamanho, equilíbrio e qualidade dos exemplos rotulados. Com poucos exemplos, as métricas são apenas didáticas e não estimam o desempenho em dados reais.",
    }
