CREATE TABLE lesson_sections (
    id BIGSERIAL PRIMARY KEY,
    lesson_id BIGINT NOT NULL REFERENCES lessons(id) ON DELETE CASCADE,
    order_index INT NOT NULL CHECK (order_index > 0),
    title VARCHAR(200) NOT NULL,
    content_md TEXT NOT NULL DEFAULT '',
    python_code TEXT NOT NULL DEFAULT '',
    exercise_md TEXT NOT NULL DEFAULT '',
    UNIQUE (lesson_id, order_index)
);

ALTER TABLE quizzes
    ADD COLUMN lesson_id BIGINT REFERENCES lessons(id) ON DELETE CASCADE,
    ADD COLUMN xp_reward INT NOT NULL DEFAULT 50 CHECK (xp_reward >= 0);

CREATE UNIQUE INDEX uq_quizzes_lesson_id ON quizzes (lesson_id) WHERE lesson_id IS NOT NULL;

ALTER TABLE questions
    ADD COLUMN question_slug VARCHAR(120),
    ADD COLUMN order_index INT NOT NULL DEFAULT 1,
    ADD COLUMN feedback_correct TEXT NOT NULL DEFAULT '',
    ADD COLUMN feedback_incorrect TEXT NOT NULL DEFAULT '';

UPDATE questions SET question_slug = 'question-' || id::TEXT WHERE question_slug IS NULL;
ALTER TABLE questions ALTER COLUMN question_slug SET NOT NULL;
CREATE UNIQUE INDEX uq_questions_quiz_slug ON questions (quiz_id, question_slug);
WITH ranked AS (
    SELECT id, ROW_NUMBER() OVER (PARTITION BY quiz_id ORDER BY id) AS position
    FROM questions
)
UPDATE questions q SET order_index = ranked.position FROM ranked WHERE q.id = ranked.id;
CREATE UNIQUE INDEX uq_questions_quiz_order ON questions (quiz_id, order_index);

ALTER TABLE quiz_attempts ADD COLUMN passed BOOLEAN NOT NULL DEFAULT FALSE;
UPDATE quiz_attempts a
SET passed = a.score >= q.min_score
FROM quizzes q
WHERE q.id = a.quiz_id;

UPDATE quizzes q
SET lesson_id = l.id
FROM lessons l
WHERE q.slug = 'intro-mining-check'
  AND l.module_id = q.module_id
  AND l.slug = 'conceitos-iniciais';

UPDATE lessons
SET objectives = 'Definir mineração de texto, diferenciar dados estruturados e não estruturados e descrever as etapas de um fluxo de análise textual.',
    concept_md = 'Mineração de texto é o processo de transformar documentos em linguagem natural em evidências analisáveis. Diferentemente de uma tabela com colunas bem definidas, uma notícia ou postagem pode variar em tamanho, vocabulário e estrutura. O resultado depende do corpus, das decisões de pré-processamento e da pergunta de pesquisa.',
    algorithm_md = 'Fluxo de trabalho: (1) formular a pergunta; (2) coletar e documentar fontes; (3) validar e preparar os textos; (4) representar os documentos; (5) aplicar uma análise; (6) avaliar e interpretar os resultados no contexto. As etapas podem ser revistas quando a avaliação revelar problemas.',
    covid_example_md = 'Para estudar como comunicados públicos trataram a vacinação contra COVID-19, reúna textos com fonte e data, remova duplicatas, tokenize o conteúdo e compare termos por período. A frequência de uma palavra descreve o corpus coletado; por si só, não comprova uma relação causal nem representa toda a população.',
    interpretation_md = 'Uma contagem de termos é descritiva e sensível ao tamanho e à composição do corpus. Registre período, critérios de inclusão, idioma e limitações antes de comparar fontes ou períodos.',
    references_md = 'Manning, Raghavan e Schütze (2008), Introduction to Information Retrieval; Jurafsky e Martin, Speech and Language Processing, capítulos introdutórios; documentação do corpus e das fontes consultadas.'
WHERE slug = 'conceitos-iniciais';

UPDATE lessons
SET objectives = 'Tokenizar textos em português, aplicar normalização com critério e explicar a diferença entre stemming e lematização.',
    concept_md = 'Tokenização divide um texto em unidades, como palavras ou sentenças. Normalização pode uniformizar caixa, espaços e sinais, mas toda transformação deve preservar informação relevante para a tarefa. Stopwords são palavras frequentes que podem ter baixo valor discriminativo em alguns contextos; não devem ser removidas automaticamente, pois negações como “não” alteram o sentido.',
    algorithm_md = 'Inspecione o texto original; normalize apenas o necessário; tokenize; avalie uma lista de stopwords específica para a tarefa; compare a saída com exemplos manuais. Stemming reduz palavras por regras de corte e pode gerar radicais não lexicais. Lematização usa informação linguística para obter o lema e costuma depender de um modelo de idioma.',
    covid_example_md = 'Em “A vacinação não reduziu todos os riscos”, remover “não” pode inverter a interpretação. Em textos de COVID-19, termos como “caso”, “positivo” e “teste” também dependem do contexto, então a lista de stopwords deve ser revisada.',
    interpretation_md = 'Compare a saída antes e depois do pré-processamento. Documente as regras e mantenha uma cópia do texto original para auditoria.',
    references_md = 'Bird, Klein e Loper (2009), Natural Language Processing with Python; documentação do NLTK sobre tokenização e stemming; documentação do spaCy sobre lematização.'
WHERE slug = 'tokenizacao-stopwords';

INSERT INTO lessons (module_id, order_index, slug, title, objectives, concept_md, algorithm_md, covid_example_md, interpretation_md, references_md, published)
SELECT m.id, 1, 'limpeza-e-qualidade', 'Limpeza e qualidade de dados textuais',
       'Identificar ruídos, normalizar dados com rastreabilidade, remover duplicatas e reconhecer riscos de privacidade e viés.',
       'A limpeza transforma entradas inconsistentes em uma coleção adequada à análise. Ela não deve apagar conteúdo sem justificativa: URLs, números, hashtags, acentos e pontuação podem ser sinal útil dependendo da pergunta.',
       'Valide codificação e campos obrigatórios; remova espaços e duplicatas exatas; marque registros suspeitos; aplique regras explícitas; compare amostras antes e depois; registre exclusões e limitações.',
       'Em um conjunto de comunicados sobre COVID-19, duplicatas republicadas podem inflar frequências. Datas, fonte e identificador do documento ajudam a detectar republicações e a separar textos por período.',
       'A deduplicação exata não encontra paráfrases. Não publique dados pessoais desnecessários e avalie se as fontes cobrem grupos e períodos de forma equilibrada.',
       'Jurafsky e Martin, Speech and Language Processing; documentação do pandas sobre limpeza e duplicatas; princípios de minimização de dados e documentação de datasets.', TRUE
FROM modules m WHERE m.slug = 'preparacao-limpeza'
ON CONFLICT (module_id, slug) DO UPDATE SET
    title = EXCLUDED.title,
    objectives = EXCLUDED.objectives,
    concept_md = EXCLUDED.concept_md,
    algorithm_md = EXCLUDED.algorithm_md,
    covid_example_md = EXCLUDED.covid_example_md,
    interpretation_md = EXCLUDED.interpretation_md,
    references_md = EXCLUDED.references_md,
    published = EXCLUDED.published;

WITH section_seed(lesson_slug, order_index, title, content_md, python_code, exercise_md) AS (
    VALUES
    ('conceitos-iniciais', 1, 'O que a mineração de texto faz',
     'Documentos são dados não estruturados: não há garantia de que cada texto tenha os mesmos campos ou comprimento. A mineração de texto combina preparação, representação e análise para responder a uma pergunta específica. Ela encontra padrões no material observado, não “entende” automaticamente a realidade descrita.', '',
     'Escolha uma pergunta que possa ser investigada em manchetes sobre COVID-19. Indique qual seria a unidade de análise e duas limitações do conjunto.'),
    ('conceitos-iniciais', 2, 'Do corpus à evidência',
     'Um corpus é uma coleção de documentos selecionados segundo critérios documentados. A seleção, o período e as fontes afetam o que pode ser concluído. A representação por contagens de palavras é simples e interpretável, mas não capta sozinha ordem, ironia ou contexto.', '',
     'Explique por que comparar 100 textos de um mês com 1.000 de outro usando contagens brutas pode induzir a erro. Como a frequência relativa ajuda?'),
    ('conceitos-iniciais', 3, 'Exemplo Python: contar termos',
     'O exemplo abaixo usa apenas a biblioteca padrão. Ele normaliza para minúsculas, extrai palavras e conta ocorrências. Em uma análise real, a expressão regular e a preservação de acentos devem ser ajustadas à pergunta.',
     $py$import re
from collections import Counter

documentos = [
    "Vacinação reduz casos graves de COVID-19.",
    "Casos graves exigem atenção à saúde pública.",
]

tokens = []
for texto in documentos:
tokens.extend(re.findall(r"[^\W\d_]+", texto.lower()))

print(Counter(tokens).most_common())$py$,
     'Altere os textos e calcule a frequência relativa de “casos” dividindo sua contagem pelo total de tokens. Compare o resultado em corpus de tamanhos diferentes.'),
    ('tokenizacao-stopwords', 1, 'Tokenização',
     'Tokenizar é segmentar um documento em palavras, sentenças ou outra unidade. A escolha depende da tarefa: para contar vocabulário, tokens de palavras podem ser suficientes; para analisar negação, a sequência e o contexto devem ser preservados.', '',
     'Tokenize manualmente “Não vacine antes de consultar a equipe de saúde” e conte quantos tokens resultam. O que muda se a pontuação for mantida como token?'),
    ('tokenizacao-stopwords', 2, 'Normalização e stopwords',
     'Normalização pode unificar caixa e espaços. Acentos não devem ser removidos sem uma razão, pois podem distinguir formas e afetar nomes. Stopwords variam por domínio e objetivo. Em classificação de sentimento, remover “não” é especialmente arriscado.', '',
     'Considere “o teste não foi positivo”. Crie uma lista de duas palavras que poderiam ser removidas em uma tarefa de busca, mas que exigem cuidado para análise de sentimento.'),
    ('tokenizacao-stopwords', 3, 'Exemplo Python: tokens com critério',
     'O código preserva acentos e a palavra “não”, remove apenas pontuação do token e demonstra uma lista pequena e explícita de stopwords. A lista é ilustrativa e deve ser validada para cada estudo.',
     $py$import re

texto = "O teste NÃO foi positivo; a vacinação foi iniciada."
stopwords = {"o", "a", "foi"}
tokens = re.findall(r"[^\W\d_]+", texto.lower())
tokens_filtrados = [t for t in tokens if t not in stopwords]

print(tokens)
print(tokens_filtrados)  # “não” é mantido para preservar a negação$py$,
     'Inclua “não” na lista e compare a saída. Em uma frase de sentimento, explique por que essa remoção altera a informação.'),
    ('limpeza-e-qualidade', 1, 'Ruídos e regras explícitas',
     'Espaços extras, campos vazios e marcação HTML podem ser ruído; números, links e hashtags podem ser evidência. Defina as regras a partir da pergunta e preserve o dado original para que as transformações possam ser auditadas.', '',
     'Para monitorar termos em comunicados de saúde, decida se URLs, datas, números e hashtags devem ser removidos, mantidos ou convertidos em marcadores. Justifique cada decisão.'),
    ('limpeza-e-qualidade', 2, 'Duplicatas, cobertura e privacidade',
     'Duplicatas exatas podem super-representar um texto. Deduplicar por conteúdo normalizado ajuda, mas textos semelhantes ainda podem ser republicações. Registre a regra usada. Remova ou anonimize dados pessoais que não sejam necessários e avalie quais fontes ficaram de fora.', '',
     'Se a mesma nota oficial aparece em três portais, como você evitaria contar a mensagem três vezes? Cite uma limitação da deduplicação por igualdade exata.'),
    ('limpeza-e-qualidade', 3, 'Exemplo Python: limpar e deduplicar',
     'A função abaixo reduz espaços e remove duplicatas exatas após a normalização. O texto original é preservado em outra lista; essa rotina não remove URLs nem conteúdo potencialmente útil.',
     $py$import re

documentos = [
    "  Vacinação amplia a proteção. ",
    "Vacinação   amplia a proteção.",
    "Novo boletim sobre casos."
]

def normalizar(texto):
    return re.sub(r"\s+", " ", texto).strip()

unicos = list(dict.fromkeys(normalizar(t) for t in documentos))
print(f"{len(documentos)} documentos; {len(unicos)} após deduplicação")
print(unicos)$py$,
     'Adicione uma cópia exata e uma paráfrase do primeiro documento. Observe qual é removida. Proponha um procedimento para revisar paráfrases sem excluir conteúdo automaticamente.')
)
INSERT INTO lesson_sections (lesson_id, order_index, title, content_md, python_code, exercise_md)
SELECT l.id, s.order_index, s.title, s.content_md, s.python_code, s.exercise_md
FROM section_seed s
JOIN lessons l ON l.slug = s.lesson_slug
ON CONFLICT (lesson_id, order_index) DO UPDATE SET
    title = EXCLUDED.title,
    content_md = EXCLUDED.content_md,
    python_code = EXCLUDED.python_code,
    exercise_md = EXCLUDED.exercise_md;

INSERT INTO quizzes (module_id, lesson_id, slug, title, min_score, xp_reward)
SELECT l.module_id, l.id, 'fundamentos-pln-final', 'Quiz final: fundamentos de PLN', 70, 50
FROM lessons l WHERE l.slug = 'tokenizacao-stopwords'
ON CONFLICT (slug) DO UPDATE SET lesson_id = EXCLUDED.lesson_id, min_score = EXCLUDED.min_score, xp_reward = EXCLUDED.xp_reward;

INSERT INTO quizzes (module_id, lesson_id, slug, title, min_score, xp_reward)
SELECT l.module_id, l.id, 'limpeza-textual-final', 'Quiz final: limpeza e qualidade textual', 70, 50
FROM lessons l WHERE l.slug = 'limpeza-e-qualidade'
ON CONFLICT (slug) DO UPDATE SET lesson_id = EXCLUDED.lesson_id, min_score = EXCLUDED.min_score, xp_reward = EXCLUDED.xp_reward;

UPDATE quizzes SET min_score = 70, xp_reward = 50 WHERE slug = 'intro-mining-check';

WITH question_seed(quiz_slug, question_slug, statement, options_json, correct_option, feedback_correct, feedback_incorrect) AS (
    VALUES
    ('intro-mining-check', 'pipeline', 'Qual sequência descreve melhor um fluxo de mineração de texto?',
     '["Modelar antes de coletar e descartar o corpus depois.","Definir pergunta, coletar e preparar documentos, representar, analisar e avaliar.","Remover todos os números e executar qualquer algoritmo.","Contar palavras sem registrar fontes ou período."]'::jsonb, 1,
     'A sequência parte de uma pergunta e inclui preparação, representação e avaliação.', 'O fluxo começa com uma pergunta e documenta a coleta, preparação, representação e avaliação.'),
    ('intro-mining-check', 'counts', 'Uma contagem maior de um termo em um mês prova que a população usou mais esse termo?',
     '["Sim, contagens são sempre representativas da população.","Não. O tamanho e a composição do corpus também afetam a contagem.","Sim, desde que os textos estejam em português.","Não, pois textos nunca podem ser contados."]'::jsonb, 1,
     'Correto: a contagem descreve o corpus; tamanho, seleção e fontes precisam ser considerados.', 'Uma contagem bruta descreve apenas os documentos coletados e varia com o tamanho e a seleção do corpus.'),
    ('intro-mining-check', 'relative-frequency', 'Para comparar a presença de um termo em dois corpora de tamanhos diferentes, qual medida ajuda a controlar a diferença de volume?',
     '["A contagem absoluta, sem considerar o total de tokens.","A frequência relativa, dividindo a contagem pelo total de tokens ou documentos definido.","O número de fontes sem contar os textos.","A média do tamanho dos títulos."]'::jsonb, 1,
     'A frequência relativa relaciona a ocorrência a um total definido e facilita comparações de volume diferente.', 'A frequência relativa usa um denominador explícito; escolha tokens ou documentos conforme a análise.'),
    ('fundamentos-pln-final', 'token', 'Qual é a finalidade da tokenização?',
     '["Separar um texto em unidades como palavras ou sentenças.","Traduzir automaticamente o texto.","Determinar se uma afirmação é verdadeira.","Eliminar todo o contexto linguístico."]'::jsonb, 0,
     'Tokenização segmenta o texto em unidades para etapas posteriores.', 'Tokenizar é segmentar o texto em unidades; não é tradução nem verificação de fatos.'),
    ('fundamentos-pln-final', 'negation', 'Por que remover “não” pode prejudicar uma análise de sentimento?',
     '["Porque remover a palavra não sempre é um erro de digitação.","Porque a negação pode inverter ou modificar o sentido da frase.","Porque stopwords não podem ser usadas em português.","Porque tokens não têm ordem."]'::jsonb, 1,
     'A negação altera o sentido; a lista de stopwords deve respeitar a tarefa.', 'A palavra “não” pode inverter o sentido e não deve ser removida sem avaliação da tarefa.'),
    ('fundamentos-pln-final', 'stemming', 'Qual afirmação diferencia corretamente stemming de lematização?',
     '["Stemming usa necessariamente um dicionário; lematização apenas corta sufixos.","Stemming aplica regras de redução que podem gerar radicais; lematização busca o lema linguístico.","São sinônimos perfeitos em qualquer ferramenta.","Ambos traduzem palavras para outro idioma."]'::jsonb, 1,
     'Stemming reduz por regras; lematização considera a forma lexical e pode usar análise linguística.', 'Stemming pode cortar terminações sem produzir uma palavra; lematização procura o lema.'),
    ('fundamentos-pln-final', 'accent', 'Como tratar acentos na normalização em português?',
     '["Remover sempre, sem avaliar a tarefa.","Preservar por padrão e remover somente se houver justificativa e avaliação.","Converter todos em números.","Eliminar as palavras acentuadas."]'::jsonb, 1,
     'Preservar acentos evita perda de informação; qualquer remoção deve ser justificada.', 'A remoção de acentos pode perder distinções. Preserve-os, salvo justificativa avaliada.'),
    ('limpeza-textual-final', 'duplicate', 'Qual é um efeito possível de duplicatas em um corpus?',
     '["Elas podem inflar artificialmente a frequência de um conteúdo.","Elas sempre melhoram a representatividade.","Elas transformam texto em dado estruturado.","Elas eliminam todo viés de seleção."]'::jsonb, 0,
     'Duplicatas repetem evidência e podem distorcer contagens e modelos.', 'Textos repetidos podem dar peso excessivo a uma mensagem e distorcer resultados.'),
    ('limpeza-textual-final', 'trace', 'Por que registrar as regras de limpeza?',
     '["Para tornar as decisões auditáveis e reproduzíveis.","Para impedir que os dados sejam revisados.","Para garantir que todo resultado seja causal.","Para dispensar a inspeção dos textos."]'::jsonb, 0,
     'A documentação permite entender e reproduzir as transformações.', 'Documentar regras ajuda a auditar e reproduzir a preparação dos dados.'),
    ('limpeza-textual-final', 'privacy', 'Qual prática é adequada ao lidar com dados pessoais em textos?',
     '["Publicar todos os identificadores para facilitar a conferência.","Coletar apenas o necessário e remover ou proteger dados pessoais não necessários.","Ignorar privacidade se o texto estiver online.","Enviar os dados para qualquer serviço externo."]'::jsonb, 1,
     'Minimize dados e proteja identificadores que não são necessários à análise.', 'Dados disponíveis publicamente ainda exigem avaliação de necessidade e proteção.'),
    ('limpeza-textual-final', 'dedup', 'O que a deduplicação por igualdade exata pode deixar passar?',
     '["Cópias byte a byte idênticas.","Paráfrases e republicações com pequenas diferenças.","Qualquer documento com espaço extra.","Textos sem caracteres especiais."]'::jsonb, 1,
     'Paráfrases podem ser semelhantes sem serem idênticas; revise-as com cuidado.', 'A igualdade exata não identifica necessariamente textos reescritos ou alterados.')
), ranked_seed AS (
    SELECT s.*, q.id AS quiz_id,
           COALESCE((SELECT MAX(x.order_index) FROM questions x WHERE x.quiz_id = q.id), 0) +
               ROW_NUMBER() OVER (PARTITION BY q.id ORDER BY s.question_slug) AS order_index
    FROM question_seed s
    JOIN quizzes q ON q.slug = s.quiz_slug
)
INSERT INTO questions (quiz_id, question_slug, order_index, statement, options_json, correct_option, explanation, feedback_correct, feedback_incorrect)
SELECT s.quiz_id, s.question_slug, s.order_index, s.statement, s.options_json::TEXT, s.correct_option,
       s.feedback_correct, s.feedback_correct, s.feedback_incorrect
FROM ranked_seed s
ON CONFLICT (quiz_id, question_slug) DO UPDATE SET
    statement = EXCLUDED.statement,
    options_json = EXCLUDED.options_json,
    correct_option = EXCLUDED.correct_option,
    explanation = EXCLUDED.explanation,
    feedback_correct = EXCLUDED.feedback_correct,
    feedback_incorrect = EXCLUDED.feedback_incorrect;

UPDATE questions
SET feedback_correct = COALESCE(NULLIF(feedback_correct, ''), explanation),
    feedback_incorrect = COALESCE(NULLIF(feedback_incorrect, ''), explanation)
WHERE feedback_correct = '' OR feedback_incorrect = '';

CREATE INDEX idx_lesson_sections_order ON lesson_sections (lesson_id, order_index);
CREATE INDEX idx_quiz_attempts_user_quiz_recent ON quiz_attempts (user_id, quiz_id, completed_at DESC);
