ALTER TABLE users
    ADD COLUMN xp INT NOT NULL DEFAULT 0,
    ADD COLUMN level INT NOT NULL DEFAULT 1,
    ADD COLUMN ranking_opt_out BOOLEAN NOT NULL DEFAULT FALSE;

INSERT INTO modules (order_index, slug, title, description, published) VALUES
(1, 'introducao-mineracao-texto', 'Módulo 1 — Introdução à Mineração de Texto', 'Dados não estruturados, etapas do processo e aplicações na pandemia.', TRUE),
(2, 'fundamentos-pln', 'Módulo 2 — Fundamentos de Linguagem Natural', 'Tokenização, normalização, stopwords, stemming e lematização em pt-BR.', TRUE),
(3, 'preparacao-limpeza', 'Módulo 3 — Preparação e Limpeza de Dados Textuais', 'Remoção de ruídos, duplicatas, padronização e ética/privacidade.', TRUE),
(4, 'frequencia-representacao', 'Módulo 4 — Frequência de Termos e Representação', 'N-gramas, Bag of Words, TF-IDF, similaridade do cosseno e embeddings.', TRUE),
(5, 'analise-sentimentos', 'Módulo 5 — Análise de Sentimentos', 'Léxicos, modelos supervisionados e limitações em ironia e negação.', TRUE)
ON CONFLICT (slug) DO NOTHING;

INSERT INTO lessons (module_id, order_index, slug, title, objectives, concept_md, algorithm_md, covid_example_md, interpretation_md, references_md, published)
SELECT m.id, 1, 'conceitos-iniciais', 'O que é Mineração de Texto?',
       'Compreender a diferença entre dados estruturados e textos não estruturados.',
       'A mineração de texto extrai padrões e conhecimento útil a partir de documentos em linguagem natural.',
       'Etapas: Coleta -> Pré-processamento -> Representação -> Modelagem -> Avaliação.',
       'Análise de títulos de notícias sobre COVID-19 entre 2020 e 2023.',
       'Resultados dependem da qualidade e representatividade do corpus coletado.',
       'OMS; Ministério da Saúde; Fiocruz.', TRUE
FROM modules m WHERE m.slug = 'introducao-mineracao-texto'
ON CONFLICT (module_id, slug) DO NOTHING;

INSERT INTO lessons (module_id, order_index, slug, title, objectives, concept_md, algorithm_md, covid_example_md, interpretation_md, references_md, published)
SELECT m.id, 1, 'tokenizacao-stopwords', 'Tokenização e Stopwords',
       'Segmentar textos em unidades linguísticas e filtrar palavras comuns.',
       'Tokenização divide o texto em palavras ou sentenças; stopwords são termos de alta frequência e baixo valor semântico.',
       'Expressões regulares ou tokenizadores morfológicos (spaCy / NLTK).',
       'Pré-processamento de comunicados sobre vacinação contra COVID-19.',
       'A escolha de stopwords deve considerar o domínio para não remover termos relevantes.',
       'spaCy pt_core_news_sm; NLTK.', TRUE
FROM modules m WHERE m.slug = 'fundamentos-pln'
ON CONFLICT (module_id, slug) DO NOTHING;
