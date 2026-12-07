-- Módulo 6: Classificação Automática de Textos
-- Migração aditiva: cria a aula, as etapas, a avaliação final (sorteio de 20 questões por tentativa)
-- e o banco de 40 questões randômicas do módulo.
-- Usa ON CONFLICT para poder ser reaplicada sem duplicar registros.

INSERT INTO lessons (module_id, order_index, slug, title, objectives, concept_md, algorithm_md, covid_example_md, interpretation_md, references_md, published)
SELECT m.id, 1, $t$classificacao-automatica-textos-covid$t$, $t$Classificação automática de textos sobre COVID-19$t$,
       $t$Preparar dados textuais rotulados com guia de classes e deduplicação; separar corretamente conjuntos de treino e teste com estratificação e sem vazamento de dados; treinar e comparar Naive Bayes Multinomial e Regressão Logística no scikit-learn; interpretar matriz de confusão, precisão, recall, F1 e macro-F1 sem depender de acurácia isolada; e aplicar validação cruzada e análise qualitativa de erros em textos sobre COVID-19.$t$,
       $t$A classificação automática de textos é uma tarefa de aprendizado supervisionado em que o modelo aprende a atribuir um ou mais rótulos predefinidos a cada documento com base em exemplos previamente anotados. Em um corpus sobre COVID-19, isso permite triar comunicados, notícias ou relatos em categorias como “vacinação”, “capacidade hospitalar” e “medidas sanitárias”, ou distinguir alertas prioritários de comunicados rotineiros. A qualidade do classificador depende tanto da consistência dos rótulos quanto da separação rigorosa entre treino e teste.$t$,
       $t$O fluxo padrão combina representação vetorial e um algoritmo supervisionado dentro de um Pipeline do scikit-learn: (1) preparar e deduplicar os textos rotulados; (2) dividir em treino e teste com estratificação (stratify); (3) ajustar o vetorizador (CountVectorizer ou TfidfVectorizer) somente nos dados de treino; (4) treinar modelos de referência — Naive Bayes Multinomial (modelo probabilístico generativo baseado no teorema de Bayes com suposição de independência condicional entre termos e suavização de Laplace alpha) e Regressão Logística (modelo discriminativo linear que estima pesos por termo com regularização C e probabilidades calibradas); (5) avaliar no teste reservado com matriz de confusão, precisão, recall, F1 por classe e macro-F1; (6) usar validação cruzada estratificada (StratifiedKFold) para comparar configurações e auditar os erros.$t$,
       $t$Suponha que uma secretaria municipal receba centenas de notas técnicas e manchetes sobre a pandemia e precise organizá-las automaticamente em três filas: vacinação (doses, calendário, reforço), capacidade hospitalar (leitos de UTI, internações, oxigênio) e medidas sanitárias (máscaras, protocolos escolares, testagem). Com um Pipeline de TF-IDF + MultinomialNB ou LogisticRegression, é possível classificar novos textos, inspecionar os termos mais associados a cada categoria e medir com precisão, recall e F1 em quais fronteiras o modelo ainda confunde assuntos — por exemplo, um boletim que menciona vacinação e queda de internações na mesma frase.$t$,
       $t$Nunca apresente acurácia como única métrica de classificação: em problemas desbalanceados (como 90% comunicados comuns e 10% alertas críticos de falta de insumos), um modelo trivial que prevê sempre a classe majoritária alcança 90% de acurácia com recall e F1 iguais a 0 na classe que mais importa. Relate sempre a matriz de confusão, precisão, recall e F1 por classe (além do macro-F1), documente como o vazamento de dados foi evitado e reconheça que modelos treinados em um período ou fonte podem perder desempenho ao enfrentar vocabulário novo. Arquiteturas neurais pré-treinadas (como Transformers) podem superar baselines lineares quando há bases maiores e capacidade computacional, mas exigem o mesmo rigor de divisão e avaliação.$t$,
       $t$Manning, C. D.; Raghavan, P.; Schütze, H. (2008). Introduction to Information Retrieval, capítulos 13–15 (Text Classification and Naive Bayes).
Jurafsky, D.; Martin, J. H. Speech and Language Processing, 3ª ed. (rascunho), capítulos sobre Naive Bayes, Regressão Logística e avaliação.
Powers, D. M. W. (2011). Evaluation: from precision, recall and F-measure to ROC, informedness, markedness and correlation.
Documentação do scikit-learn: Pipeline, train_test_split, StratifiedKFold, MultinomialNB, LogisticRegression, confusion_matrix e classification_report.$t$, TRUE
FROM modules m WHERE m.slug = $t$classificacao-automatica-textos$t$
ON CONFLICT (module_id, slug) DO UPDATE SET
    title = EXCLUDED.title,
    objectives = EXCLUDED.objectives,
    concept_md = EXCLUDED.concept_md,
    algorithm_md = EXCLUDED.algorithm_md,
    covid_example_md = EXCLUDED.covid_example_md,
    interpretation_md = EXCLUDED.interpretation_md,
    references_md = EXCLUDED.references_md,
    published = EXCLUDED.published;

WITH section_seed(order_index, title, content_md, python_code, exercise_md) AS (
    VALUES
    (1, $t$Etapa 1 — Preparação de dados rotulados e formulação da tarefa$t$,
     $t$Na classificação supervisionada, cada documento do conjunto de treino possui um rótulo conhecido (y). Antes de escolher um algoritmo, quatro decisões determinam se o experimento será confiável:

1. Definição clara das classes: redija um guia curto explicando o que pertence a cada categoria e como resolver casos de fronteira (por exemplo, uma notícia que cita vacinação e internações ao mesmo tempo).
2. Deduplicação antes da divisão: se notícias republicadas idênticas existirem no corpus, remova duplicatas ANTES de separar treino e teste; caso contrário, o mesmo texto aparecerá nos dois lados e inflará artificialmente as métricas.
3. Diagnóstico de desbalanceamento: conte quantos documentos existem em cada classe. Em saúde pública, classes críticas (como alertas de falta de leitos ou eventos adversos) costumam ser minoritárias.
4. Limpeza proporcional à tarefa: preserve pistas relevantes do domínio (como siglas “UTI”, “RT-PCR” e termos de negação).$t$,
     $py$$py$,
     $t$Atividade 1 (esquema de rotulagem). Considere três classes para comunicados da pandemia: vacinacao, capacidade_hospitalar e medidas_sanitarias. Rotule manualmente os cinco textos: (1) “Postos municipais iniciam aplicação da dose de reforço para idosos”; (2) “Ocupação de leitos de UTI chega a 88% na rede pública”; (3) “Decreto mantém uso obrigatório de máscara no transporte coletivo”; (4) “Ampliação da vacinação contribui para reduzir internações em UTI”; (5) “Escolas adotam protocolo de ventilação e testagem semanal”. Resultado esperado: (1) vacinacao, (2) capacidade_hospitalar, (3) medidas_sanitarias, (5) medidas_sanitarias, e (4) identificado como caso de fronteira entre vacinacao e capacidade_hospitalar, justificando a necessidade de uma regra explícita no guia de anotação.$t$),
    (2, $t$Etapa 2 — Divisão treino/teste e prevenção de vazamento de dados$t$,
     $t$Avaliar um classificador nos mesmos textos usados para treiná-lo mede memorização, não capacidade de generalização. Por isso, separamos os dados em conjunto de treino (usado para aprender parâmetros) e conjunto de teste (mantido intacto até a avaliação final).

Dois erros técnicos invalidam a avaliação:
• Vazamento de dados (data leakage): ajustar o TfidfVectorizer com fit_transform no corpus completo ANTES do train_test_split faz o cálculo do vocabulário e dos pesos IDF enxergar os documentos de teste. A forma segura é encapsular vetorizador e classificador em um Pipeline do scikit-learn, chamando fit apenas em X_treino e predict em X_teste.
• Divisão não estratificada: em bases pequenas ou desbalanceadas, um sorteio comum pode deixar uma classe sub-representada no teste. Use stratify=y e fixe random_state para reprodutibilidade.$t$,
     $py$import pandas as pd
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.model_selection import train_test_split

registros = [
    ("Postos abrem cadastro para dose de reforço de idosos.", "vacinacao"),
    ("Campanha de vacinação amplia horário no fim de semana.", "vacinacao"),
    ("Lote de vacinas chega à central municipal de imunização.", "vacinacao"),
    ("Segunda dose disponível nas unidades básicas de saúde.", "vacinacao"),
    ("Vacinação infantil avança nas escolas municipais.", "vacinacao"),
    ("Hospital abre dez novos leitos de UTI para casos graves.", "capacidade_hospitalar"),
    ("Taxa de ocupação hospitalar atinge 84% na enfermaria.", "capacidade_hospitalar"),
    ("Rede pública reforça estoque de oxigênio nos prontos-socorros.", "capacidade_hospitalar"),
    ("Internações por síndrome respiratória crescem na região.", "capacidade_hospitalar"),
    ("Unidade de terapia intensiva opera próxima do limite.", "capacidade_hospitalar"),
    ("Protocolo recomenda uso de máscara em locais fechados.", "medidas_sanitarias"),
    ("Município amplia testagem rápida em terminais de ônibus.", "medidas_sanitarias"),
    ("Escolas seguem regra de ventilação natural nas salas.", "medidas_sanitarias"),
    ("Nota técnica orienta isolamento de cinco dias após teste positivo.", "medidas_sanitarias"),
    ("Higienização das mãos e distanciamento seguem recomendados.", "medidas_sanitarias"),
    # duplicata intencional para demonstrar limpeza pré-split
    ("Postos abrem cadastro para dose de reforço de idosos.", "vacinacao"),
]

df = pd.DataFrame(registros, columns=["texto", "classe"])
print(f"Total bruto: {len(df)} | Após deduplicação exata: {len(df.drop_duplicates(subset=['texto']))}")
df = df.drop_duplicates(subset=["texto"]).reset_index(drop=True)

X_treino, X_teste, y_treino, y_teste = train_test_split(
    df["texto"], df["classe"], test_size=0.33, stratify=df["classe"], random_state=42
)

print("\nDistribuição no treino:")
print(y_treino.value_counts())
print("\nDistribuição no teste:")
print(y_teste.value_counts())

# Ajuste CORRETO: fit_transform apenas no treino, transform no teste
vetorizador = TfidfVectorizer(lowercase=True)
X_treino_vec = vetorizador.fit_transform(X_treino)
X_teste_vec = vetorizador.transform(X_teste)
print(f"\nMatriz treino: {X_treino_vec.shape} | Matriz teste: {X_teste_vec.shape}")$py$,
     $t$Atividade 2 (split estratificado e vazamento). Execute o código e confira as contagens por classe no treino e no teste. Depois: (1) remova stratify=df['classe'] e teste random_state=0, 1 e 7, anotando quantas instâncias de cada classe caem no teste; (2) explique em 3 linhas o que aconteceria se a duplicata da lista não fosse removida antes do split e caísse tanto no treino quanto no teste. Resultado esperado: sem stratify, a proporção no teste oscila e alguma classe pode ficar quase ausente; manter duplicatas entre treino e teste causa vazamento e infla artificialmente o desempenho medido.$t$),
    (3, $t$Etapa 3 — Classificação com Naive Bayes Multinomial$t$,
     $t$O Naive Bayes Multinomial (MultinomialNB) é um dos baselines mais rápidos e clássicos para classificação de textos. Ele aplica o teorema de Bayes para estimar a probabilidade de cada classe dado o conjunto de termos do documento.

Conceitos essenciais:
• Suposição “ingênua” (naive): assume que, dada a classe, a ocorrência de cada termo é condicionalmente independente dos demais. Embora essa hipótese seja simplificadora para a linguagem natural, o modelo costuma produzir boas fronteiras de decisão em texto.
• Suavização de Laplace (parâmetro alpha, padrão 1.0): adiciona uma pseudocontagem positiva a cada termo do vocabulário. Sem suavização, uma palavra associada à classe ausente no treino zeraria o produto de probabilidades.
• Trabalha bem com matrizes esparsas de contagens ou TF-IDF (sem valores negativos) e treina em milissegundos.$t$,
     $py$stopwords_pt = [
    "a", "o", "as", "os", "de", "da", "do", "das", "dos", "e", "em", "no", "na",
    "nos", "nas", "com", "para", "por", "um", "uma", "ao", "aos", "às", "que", "se", "são",
]

dados = [
    # vacinacao
    ("Postos municipais iniciam aplicação da dose de reforço da vacina para idosos.", "vacinacao"),
    ("Campanha de vacinação amplia aplicação da segunda dose nos postos de saúde.", "vacinacao"),
    ("Novo lote de vacinas chega à central para reforçar a campanha de imunização.", "vacinacao"),
    ("Segunda dose da vacina contra COVID-19 está disponível nos postos municipais.", "vacinacao"),
    ("Vacinação infantil avança com aplicação de doses em escolas e postos.", "vacinacao"),
    ("Calendário de vacinação define novas datas para dose de reforço de gestantes.", "vacinacao"),
    ("Comprovante da vacina e registro da dose podem ser emitidos no aplicativo.", "vacinacao"),
    ("Equipes móveis levam campanha de vacinação e imunização para idosos acamados.", "vacinacao"),
    ("Cobertura da vacinação com terceira dose ultrapassa 70% no grupo prioritário.", "vacinacao"),
    ("Hospitais apoiam secretaria para ampliar imunização e reduzir internações graves.", "vacinacao"),
    # capacidade_hospitalar
    ("Ocupação de leitos de UTI para COVID-19 atinge 86% nos hospitais públicos.", "capacidade_hospitalar"),
    ("Hospital regional abre quinze novos leitos de UTI para internações graves.", "capacidade_hospitalar"),
    ("Rede hospitalar reforça estoque de oxigênio e leitos de UTI nas emergências.", "capacidade_hospitalar"),
    ("Aumento de internações pressiona hospitais e reduz vagas de leitos clínicos.", "capacidade_hospitalar"),
    ("Hospitais adiam cirurgias eletivas para ampliar leitos de UTI e internações.", "capacidade_hospitalar"),
    ("Boletim hospitalar aponta 42 internações graves e alta ocupação de leitos.", "capacidade_hospitalar"),
    ("Prefeitura contrata novos leitos de UTI em hospital filantrópico da região.", "capacidade_hospitalar"),
    ("Taxa de internações em hospitais e ocupação de leitos de UTI cai nesta semana.", "capacidade_hospitalar"),
    ("Falta de oxigênio hospitalar preocupa equipes de plantão nos leitos de UTI.", "capacidade_hospitalar"),
    ("Pronto-socorro mantém protocolo de triagem diante da fila por vagas clínicas.", "capacidade_hospitalar"),
    # medidas_sanitarias
    ("Decreto mantém uso obrigatório de máscara no transporte coletivo e locais fechados.", "medidas_sanitarias"),
    ("Município amplia protocolo de testagem rápida e orientação sanitária no centro.", "medidas_sanitarias"),
    ("Protocolo escolar exige máscara, ventilação natural e distanciamento nas salas.", "medidas_sanitarias"),
    ("Nota técnica atualiza protocolo de isolamento e testagem para casos confirmados.", "medidas_sanitarias"),
    ("Uso de máscara e higienização das mãos seguem obrigatórios em clínicas.", "medidas_sanitarias"),
    ("Vigilância fiscaliza protocolo sanitário, uso de máscara e distanciamento em eventos.", "medidas_sanitarias"),
    ("Guia sanitário orienta higienização das mãos, máscara e isolamento preventivo.", "medidas_sanitarias"),
    ("Barreiras sanitárias reforçam orientação sobre máscara e testagem em rodoviárias.", "medidas_sanitarias"),
    ("Pessoas com sintomas devem fazer testagem rápida e manter isolamento domiciliar.", "medidas_sanitarias"),
    ("Postos de saúde distribuem máscaras e orientam isolamento após casos na rede.", "medidas_sanitarias"),
]

from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics import classification_report, confusion_matrix
from sklearn.model_selection import train_test_split
from sklearn.naive_bayes import MultinomialNB
from sklearn.pipeline import Pipeline

textos = [t for t, _ in dados]
rotulos = [r for _, r in dados]
classes = ["capacidade_hospitalar", "medidas_sanitarias", "vacinacao"]

X_treino, X_teste, y_treino, y_teste = train_test_split(
    textos, rotulos, test_size=0.30, stratify=rotulos, random_state=42
)

nb_pipeline = Pipeline([
    ("tfidf", TfidfVectorizer(stop_words=stopwords_pt, ngram_range=(1, 2), lowercase=True)),
    ("clf", MultinomialNB(alpha=1.0)),
])
nb_pipeline.fit(X_treino, y_treino)
y_pred = nb_pipeline.predict(X_teste)

print("Matriz de confusão (Naive Bayes):", classes)
print(confusion_matrix(y_teste, y_pred, labels=classes))
print()
print(classification_report(y_teste, y_pred, labels=classes, zero_division=0))

frase_fronteira = ["Avanço da vacinação ajuda a diminuir internações em leitos de UTI."]
probs = nb_pipeline.predict_proba(frase_fronteira)[0]
print("Probabilidades na frase de fronteira:")
for c, p in zip(nb_pipeline.classes_, probs):
    print(f"  {c:22}: {p:.3f}")$py$,
     $t$Atividade 3 (Naive Bayes e suavização). Execute o código e registre matriz de confusão, precisão, recall, F1 por classe e as probabilidades previstas para a frase de fronteira. Depois, altere alpha=1.0 para alpha=0.1 e alpha=5.0 e observe o efeito nas probabilidades e no F1. Resultado esperado: valores maiores de alpha suavizam mais as probabilidades (aproximando-as da distribuição uniforme), enquanto alpha menor deixa o modelo mais confiante nas contagens observadas no treino.$t$),
    (4, $t$Etapa 4 — Regressão Logística e comparação de modelos$t$,
     $t$A Regressão Logística é um classificador discriminativo linear muito eficaz em representações esparsas como TF-IDF. Em vez de modelar como cada classe gera palavras (como o Naive Bayes), ela aprende diretamente pesos (coeficientes) que maximizam a separação entre as classes, convertendo o escore linear em probabilidades por meio da função logística (sigmoide no caso binário, softmax no multiclasse).

Vantagens práticas:
• Lida bem com termos correlacionados (como “leitos” e “uti”), onde a hipótese de independência do Naive Bayes é violada.
• Interpretabilidade direta: os coeficientes em clf.coef_ mostram quais palavras empurram a decisão para cada classe.
• Controle de regularização pelo parâmetro C: valores menores de C aplicam regularização mais forte (reduzindo sobreajuste); valores maiores de C permitem ajuste mais livre aos dados de treino.
• O parâmetro class_weight='balanced' aumenta o peso das classes minoritárias durante o ajuste.$t$,
     $py$stopwords_pt = [
    "a", "o", "as", "os", "de", "da", "do", "das", "dos", "e", "em", "no", "na",
    "nos", "nas", "com", "para", "por", "um", "uma", "ao", "aos", "às", "que", "se", "são",
]

dados = [
    # vacinacao
    ("Postos municipais iniciam aplicação da dose de reforço da vacina para idosos.", "vacinacao"),
    ("Campanha de vacinação amplia aplicação da segunda dose nos postos de saúde.", "vacinacao"),
    ("Novo lote de vacinas chega à central para reforçar a campanha de imunização.", "vacinacao"),
    ("Segunda dose da vacina contra COVID-19 está disponível nos postos municipais.", "vacinacao"),
    ("Vacinação infantil avança com aplicação de doses em escolas e postos.", "vacinacao"),
    ("Calendário de vacinação define novas datas para dose de reforço de gestantes.", "vacinacao"),
    ("Comprovante da vacina e registro da dose podem ser emitidos no aplicativo.", "vacinacao"),
    ("Equipes móveis levam campanha de vacinação e imunização para idosos acamados.", "vacinacao"),
    ("Cobertura da vacinação com terceira dose ultrapassa 70% no grupo prioritário.", "vacinacao"),
    ("Hospitais apoiam secretaria para ampliar imunização e reduzir internações graves.", "vacinacao"),
    # capacidade_hospitalar
    ("Ocupação de leitos de UTI para COVID-19 atinge 86% nos hospitais públicos.", "capacidade_hospitalar"),
    ("Hospital regional abre quinze novos leitos de UTI para internações graves.", "capacidade_hospitalar"),
    ("Rede hospitalar reforça estoque de oxigênio e leitos de UTI nas emergências.", "capacidade_hospitalar"),
    ("Aumento de internações pressiona hospitais e reduz vagas de leitos clínicos.", "capacidade_hospitalar"),
    ("Hospitais adiam cirurgias eletivas para ampliar leitos de UTI e internações.", "capacidade_hospitalar"),
    ("Boletim hospitalar aponta 42 internações graves e alta ocupação de leitos.", "capacidade_hospitalar"),
    ("Prefeitura contrata novos leitos de UTI em hospital filantrópico da região.", "capacidade_hospitalar"),
    ("Taxa de internações em hospitais e ocupação de leitos de UTI cai nesta semana.", "capacidade_hospitalar"),
    ("Falta de oxigênio hospitalar preocupa equipes de plantão nos leitos de UTI.", "capacidade_hospitalar"),
    ("Pronto-socorro mantém protocolo de triagem diante da fila por vagas clínicas.", "capacidade_hospitalar"),
    # medidas_sanitarias
    ("Decreto mantém uso obrigatório de máscara no transporte coletivo e locais fechados.", "medidas_sanitarias"),
    ("Município amplia protocolo de testagem rápida e orientação sanitária no centro.", "medidas_sanitarias"),
    ("Protocolo escolar exige máscara, ventilação natural e distanciamento nas salas.", "medidas_sanitarias"),
    ("Nota técnica atualiza protocolo de isolamento e testagem para casos confirmados.", "medidas_sanitarias"),
    ("Uso de máscara e higienização das mãos seguem obrigatórios em clínicas.", "medidas_sanitarias"),
    ("Vigilância fiscaliza protocolo sanitário, uso de máscara e distanciamento em eventos.", "medidas_sanitarias"),
    ("Guia sanitário orienta higienização das mãos, máscara e isolamento preventivo.", "medidas_sanitarias"),
    ("Barreiras sanitárias reforçam orientação sobre máscara e testagem em rodoviárias.", "medidas_sanitarias"),
    ("Pessoas com sintomas devem fazer testagem rápida e manter isolamento domiciliar.", "medidas_sanitarias"),
    ("Postos de saúde distribuem máscaras e orientam isolamento após casos na rede.", "medidas_sanitarias"),
]

from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import classification_report, f1_score
from sklearn.model_selection import train_test_split
from sklearn.naive_bayes import MultinomialNB
from sklearn.pipeline import Pipeline

textos = [t for t, _ in dados]
rotulos = [r for _, r in dados]
classes = ["capacidade_hospitalar", "medidas_sanitarias", "vacinacao"]

X_treino, X_teste, y_treino, y_teste = train_test_split(
    textos, rotulos, test_size=0.30, stratify=rotulos, random_state=42
)

modelos = {
    "Naive Bayes": Pipeline([
        ("tfidf", TfidfVectorizer(stop_words=stopwords_pt, ngram_range=(1, 2), lowercase=True)),
        ("clf", MultinomialNB(alpha=1.0)),
    ]),
    "Regressão Logística": Pipeline([
        ("tfidf", TfidfVectorizer(stop_words=stopwords_pt, ngram_range=(1, 2), lowercase=True)),
        ("clf", LogisticRegression(C=1.0, max_iter=1000, random_state=42)),
    ]),
}

for nome, pipe in modelos.items():
    pipe.fit(X_treino, y_treino)
    pred = pipe.predict(X_teste)
    macro_f1 = f1_score(y_teste, pred, average="macro", zero_division=0)
    print(f"=== {nome} (Macro-F1 = {macro_f1:.3f}) ===")
    print(classification_report(y_teste, pred, labels=classes, zero_division=0))

lr_pipe = modelos["Regressão Logística"]
termos = lr_pipe.named_steps["tfidf"].get_feature_names_out()
coefs = lr_pipe.named_steps["clf"].coef_
print("Top 5 termos de maior peso na Regressão Logística:")
for idx, classe in enumerate(lr_pipe.named_steps["clf"].classes_):
    top_idx = coefs[idx].argsort()[::-1][:5]
    print(f"  {classe:22}: {[termos[i] for i in top_idx]}")$py$,
     $t$Atividade 4 (comparação e interpretabilidade). Execute o código e compare Naive Bayes e Regressão Logística no mesmo split usando Macro-F1 e as métricas por classe. Em seguida: (1) altere o parâmetro C da Regressão Logística para 0.2 e 5.0; (2) inspecione os 5 termos de maior peso de cada classe e compare os termos aprendidos com e sem stop_words=stopwords_pt no TfidfVectorizer. Resultado esperado: com a lista de stopwords, os termos de maior peso passam a refletir o domínio (como “leitos”, “uti”, “máscara”, “dose” e “vacina”), enquanto sem stopwords palavras genéricas como “de” e “em” competem pelo topo.$t$),
    (5, $t$Etapa 5 — Matriz de confusão, precisão, recall, F1 e o limite da acurácia$t$,
     $t$A matriz de confusão organiza as previsões cruzando o rótulo real (linhas) com o rótulo previsto (colunas). Para qualquer classe de interesse:
• Verdadeiro Positivo (VP): pertencia à classe e foi previsto nela.
• Falso Positivo (FP): NÃO pertencia à classe, mas foi previsto nela.
• Falso Negativo (FN): pertencia à classe, mas o modelo deixou de identificá-lo.
• Verdadeiro Negativo (VN): não pertencia à classe e foi corretamente rejeitado.

A partir desses valores:
• Precisão = VP / (VP + FP): entre os documentos marcados como classe X, quantos realmente são X.
• Recall (Revocação) = VP / (VP + FN): entre todos os documentos reais da classe X, quantos foram recuperados.
• F1 = 2 · Precisão · Recall / (Precisão + Recall): média harmônica, que cai fortemente se uma das duas for baixa.
• Macro-F1: média simples do F1 de cada classe, dando o mesmo peso a classes raras e frequentes.

Por que acurácia NUNCA deve ser a única métrica? Em uma base de triagem com 90% de comunicados comuns e 10% de alertas críticos de desabastecimento, um classificador trivial que chuta “comum” para tudo obtém 90% de acurácia, mas recall = 0,00 e F1 = 0,00 na classe crítica!$t$,
     $py$from sklearn.dummy import DummyClassifier
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import accuracy_score, classification_report, confusion_matrix, f1_score
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline

# Cenário desbalanceado: 36 comunicados rotineiros vs 6 alertas críticos
rotineiros = [
    f"Boletim semanal {i}: unidade básica mantém horário regular de atendimento e vacinação."
    for i in range(1, 37)
]
criticos = [
    "Alerta urgente: falta de oxigênio medicinal na UPA central exige remanejamento.",
    "Alerta urgente: desabastecimento de insumos para intubação na UTI regional.",
    "Alerta crítico: ocupação de 100% dos leitos intensivos sem vaga de retaguarda.",
    "Alerta urgente: falta de doses e falha na rede de frio interrompem vacinação.",
    "Alerta crítico: desabastecimento de testes e sobrecarga extrema na emergência.",
    "Alerta urgente: falta de respiradores na unidade hospitalar de referência.",
]

X = rotineiros + criticos
y = ["rotineiro"] * len(rotineiros) + ["alerta_critico"] * len(criticos)

X_treino, X_teste, y_treino, y_teste = train_test_split(
    X, y, test_size=0.33, stratify=y, random_state=42
)

dummy = DummyClassifier(strategy="most_frequent")
dummy.fit(X_treino, y_treino)
pred_dummy = dummy.predict(X_teste)

lr_bal = Pipeline([
    ("tfidf", TfidfVectorizer(lowercase=True)),
    ("clf", LogisticRegression(class_weight="balanced", max_iter=1000, random_state=42)),
])
lr_bal.fit(X_treino, y_treino)
pred_lr = lr_bal.predict(X_teste)

for nome, pred in [("Classificador trivial (classe majoritária)", pred_dummy),
                   ("Regressão Logística (class_weight='balanced')", pred_lr)]:
    acc = accuracy_score(y_teste, pred)
    f1_crit = f1_score(y_teste, pred, pos_label="alerta_critico", zero_division=0)
    print(f"=== {nome} ===")
    print(f"Acurácia = {acc:.2f} | F1 (alerta_critico) = {f1_crit:.2f}")
    print("Matriz de confusão [rotineiro, alerta_critico]:")
    print(confusion_matrix(y_teste, pred, labels=["rotineiro", "alerta_critico"]))
    print(classification_report(y_teste, pred, labels=["rotineiro", "alerta_critico"], zero_division=0))$py$,
     $t$Atividade 5 (cálculo manual e desbalanceamento). (1) Execute o código e compare a acurácia e o F1 da classe alerta_critico entre o classificador trivial e a Regressão Logística balanceada. (2) Considere agora um sistema de triagem que, em 100 textos de teste (20 alertas críticos reais e 80 rotineiros), gerou VP=16, FP=4, FN=4 e VN=76 para a classe alerta_critico. Calcule à mão precisão, recall e F1 dessa classe. Resultado esperado: no script, o modelo trivial tem acurácia alta (~0,86) mas F1=0,00 em alerta_critico; no cálculo manual, precisão = 16/20 = 0,80, recall = 16/20 = 0,80 e F1 = 0,80.$t$),
    (6, $t$Etapa 6 — Validação cruzada, análise de erros e próximos passos$t$,
     $t$Quando o corpus rotulado é pequeno ou médio, depender de uma única divisão treino/teste pode gerar resultados instáveis conforme a sorte do sorteio. A validação cruzada estratificada (StratifiedKFold) divide os dados em k partições (folds), mantendo a proporção das classes: a cada rodada, treina em k-1 folds e avalia no fold restante, sempre com o Pipeline ajustado apenas nos folds de treino. No final, relata-se média e desvio-padrão do Macro-F1.

Além dos números, inspecione sempre os documentos classificados incorretamente: muitos erros revelam rótulos ambíguos, vocabulário novo ou textos que combinam dois temas.

E quando considerar modelos neurais pré-treinados (como Transformers em português)? Naive Bayes e Regressão Logística são rápidos, interpretáveis e excelentes baselines. Transformers tendem a capturar melhor contexto amplo e paráfrases quando há maior volume de exemplos rotulados e recursos computacionais, mas continuam sujeitos aos mesmos requisitos de separação sem vazamento e avaliação por classe.$t$,
     $py$stopwords_pt = [
    "a", "o", "as", "os", "de", "da", "do", "das", "dos", "e", "em", "no", "na",
    "nos", "nas", "com", "para", "por", "um", "uma", "ao", "aos", "às", "que", "se", "são",
]

dados = [
    # vacinacao
    ("Postos municipais iniciam aplicação da dose de reforço da vacina para idosos.", "vacinacao"),
    ("Campanha de vacinação amplia aplicação da segunda dose nos postos de saúde.", "vacinacao"),
    ("Novo lote de vacinas chega à central para reforçar a campanha de imunização.", "vacinacao"),
    ("Segunda dose da vacina contra COVID-19 está disponível nos postos municipais.", "vacinacao"),
    ("Vacinação infantil avança com aplicação de doses em escolas e postos.", "vacinacao"),
    ("Calendário de vacinação define novas datas para dose de reforço de gestantes.", "vacinacao"),
    ("Comprovante da vacina e registro da dose podem ser emitidos no aplicativo.", "vacinacao"),
    ("Equipes móveis levam campanha de vacinação e imunização para idosos acamados.", "vacinacao"),
    ("Cobertura da vacinação com terceira dose ultrapassa 70% no grupo prioritário.", "vacinacao"),
    ("Hospitais apoiam secretaria para ampliar imunização e reduzir internações graves.", "vacinacao"),
    # capacidade_hospitalar
    ("Ocupação de leitos de UTI para COVID-19 atinge 86% nos hospitais públicos.", "capacidade_hospitalar"),
    ("Hospital regional abre quinze novos leitos de UTI para internações graves.", "capacidade_hospitalar"),
    ("Rede hospitalar reforça estoque de oxigênio e leitos de UTI nas emergências.", "capacidade_hospitalar"),
    ("Aumento de internações pressiona hospitais e reduz vagas de leitos clínicos.", "capacidade_hospitalar"),
    ("Hospitais adiam cirurgias eletivas para ampliar leitos de UTI e internações.", "capacidade_hospitalar"),
    ("Boletim hospitalar aponta 42 internações graves e alta ocupação de leitos.", "capacidade_hospitalar"),
    ("Prefeitura contrata novos leitos de UTI em hospital filantrópico da região.", "capacidade_hospitalar"),
    ("Taxa de internações em hospitais e ocupação de leitos de UTI cai nesta semana.", "capacidade_hospitalar"),
    ("Falta de oxigênio hospitalar preocupa equipes de plantão nos leitos de UTI.", "capacidade_hospitalar"),
    ("Pronto-socorro mantém protocolo de triagem diante da fila por vagas clínicas.", "capacidade_hospitalar"),
    # medidas_sanitarias
    ("Decreto mantém uso obrigatório de máscara no transporte coletivo e locais fechados.", "medidas_sanitarias"),
    ("Município amplia protocolo de testagem rápida e orientação sanitária no centro.", "medidas_sanitarias"),
    ("Protocolo escolar exige máscara, ventilação natural e distanciamento nas salas.", "medidas_sanitarias"),
    ("Nota técnica atualiza protocolo de isolamento e testagem para casos confirmados.", "medidas_sanitarias"),
    ("Uso de máscara e higienização das mãos seguem obrigatórios em clínicas.", "medidas_sanitarias"),
    ("Vigilância fiscaliza protocolo sanitário, uso de máscara e distanciamento em eventos.", "medidas_sanitarias"),
    ("Guia sanitário orienta higienização das mãos, máscara e isolamento preventivo.", "medidas_sanitarias"),
    ("Barreiras sanitárias reforçam orientação sobre máscara e testagem em rodoviárias.", "medidas_sanitarias"),
    ("Pessoas com sintomas devem fazer testagem rápida e manter isolamento domiciliar.", "medidas_sanitarias"),
    ("Postos de saúde distribuem máscaras e orientam isolamento após casos na rede.", "medidas_sanitarias"),
]

from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.model_selection import StratifiedKFold, cross_val_predict, cross_val_score
from sklearn.naive_bayes import MultinomialNB
from sklearn.pipeline import Pipeline

X = [t for t, _ in dados]
y = [r for _, r in dados]
cv = StratifiedKFold(n_splits=5, shuffle=True, random_state=42)

modelos = {
    "Naive Bayes": Pipeline([
        ("tfidf", TfidfVectorizer(stop_words=stopwords_pt, ngram_range=(1, 2), lowercase=True)),
        ("clf", MultinomialNB(alpha=1.0)),
    ]),
    "Regressão Logística": Pipeline([
        ("tfidf", TfidfVectorizer(stop_words=stopwords_pt, ngram_range=(1, 2), lowercase=True)),
        ("clf", LogisticRegression(C=1.0, max_iter=1000, random_state=42)),
    ]),
}

for nome, pipe in modelos.items():
    scores = cross_val_score(pipe, X, y, cv=cv, scoring="f1_macro")
    print(f"{nome:22} | Macro-F1 (5-fold): média={scores.mean():.3f} (+/- {scores.std():.3f})")
    preds = cross_val_predict(pipe, X, y, cv=cv)
    erros = [(real, prev, txt) for txt, real, prev in zip(X, y, preds) if real != prev]
    print(f"   Total de erros na validação cruzada: {len(erros)}")
    for real, prev, txt in erros[:3]:
        print(f"   - real={real} | previsto={prev} | {txt}")$py$,
     $t$Atividade 6 (validação cruzada e relato final). Execute o código, anote média e desvio-padrão do Macro-F1 dos dois modelos e leia os textos em que cada classificador errou. Em seguida, escreva um mini-relatório técnico (8 a 12 linhas) comparando Naive Bayes e Regressão Logística, explicando por que um erro específico ocorreu (por exemplo, vocabulário raro ou sobreposição entre termos hospitalares e sanitários) e propondo uma melhoria reprodutível. Resultado esperado: relato que usa média/desvio de Macro-F1, não depende de acurácia isolada e fundamenta a escolha do modelo na análise de erros.$t$)
)
INSERT INTO lesson_sections (lesson_id, order_index, title, content_md, python_code, exercise_md)
SELECT l.id, s.order_index, s.title, s.content_md, s.python_code, s.exercise_md
FROM section_seed s
JOIN lessons l ON l.slug = $t$classificacao-automatica-textos-covid$t$
JOIN modules m ON m.id = l.module_id AND m.slug = $t$classificacao-automatica-textos$t$
ON CONFLICT (lesson_id, order_index) DO UPDATE SET
    title = EXCLUDED.title,
    content_md = EXCLUDED.content_md,
    python_code = EXCLUDED.python_code,
    exercise_md = EXCLUDED.exercise_md;

INSERT INTO quizzes (module_id, lesson_id, slug, title, min_score, xp_reward, questions_per_attempt)
SELECT l.module_id, l.id, $t$classificacao-automatica-textos-final$t$, $t$Quiz final: classificação automática de textos$t$, 70, 50, 20
FROM lessons l JOIN modules m ON m.id = l.module_id
WHERE l.slug = $t$classificacao-automatica-textos-covid$t$ AND m.slug = $t$classificacao-automatica-textos$t$
ON CONFLICT (slug) DO UPDATE SET lesson_id = EXCLUDED.lesson_id, title = EXCLUDED.title,
    min_score = EXCLUDED.min_score, xp_reward = EXCLUDED.xp_reward,
    questions_per_attempt = EXCLUDED.questions_per_attempt;

WITH question_seed(order_index, question_slug, statement, options_json, correct_option, explanation, feedback_correct, feedback_incorrect) AS (
    VALUES
    (1, $t$classificacao-definicao$t$, $t$O que caracteriza a classificação automática de textos como aprendizado supervisionado?$t$,
     $o$["O modelo aprende a associar textos a categorias predefinidas a partir de exemplos previamente rotulados.", "O modelo descobre tópicos ocultos sem utilizar nenhum rótulo no treinamento.", "O algoritmo apenas conta palavras frequentes sem prever categorias.", "O modelo traduz textos automaticamente entre dois idiomas."]$o$, 0,
     $t$No aprendizado supervisionado, cada exemplo de treino possui um rótulo conhecido que orienta o ajuste do classificador.$t$,
     $t$Correto! No aprendizado supervisionado, cada exemplo de treino possui um rótulo conhecido que orienta o ajuste do classificador.$t$,
     $t$Resposta correta: O modelo aprende a associar textos a categorias predefinidas a partir de exemplos previamente rotulados. No aprendizado supervisionado, cada exemplo de treino possui um rótulo conhecido que orienta o ajuste do classificador.$t$),
    (2, $t$guia-rotulagem$t$, $t$Por que redigir um guia de rotulagem antes de anotar notícias sobre COVID-19 para classificação?$t$,
     $o$["Para dispensar o conjunto de teste ao final do experimento.", "Para padronizar critérios entre anotadores e definir como tratar textos de fronteira que citam mais de um assunto.", "Para obrigar o TfidfVectorizer a remover todos os números.", "Para garantir que todas as classes tenham exatamente 100 palavras."]$o$, 1,
     $t$Um guia claro reduz ruído nos rótulos, aumenta a consistência da anotação e melhora o teto de desempenho do modelo.$t$,
     $t$Correto! Um guia claro reduz ruído nos rótulos, aumenta a consistência da anotação e melhora o teto de desempenho do modelo.$t$,
     $t$Resposta correta: Para padronizar critérios entre anotadores e definir como tratar textos de fronteira que citam mais de um assunto. Um guia claro reduz ruído nos rótulos, aumenta a consistência da anotação e melhora o teto de desempenho do modelo.$t$),
    (3, $t$deduplicacao-antes-split$t$, $t$Por que remover documentos duplicados ANTES de executar o train_test_split?$t$,
     $o$["Porque o scikit-learn rejeita listas que contenham frases parecidas.", "Porque a deduplicação aumenta a quantidade de classes do problema.", "Para evitar que cópias idênticas apareçam simultaneamente no treino e no teste, causando vazamento de dados e avaliação otimista.", "Para transformar textos não estruturados em séries temporais."]$o$, 2,
     $t$Duplicatas presentes nos dois conjuntos permitem que o modelo acerte no teste por pura memorização, inflando artificialmente as métricas.$t$,
     $t$Correto! Duplicatas presentes nos dois conjuntos permitem que o modelo acerte no teste por pura memorização, inflando artificialmente as métricas.$t$,
     $t$Resposta correta: Para evitar que cópias idênticas apareçam simultaneamente no treino e no teste, causando vazamento de dados e avaliação otimista. Duplicatas presentes nos dois conjuntos permitem que o modelo acerte no teste por pura memorização, inflando artificialmente as métricas.$t$),
    (4, $t$classes-desbalanceadas$t$, $t$Em um corpus de 1.000 comunicados de saúde, 920 são rotineiros e 80 são alertas críticos de desabastecimento. Como esse cenário é caracterizado?$t$,
     $o$["Corpus perfeitamente balanceado.", "Problema não supervisionado sem rótulos.", "Erro de codificação de caracteres.", "Conjunto de dados desbalanceado, que exige estratificação e métricas por classe (precisão, recall e F1)."]$o$, 3,
     $t$Quando uma classe é muito mais frequente que outra, decisões de divisão e avaliação precisam proteger a classe minoritária.$t$,
     $t$Correto! Quando uma classe é muito mais frequente que outra, decisões de divisão e avaliação precisam proteger a classe minoritária.$t$,
     $t$Resposta correta: Conjunto de dados desbalanceado, que exige estratificação e métricas por classe (precisão, recall e F1). Quando uma classe é muito mais frequente que outra, decisões de divisão e avaliação precisam proteger a classe minoritária.$t$),
    (5, $t$caso-fronteira$t$, $t$A manchete “Ampliação da vacinação reduz internações em leitos de UTI” cita dois temas do esquema (“vacinacao” e “capacidade_hospitalar”). Como lidar com esse tipo de texto?$t$,
     $o$["Definir uma regra explícita no guia de anotação (por exemplo, critério de foco principal ou reformulação para classificação multirrótulo).", "Apagar aleatoriamente metade da frase até sobrar apenas um tema.", "Atribuir um rótulo diferente a cada execução do modelo.", "Classificar o texto automaticamente sem incluir essa categoria no treino."]$o$, 0,
     $t$Casos de fronteira exigem critério documentado: ou uma regra clara de classe principal (multiclasse) ou permissão de múltiplos rótulos (multirrótulo).$t$,
     $t$Correto! Casos de fronteira exigem critério documentado: ou uma regra clara de classe principal (multiclasse) ou permissão de múltiplos rótulos (multirrótulo).$t$,
     $t$Resposta correta: Definir uma regra explícita no guia de anotação (por exemplo, critério de foco principal ou reformulação para classificação multirrótulo). Casos de fronteira exigem critério documentado: ou uma regra clara de classe principal (multiclasse) ou permissão de múltiplos rótulos (multirrótulo).$t$),
    (6, $t$limpeza-sinal$t$, $t$Em classificação de textos sobre COVID-19, por que remover acentos, siglas (“UTI”) ou números sem análise prévia pode prejudicar o classificador?$t$,
     $o$["Porque o MultinomialNB só aceita textos numéricos.", "Porque termos específicos do domínio e siglas podem ser justamente os atributos mais discriminativos entre as classes.", "Porque o Python não processa letras maiúsculas.", "Porque a limpeza impede o uso de validação cruzada."]$o$, 1,
     $t$Decisões de pré-processamento devem preservar sinais úteis ao domínio e ser validadas experimentalmente.$t$,
     $t$Correto! Decisões de pré-processamento devem preservar sinais úteis ao domínio e ser validadas experimentalmente.$t$,
     $t$Resposta correta: Porque termos específicos do domínio e siglas podem ser justamente os atributos mais discriminativos entre as classes. Decisões de pré-processamento devem preservar sinais úteis ao domínio e ser validadas experimentalmente.$t$),
    (7, $t$treino-vs-teste$t$, $t$Qual é o papel principal do conjunto de teste na classificação automática de textos?$t$,
     $o$["Ajustar os pesos do classificador e escolher o vocabulário do TF-IDF.", "Substituir a etapa de limpeza de duplicatas.", "Estimar de forma imparcial como o modelo generaliza para textos inéditos não usados no treino.", "Aumentar artificialmente o F1 do modelo após o treino."]$o$, 2,
     $t$O conjunto de teste deve permanecer isolado durante o treino para fornecer uma estimativa honesta da generalização.$t$,
     $t$Correto! O conjunto de teste deve permanecer isolado durante o treino para fornecer uma estimativa honesta da generalização.$t$,
     $t$Resposta correta: Estimar de forma imparcial como o modelo generaliza para textos inéditos não usados no treino. O conjunto de teste deve permanecer isolado durante o treino para fornecer uma estimativa honesta da generalização.$t$),
    (8, $t$vazamento-tfidf$t$, $t$Um estudante executou tfidf.fit_transform(todos_os_textos) e só depois chamou train_test_split. Qual problema metodológico ocorreu?$t$,
     $o$["Nenhum, pois o TF-IDF não aprende nenhum parâmetro dos dados.", "Erro de memória insuficiente na matriz esparsa.", "Inversão das classes na matriz de confusão.", "Vazamento de dados (data leakage), pois o vocabulário e os pesos IDF incorporaram estatísticas do conjunto de teste."]$o$, 3,
     $t$O vetorizador deve aprender vocabulário e IDF exclusivamente no treino (fit_transform no treino e transform no teste).$t$,
     $t$Correto! O vetorizador deve aprender vocabulário e IDF exclusivamente no treino (fit_transform no treino e transform no teste).$t$,
     $t$Resposta correta: Vazamento de dados (data leakage), pois o vocabulário e os pesos IDF incorporaram estatísticas do conjunto de teste. O vetorizador deve aprender vocabulário e IDF exclusivamente no treino (fit_transform no treino e transform no teste).$t$),
    (9, $t$pipeline-beneficio$t$, $t$Por que encapsular TfidfVectorizer e o classificador dentro de um Pipeline do scikit-learn é uma boa prática?$t$,
     $o$["Garante que o ajuste do vetorizador ocorra apenas nos dados de treino em cada divisão (incluindo validação cruzada), prevenindo vazamento.", "Elimina a necessidade de rotular os documentos de treino.", "Faz o Naive Bayes deixar de usar o teorema de Bayes.", "Garante que precisão e recall sejam sempre iguais a 1,00."]$o$, 0,
     $t$O Pipeline encadeia pré-processamento e modelo como uma unidade segura, evitando vazamento entre treino e validação/teste.$t$,
     $t$Correto! O Pipeline encadeia pré-processamento e modelo como uma unidade segura, evitando vazamento entre treino e validação/teste.$t$,
     $t$Resposta correta: Garante que o ajuste do vetorizador ocorra apenas nos dados de treino em cada divisão (incluindo validação cruzada), prevenindo vazamento. O Pipeline encadeia pré-processamento e modelo como uma unidade segura, evitando vazamento entre treino e validação/teste.$t$),
    (10, $t$stratify-funcao$t$, $t$O que faz o argumento stratify=y na função train_test_split(X, y, test_size=0.30, stratify=y, random_state=42)?$t$,
     $o$["Ordena os textos em ordem alfabética antes de dividir.", "Mantém aproximadamente as mesmas proporções das classes tanto no conjunto de treino quanto no de teste.", "Remove 30% das palavras menos frequentes do vocabulário.", "Garante que todas as frases do teste tenham o mesmo tamanho."]$o$, 1,
     $t$A divisão estratificada preserva a distribuição original dos rótulos em ambas as partições.$t$,
     $t$Correto! A divisão estratificada preserva a distribuição original dos rótulos em ambas as partições.$t$,
     $t$Resposta correta: Mantém aproximadamente as mesmas proporções das classes tanto no conjunto de treino quanto no de teste. A divisão estratificada preserva a distribuição original dos rótulos em ambas as partições.$t$),
    (11, $t$random-state-split$t$, $t$Qual é a função de definir random_state=42 no train_test_split?$t$,
     $o$["Escolher automaticamente o melhor algoritmo entre Naive Bayes e Regressão Logística.", "Aumentar o recall da classe minoritária.", "Tornar a partição aleatória reprodutível quando o experimento for executado novamente com os mesmos dados.", "Impedir que o texto seja convertido para minúsculas."]$o$, 2,
     $t$Fixar a semente aleatória permite repetir exatamente o mesmo experimento e comparar modelos no mesmo conjunto de teste.$t$,
     $t$Correto! Fixar a semente aleatória permite repetir exatamente o mesmo experimento e comparar modelos no mesmo conjunto de teste.$t$,
     $t$Resposta correta: Tornar a partição aleatória reprodutível quando o experimento for executado novamente com os mesmos dados. Fixar a semente aleatória permite repetir exatamente o mesmo experimento e comparar modelos no mesmo conjunto de teste.$t$),
    (12, $t$comparacao-justa$t$, $t$Para comparar de maneira justa Naive Bayes e Regressão Logística em um corpus de COVID-19, o que é obrigatório?$t$,
     $o$["Treinar cada modelo em um conjunto de teste diferente.", "Avaliar o Naive Bayes no treino e a Regressão Logística no teste.", "Comparar apenas o tempo de escrita do código em linhas.", "Avaliar ambos os modelos exatamente na mesma partição de teste (ou nos mesmos folds de validação cruzada) com as mesmas métricas."]$o$, 3,
     $t$Comparações válidas exigem o mesmo protocolo de divisão e o mesmo conjunto de métricas por classe.$t$,
     $t$Correto! Comparações válidas exigem o mesmo protocolo de divisão e o mesmo conjunto de métricas por classe.$t$,
     $t$Resposta correta: Avaliar ambos os modelos exatamente na mesma partição de teste (ou nos mesmos folds de validação cruzada) com as mesmas métricas. Comparações válidas exigem o mesmo protocolo de divisão e o mesmo conjunto de métricas por classe.$t$),
    (13, $t$teste-unico-risco$t$, $t$Qual risco surge quando alguém ajusta hiperparâmetros repetidamente olhando o desempenho no conjunto de teste final?$t$,
     $o$["Sobreajuste ao conjunto de teste (vazamento indireto), perdendo a avaliação imparcial da generalização.", "Aumento da independência entre treino e teste.", "Redução automática do número de classes.", "Eliminação da necessidade de suavização no Naive Bayes."]$o$, 0,
     $t$A escolha de hiperparâmetros deve usar validação cruzada ou conjunto de validação, preservando o teste apenas para a avaliação final.$t$,
     $t$Correto! A escolha de hiperparâmetros deve usar validação cruzada ou conjunto de validação, preservando o teste apenas para a avaliação final.$t$,
     $t$Resposta correta: Sobreajuste ao conjunto de teste (vazamento indireto), perdendo a avaliação imparcial da generalização. A escolha de hiperparâmetros deve usar validação cruzada ou conjunto de validação, preservando o teste apenas para a avaliação final.$t$),
    (14, $t$nb-suposicao$t$, $t$Por que o classificador Naive Bayes é chamado de “ingênuo” (naive)?$t$,
     $o$["Porque não utiliza probabilidades no cálculo da decisão.", "Porque assume que, condicionadas à classe, as ocorrências das palavras no documento são independentes entre si.", "Porque só funciona em problemas com duas classes.", "Porque ignora completamente a frequência das palavras."]$o$, 1,
     $t$A suposição de independência condicional simplifica drasticamente a estimação probabilística, apesar de palavras reais serem correlacionadas.$t$,
     $t$Correto! A suposição de independência condicional simplifica drasticamente a estimação probabilística, apesar de palavras reais serem correlacionadas.$t$,
     $t$Resposta correta: Porque assume que, condicionadas à classe, as ocorrências das palavras no documento são independentes entre si. A suposição de independência condicional simplifica drasticamente a estimação probabilística, apesar de palavras reais serem correlacionadas.$t$),
    (15, $t$nb-laplace$t$, $t$Para que serve a suavização de Laplace (parâmetro alpha > 0) no MultinomialNB?$t$,
     $o$["Para remover stopwords automaticamente antes da vetorização.", "Para eliminar a classe majoritária em dados desbalanceados.", "Para evitar que uma palavra ausente em uma classe durante o treino zere toda a probabilidade multiplicativa daquela classe.", "Para converter a matriz de contagens em embeddings densos."]$o$, 2,
     $t$Sem suavização, uma única palavra com contagem zero em uma classe anularia o produto das probabilidades condicionais.$t$,
     $t$Correto! Sem suavização, uma única palavra com contagem zero em uma classe anularia o produto das probabilidades condicionais.$t$,
     $t$Resposta correta: Para evitar que uma palavra ausente em uma classe durante o treino zere toda a probabilidade multiplicativa daquela classe. Sem suavização, uma única palavra com contagem zero em uma classe anularia o produto das probabilidades condicionais.$t$),
    (16, $t$nb-alpha-efeito$t$, $t$O que tende a ocorrer ao aumentar muito o valor de alpha no MultinomialNB (por exemplo, de 0.1 para 10.0)?$t$,
     $o$["As probabilidades estimadas ficam mais extremas (próximas de 0 e 1).", "O modelo passa a aceitar valores negativos na matriz de entrada.", "O vocabulário do CountVectorizer é apagado.", "A suavização fica mais forte, empurrando as distribuições de palavras de cada classe para valores mais uniformes."]$o$, 3,
     $t$Um alpha alto dá mais peso à pseudocontagem uniforme do que às contagens reais observadas no treino.$t$,
     $t$Correto! Um alpha alto dá mais peso à pseudocontagem uniforme do que às contagens reais observadas no treino.$t$,
     $t$Resposta correta: A suavização fica mais forte, empurrando as distribuições de palavras de cada classe para valores mais uniformes. Um alpha alto dá mais peso à pseudocontagem uniforme do que às contagens reais observadas no treino.$t$),
    (17, $t$nb-vantagem$t$, $t$Qual característica torna o MultinomialNB um excelente baseline inicial para classificação de textos?$t$,
     $o$["Treina muito rápido em matrizes esparsas de alta dimensão e costuma entregar desempenho competitivo com poucos recursos.", "Sempre supera qualquer outro modelo em bases com frases longas e irônicas.", "Não precisa de textos rotulados para funcionar.", "Captura automaticamente relações sintáticas complexas entre parágrafos."]$o$, 0,
     $t$Simplicidade, velocidade e bom comportamento em representações esparsas fazem do MultinomialNB um ponto de partida padrão.$t$,
     $t$Correto! Simplicidade, velocidade e bom comportamento em representações esparsas fazem do MultinomialNB um ponto de partida padrão.$t$,
     $t$Resposta correta: Treina muito rápido em matrizes esparsas de alta dimensão e costuma entregar desempenho competitivo com poucos recursos. Simplicidade, velocidade e bom comportamento em representações esparsas fazem do MultinomialNB um ponto de partida padrão.$t$),
    (18, $t$nb-entrada-negativa$t$, $t$Por que o MultinomialNB exige entradas não negativas (como contagens ou TF-IDF)?$t$,
     $o$["Porque o Python não armazena números negativos em matrizes.", "Porque sua formulação probabilística interpreta os atributos como frequências ou pesos não negativos de ocorrência de termos.", "Porque a biblioteca scikit-learn não suporta valores decimais.", "Porque textos sobre saúde não contêm polaridade negativa."]$o$, 1,
     $t$O modelo multinomial baseia-se em contagens/pesos não negativos de eventos; valores negativos violam suas premissas matemáticas.$t$,
     $t$Correto! O modelo multinomial baseia-se em contagens/pesos não negativos de eventos; valores negativos violam suas premissas matemáticas.$t$,
     $t$Resposta correta: Porque sua formulação probabilística interpreta os atributos como frequências ou pesos não negativos de ocorrência de termos. O modelo multinomial baseia-se em contagens/pesos não negativos de eventos; valores negativos violam suas premissas matemáticas.$t$),
    (19, $t$nb-palavra-inedita$t$, $t$No teste, surge uma palavra sobre uma nova subvariante que nunca apareceu no treino. Como o Pipeline (TfidfVectorizer + MultinomialNB) a trata?$t$,
     $o$["Interrompe a execução com erro fatal.", "Cria automaticamente uma nova classe para a subvariante.", "O vetorizador ignora o termo fora do vocabulário do treino e o classificador decide com base nos termos conhecidos presentes no texto.", "Atribui peso infinito ao termo desconhecido."]$o$, 2,
     $t$No método transform, termos fora do vocabulário aprendido no treino são descartados; isso também evidencia o limite de vocabulário fixo.$t$,
     $t$Correto! No método transform, termos fora do vocabulário aprendido no treino são descartados; isso também evidencia o limite de vocabulário fixo.$t$,
     $t$Resposta correta: O vetorizador ignora o termo fora do vocabulário do treino e o classificador decide com base nos termos conhecidos presentes no texto. No método transform, termos fora do vocabulário aprendido no treino são descartados; isso também evidencia o limite de vocabulário fixo.$t$),
    (20, $t$lr-natureza$t$, $t$Qual afirmação descreve corretamente a Regressão Logística aplicada à classificação de textos?$t$,
     $o$["É um método de agrupamento não supervisionado equivalente ao k-means.", "É um algoritmo que só prevê valores contínuos sem atribuir classes.", "É um dicionário léxico fixo que não aprende com dados rotulados.", "É um modelo discriminativo linear que aprende pesos para cada atributo (termo/n-grama) e estima probabilidades das classes."]$o$, 3,
     $t$Apesar do nome “regressão”, a Regressão Logística é um classificador probabilístico discriminativo muito usado em PLN.$t$,
     $t$Correto! Apesar do nome “regressão”, a Regressão Logística é um classificador probabilístico discriminativo muito usado em PLN.$t$,
     $t$Resposta correta: É um modelo discriminativo linear que aprende pesos para cada atributo (termo/n-grama) e estima probabilidades das classes. Apesar do nome “regressão”, a Regressão Logística é um classificador probabilístico discriminativo muito usado em PLN.$t$),
    (21, $t$lr-vs-nb$t$, $t$Em textos sobre COVID-19 onde pares de termos aparecem fortemente correlacionados (como “leitos” e “UTI”), qual vantagem a Regressão Logística costuma ter sobre o Naive Bayes?$t$,
     $o$["Por ser discriminativa, ela ajusta pesos conjuntos sem depender da hipótese de independência condicional entre termos.", "Ela não precisa de conjunto de treino rotulado.", "Ela dispensa vetorização de texto.", "Ela ignora completamente a frequência dos termos."]$o$, 0,
     $t$A Regressão Logística compensa correlações entre atributos ao otimizar diretamente os pesos de separação entre as classes.$t$,
     $t$Correto! A Regressão Logística compensa correlações entre atributos ao otimizar diretamente os pesos de separação entre as classes.$t$,
     $t$Resposta correta: Por ser discriminativa, ela ajusta pesos conjuntos sem depender da hipótese de independência condicional entre termos. A Regressão Logística compensa correlações entre atributos ao otimizar diretamente os pesos de separação entre as classes.$t$),
    (22, $t$lr-regularizacao-c$t$, $t$Na classe LogisticRegression do scikit-learn, o que significa reduzir o hiperparâmetro C (por exemplo, de 10.0 para 0.1)?$t$,
     $o$["Diminuir o número de documentos usados no teste.", "Aplicar regularização mais forte, restringindo a magnitude dos coeficientes para reduzir sobreajuste.", "Aumentar o número de classes previstas pelo modelo.", "Desativar o cálculo de probabilidades no predict_proba."]$o$, 1,
     $t$C é o inverso da força de regularização: valores menores de C penalizam mais coeficientes grandes.$t$,
     $t$Correto! C é o inverso da força de regularização: valores menores de C penalizam mais coeficientes grandes.$t$,
     $t$Resposta correta: Aplicar regularização mais forte, restringindo a magnitude dos coeficientes para reduzir sobreajuste. C é o inverso da força de regularização: valores menores de C penalizam mais coeficientes grandes.$t$),
    (23, $t$lr-coef-interpretacao$t$, $t$Ao inspecionar lr.coef_ para a classe “vacinacao”, os termos “dose”, “vacina” e “reforço” apresentam os maiores pesos positivos. O que isso indica?$t$,
     $o$["Que esses termos foram removidos como stopwords.", "Que esses termos são os mais raros do idioma português.", "Que a presença desses termos aumenta o escore linear do modelo a favor da classe “vacinacao”.", "Que o modelo sofreu vazamento de dados."]$o$, 2,
     $t$Os coeficientes lineares oferecem interpretabilidade direta sobre quais atributos mais contribuem para cada decisão.$t$,
     $t$Correto! Os coeficientes lineares oferecem interpretabilidade direta sobre quais atributos mais contribuem para cada decisão.$t$,
     $t$Resposta correta: Que a presença desses termos aumenta o escore linear do modelo a favor da classe “vacinacao”. Os coeficientes lineares oferecem interpretabilidade direta sobre quais atributos mais contribuem para cada decisão.$t$),
    (24, $t$lr-class-weight$t$, $t$Em um problema de triagem com 90% de comunicados rotineiros e 10% de alertas críticos, qual efeito prático tem LogisticRegression(class_weight='balanced')?$t$,
     $o$["Apaga 80% dos comunicados rotineiros do arquivo original.", "Substitui a matriz de confusão pela acurácia.", "Transforma o problema em modelagem de tópicos.", "Ajusta pesos inversamente proporcionais à frequência das classes na função de perda, penalizando mais erros na classe minoritária."]$o$, 3,
     $t$Ponderar a perda ajuda o modelo a não ignorar a classe minoritária em cenários desbalanceados.$t$,
     $t$Correto! Ponderar a perda ajuda o modelo a não ignorar a classe minoritária em cenários desbalanceados.$t$,
     $t$Resposta correta: Ajusta pesos inversamente proporcionais à frequência das classes na função de perda, penalizando mais erros na classe minoritária. Ponderar a perda ajuda o modelo a não ignorar a classe minoritária em cenários desbalanceados.$t$),
    (25, $t$lr-predict-proba$t$, $t$O que retorna o método modelo.predict_proba(X_teste) em uma Regressão Logística multiclasse com 3 categorias?$t$,
     $o$["Uma matriz onde cada linha traz as probabilidades estimadas para as 3 classes, somando 1.", "Apenas o rótulo mais frequente do conjunto de treino.", "A contagem absoluta de palavras de cada documento.", "A lista de stopwords usadas no TfidfVectorizer."]$o$, 0,
     $t$predict_proba fornece as probabilidades estimadas por classe, úteis para inspecionar incerteza ou ajustar limiares de decisão.$t$,
     $t$Correto! predict_proba fornece as probabilidades estimadas por classe, úteis para inspecionar incerteza ou ajustar limiares de decisão.$t$,
     $t$Resposta correta: Uma matriz onde cada linha traz as probabilidades estimadas para as 3 classes, somando 1. predict_proba fornece as probabilidades estimadas por classe, úteis para inspecionar incerteza ou ajustar limiares de decisão.$t$),
    (26, $t$matriz-confusao-estrutura$t$, $t$Em uma matriz de confusão padrão (linhas = rótulo real, colunas = rótulo previsto), o que representam os valores na diagonal principal?$t$,
     $o$["Todos os erros cometidos pelo modelo.", "As classificações corretas (acertos) em cada classe.", "Apenas os falsos negativos do conjunto de teste.", "O número total de tokens do vocabulário."]$o$, 1,
     $t$Na diagonal principal, a classe prevista coincide com a classe real; fora da diagonal estão as confusões entre classes.$t$,
     $t$Correto! Na diagonal principal, a classe prevista coincide com a classe real; fora da diagonal estão as confusões entre classes.$t$,
     $t$Resposta correta: As classificações corretas (acertos) em cada classe. Na diagonal principal, a classe prevista coincide com a classe real; fora da diagonal estão as confusões entre classes.$t$),
    (27, $t$matriz-vp-fp-fn$t$, $t$Na triagem de alertas críticos (classe positiva), o modelo classificou um comunicado rotineiro como alerta crítico. Que tipo de erro é esse?$t$,
     $o$["Verdadeiro Positivo (VP).", "Verdadeiro Negativo (VN).", "Falso Positivo (FP).", "Falso Negativo (FN)."]$o$, 2,
     $t$Prever positivo quando o rótulo real é negativo caracteriza um Falso Positivo (alarme falso).$t$,
     $t$Correto! Prever positivo quando o rótulo real é negativo caracteriza um Falso Positivo (alarme falso).$t$,
     $t$Resposta correta: Falso Positivo (FP). Prever positivo quando o rótulo real é negativo caracteriza um Falso Positivo (alarme falso).$t$),
    (28, $t$matriz-fn-saude$t$, $t$Na mesma triagem de alertas críticos de falta de oxigênio, o modelo classificou um alerta crítico real como rotineiro. Que tipo de erro ocorreu e qual é seu risco?$t$,
     $o$["Falso Positivo: gera excesso de verificações sem gravidade.", "Verdadeiro Positivo: acerto na classe minoritária.", "Verdadeiro Negativo: rejeição correta de ruído.", "Falso Negativo: um alerta crítico deixou de ser detectado, reduzindo o recall da classe prioritária."]$o$, 3,
     $t$Falsos Negativos significam casos reais não recuperados, impacto capturado diretamente pela queda no recall.$t$,
     $t$Correto! Falsos Negativos significam casos reais não recuperados, impacto capturado diretamente pela queda no recall.$t$,
     $t$Resposta correta: Falso Negativo: um alerta crítico deixou de ser detectado, reduzindo o recall da classe prioritária. Falsos Negativos significam casos reais não recuperados, impacto capturado diretamente pela queda no recall.$t$),
    (29, $t$calc-precisao-m6$t$, $t$Para a classe “vacinacao”, a matriz de confusão registrou VP = 18, FP = 2 e FN = 6. Qual é a precisão dessa classe?$t$,
     $o$["0,90", "0,75", "0,82", "0,20"]$o$, 0,
     $t$Precisão = VP / (VP + FP) = 18 / (18 + 2) = 18 / 20 = 0,90.$t$,
     $t$Correto! Precisão = VP / (VP + FP) = 18 / (18 + 2) = 18 / 20 = 0,90.$t$,
     $t$Resposta correta: 0,90. Precisão = VP / (VP + FP) = 18 / (18 + 2) = 18 / 20 = 0,90.$t$),
    (30, $t$calc-recall-m6$t$, $t$Com os mesmos valores da classe “vacinacao” (VP = 18, FP = 2 e FN = 6), qual é o recall (revocação)?$t$,
     $o$["0,90", "0,75", "0,82", "0,33"]$o$, 1,
     $t$Recall = VP / (VP + FN) = 18 / (18 + 6) = 18 / 24 = 0,75.$t$,
     $t$Correto! Recall = VP / (VP + FN) = 18 / (18 + 6) = 18 / 24 = 0,75.$t$,
     $t$Resposta correta: 0,75. Recall = VP / (VP + FN) = 18 / (18 + 6) = 18 / 24 = 0,75.$t$),
    (31, $t$calc-f1-m6$t$, $t$Ainda para a classe “vacinacao” (precisão = 0,90 e recall = 0,75), qual é aproximadamente o F1?$t$,
     $o$["0,83 (média aritmética)", "0,68 (produto das métricas)", "0,82 (média harmônica: 2 · 0,90 · 0,75 / (0,90 + 0,75))", "0,90 (maior valor entre os dois)"]$o$, 2,
     $t$F1 = 2 · 0,90 · 0,75 / (0,90 + 0,75) = 1,35 / 1,65 ≈ 0,818 (≈ 0,82).$t$,
     $t$Correto! F1 = 2 · 0,90 · 0,75 / (0,90 + 0,75) = 1,35 / 1,65 ≈ 0,818 (≈ 0,82).$t$,
     $t$Resposta correta: 0,82 (média harmônica: 2 · 0,90 · 0,75 / (0,90 + 0,75)). F1 = 2 · 0,90 · 0,75 / (0,90 + 0,75) = 1,35 / 1,65 ≈ 0,818 (≈ 0,82).$t$),
    (32, $t$paradoxo-acuracia$t$, $t$Em uma base de teste com 95 comunicados rotineiros e 5 alertas críticos, um classificador trivial prevê “rotineiro” para todos os 100 textos. Quais são a acurácia e o F1 da classe “alerta_critico”?$t$,
     $o$["Acurácia = 0,05 e F1 = 0,95.", "Acurácia = 0,50 e F1 = 0,50.", "Acurácia = 0,95 e F1 = 0,95.", "Acurácia = 0,95 e F1 = 0,00 (pois VP = 0 para alertas críticos)."]$o$, 3,
     $t$A acurácia alta (95%) esconde falha completa na classe minoritária (VP = 0 -> precisão = 0, recall = 0, F1 = 0).$t$,
     $t$Correto! A acurácia alta (95%) esconde falha completa na classe minoritária (VP = 0 -> precisão = 0, recall = 0, F1 = 0).$t$,
     $t$Resposta correta: Acurácia = 0,95 e F1 = 0,00 (pois VP = 0 para alertas críticos). A acurácia alta (95%) esconde falha completa na classe minoritária (VP = 0 -> precisão = 0, recall = 0, F1 = 0).$t$),
    (33, $t$macro-vs-weighted$t$, $t$Em um problema multiclasse desbalanceado, qual é a diferença entre Macro-F1 e Weighted-F1?$t$,
     $o$["Macro-F1 dá o mesmo peso a todas as classes (evidenciando falhas em classes raras); Weighted-F1 pondera cada classe pela sua quantidade de exemplos.", "Macro-F1 ignora falsos positivos; Weighted-F1 ignora falsos negativos.", "Weighted-F1 só pode ser usado com Naive Bayes.", "Ambos produzem sempre exatamente o mesmo valor numérico."]$o$, 0,
     $t$Macro-F1 trata igualmente classes pequenas e grandes, sendo crucial quando classes minoritárias têm alta relevância prática.$t$,
     $t$Correto! Macro-F1 trata igualmente classes pequenas e grandes, sendo crucial quando classes minoritárias têm alta relevância prática.$t$,
     $t$Resposta correta: Macro-F1 dá o mesmo peso a todas as classes (evidenciando falhas em classes raras); Weighted-F1 pondera cada classe pela sua quantidade de exemplos. Macro-F1 trata igualmente classes pequenas e grandes, sendo crucial quando classes minoritárias têm alta relevância prática.$t$),
    (34, $t$tradeoff-precisao-recall$t$, $t$Em uma triagem automática de alertas de falta de leitos de UTI em que deixar passar um alerta real é muito grave (e uma equipe revisa os alertas sinalizados), qual métrica da classe crítica merece prioridade especial?$t$,
     $o$["Apenas a acurácia global.", "Recall elevado na classe crítica (com monitoramento da precisão para manter a revisão viável).", "Precisão igual a 1,00 mesmo com recall próximo de 0,10.", "Contagem total de tokens sem stopwords."]$o$, 1,
     $t$Quando falsos negativos têm alto custo e há triagem humana subsequente, prioriza-se alto recall acompanhado de precisão aceitável.$t$,
     $t$Correto! Quando falsos negativos têm alto custo e há triagem humana subsequente, prioriza-se alto recall acompanhado de precisão aceitável.$t$,
     $t$Resposta correta: Recall elevado na classe crítica (com monitoramento da precisão para manter a revisão viável). Quando falsos negativos têm alto custo e há triagem humana subsequente, prioriza-se alto recall acompanhado de precisão aceitável.$t$),
    (35, $t$interpretacao-confusao-multiclasse$t$, $t$Na matriz de confusão de 3 classes, 7 de 10 textos de “medidas_sanitarias” foram previstos como “capacidade_hospitalar”, enquanto “vacinacao” teve F1 = 0,95. Qual ação é mais indicada?$t$,
     $o$["Declarar o modelo pronto porque “vacinacao” teve F1 alto.", "Excluir a classe “medidas_sanitarias” do teste para melhorar a média.", "Analisar os 7 textos confundidos para descobrir sobreposição lexical (ex.: menções a “hospital” em regras de máscara) e melhorar atributos ou exemplos de treino.", "Treinar o modelo também sobre o conjunto de teste."]$o$, 2,
     $t$A matriz de confusão aponta exatamente o par de classes problemático, orientando a análise qualitativa de erros.$t$,
     $t$Correto! A matriz de confusão aponta exatamente o par de classes problemático, orientando a análise qualitativa de erros.$t$,
     $t$Resposta correta: Analisar os 7 textos confundidos para descobrir sobreposição lexical (ex.: menções a “hospital” em regras de máscara) e melhorar atributos ou exemplos de treino. A matriz de confusão aponta exatamente o par de classes problemático, orientando a análise qualitativa de erros.$t$),
    (36, $t$kfold-estratificado$t$, $t$Por que usar StratifiedKFold (validação cruzada estratificada) ao comparar Naive Bayes e Regressão Logística em um corpus pequeno ou médio?$t$,
     $o$["Porque elimina a necessidade de usar Pipeline.", "Porque treina o modelo apenas uma vez sem dividir os dados.", "Porque substitui todos os rótulos humanos por rótulos automáticos.", "Porque avalia o modelo em múltiplas divisões mantendo a proporção das classes, oferecendo média e desvio-padrão mais confiáveis que um único split."]$o$, 3,
     $t$Múltiplos folds estratificados reduzem a variância da estimativa de desempenho causada pela sorte de uma única divisão.$t$,
     $t$Correto! Múltiplos folds estratificados reduzem a variância da estimativa de desempenho causada pela sorte de uma única divisão.$t$,
     $t$Resposta correta: Porque avalia o modelo em múltiplas divisões mantendo a proporção das classes, oferecendo média e desvio-padrão mais confiáveis que um único split. Múltiplos folds estratificados reduzem a variância da estimativa de desempenho causada pela sorte de uma única divisão.$t$),
    (37, $t$generalizacao-temporal$t$, $t$Um classificador de notícias de COVID-19 treinado com textos de 2020 é colocado em produção em 2022 sem reavaliação. Qual risco existe?$t$,
     $o$["Queda de desempenho por mudança de vocabulário e temas (ex.: novas variantes e doses de reforço ausentes no treino original).", "Aumento garantido de F1 por acúmulo de tempo.", "O MultinomialNB atualiza seus coeficientes automaticamente sem novos rótulos.", "Nenhum risco, desde que o idioma continue sendo português."]$o$, 0,
     $t$Mudança temporal no vocabulário e na distribuição dos assuntos degrada modelos supervisionados se não houver monitoramento e retreinamento.$t$,
     $t$Correto! Mudança temporal no vocabulário e na distribuição dos assuntos degrada modelos supervisionados se não houver monitoramento e retreinamento.$t$,
     $t$Resposta correta: Queda de desempenho por mudança de vocabulário e temas (ex.: novas variantes e doses de reforço ausentes no treino original). Mudança temporal no vocabulário e na distribuição dos assuntos degrada modelos supervisionados se não houver monitoramento e retreinamento.$t$),
    (38, $t$transformers-contexto$t$, $t$Quando faz sentido considerar modelos baseados em Transformers em vez de ficar apenas em Naive Bayes ou Regressão Logística?$t$,
     $o$["Sempre que o corpus tiver menos de 10 frases e nenhum recurso computacional.", "Quando o problema envolve nuances contextuais complexas, há mais dados rotulados e capacidade computacional, mantendo o mesmo rigor de divisão e métricas.", "Quando se deseja evitar qualquer cálculo de matriz de confusão.", "Porque Transformers dispensam separação entre treino e teste."]$o$, 1,
     $t$Baselines lineares são rápidos e interpretáveis; Transformers agregam contexto profundo em cenários com mais dados/custo, sob a mesma disciplina metodológica.$t$,
     $t$Correto! Baselines lineares são rápidos e interpretáveis; Transformers agregam contexto profundo em cenários com mais dados/custo, sob a mesma disciplina metodológica.$t$,
     $t$Resposta correta: Quando o problema envolve nuances contextuais complexas, há mais dados rotulados e capacidade computacional, mantendo o mesmo rigor de divisão e métricas. Baselines lineares são rápidos e interpretáveis; Transformers agregam contexto profundo em cenários com mais dados/custo, sob a mesma disciplina metodológica.$t$),
    (39, $t$erro-sobreajuste$t$, $t$Um classificador obteve Macro-F1 = 0,99 no conjunto de treino e Macro-F1 = 0,58 no conjunto de teste. O que esse contraste indica?$t$,
     $o$["Subajuste (underfitting): o modelo não conseguiu aprender os padrões do treino.", "Equilíbrio ideal entre viés e variância.", "Sobreajuste (overfitting): o modelo memorizou particularidades do treino e generalizou mal para textos inéditos.", "Que a acurácia no teste deve ser igual a 0,99."]$o$, 2,
     $t$Grande lacuna entre desempenho muito alto no treino e desempenho bem inferior no teste caracteriza overfitting.$t$,
     $t$Correto! Grande lacuna entre desempenho muito alto no treino e desempenho bem inferior no teste caracteriza overfitting.$t$,
     $t$Resposta correta: Sobreajuste (overfitting): o modelo memorizou particularidades do treino e generalizou mal para textos inéditos. Grande lacuna entre desempenho muito alto no treino e desempenho bem inferior no teste caracteriza overfitting.$t$),
    (40, $t$relato-classificacao$t$, $t$Qual resumo de experimento de classificação automática segue boas práticas técnicas?$t$,
     $o$["“Obtivemos 93% de acurácia no corpus completo antes de dividir treino e teste.”", "“A Regressão Logística é sempre superior ao Naive Bayes, portanto não medimos o baseline.”", "“Removemos as frases que o modelo errou para estabilizar o F1 em 0,95.”", "“Após deduplicação, comparamos MultinomialNB e LogisticRegression em Pipeline com validação cruzada estratificada (5 folds) e teste reservado, relatando matriz de confusão, precisão, recall, F1 por classe e Macro-F1.”"]$o$, 3,
     $t$Boas práticas combinam deduplicação pré-split, prevenção de vazamento via Pipeline, comparação de baselines e métricas completas por classe.$t$,
     $t$Correto! Boas práticas combinam deduplicação pré-split, prevenção de vazamento via Pipeline, comparação de baselines e métricas completas por classe.$t$,
     $t$Resposta correta: “Após deduplicação, comparamos MultinomialNB e LogisticRegression em Pipeline com validação cruzada estratificada (5 folds) e teste reservado, relatando matriz de confusão, precisão, recall, F1 por classe e Macro-F1.”. Boas práticas combinam deduplicação pré-split, prevenção de vazamento via Pipeline, comparação de baselines e métricas completas por classe.$t$)
)
INSERT INTO questions (quiz_id, question_slug, order_index, statement, options_json, correct_option, explanation, feedback_correct, feedback_incorrect)
SELECT qz.id, s.question_slug, s.order_index, s.statement, s.options_json, s.correct_option,
       s.explanation, s.feedback_correct, s.feedback_incorrect
FROM question_seed s
JOIN quizzes qz ON qz.slug = $t$classificacao-automatica-textos-final$t$
ON CONFLICT (quiz_id, question_slug) DO UPDATE SET
    statement = EXCLUDED.statement,
    options_json = EXCLUDED.options_json,
    correct_option = EXCLUDED.correct_option,
    explanation = EXCLUDED.explanation,
    feedback_correct = EXCLUDED.feedback_correct,
    feedback_incorrect = EXCLUDED.feedback_incorrect;
