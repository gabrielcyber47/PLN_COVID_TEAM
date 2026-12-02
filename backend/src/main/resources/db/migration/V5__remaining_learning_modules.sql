INSERT INTO modules (order_index, slug, title, description, published) VALUES
    (6, 'classificacao-automatica-textos', 'Módulo 6 - Classificação Automática de Textos', 'Naive Bayes, Regressão Logística, Transformers, precisão, recall e F1.', TRUE),
    (7, 'modelagem-topicos', 'Módulo 7 - Modelagem de Tópicos', 'Latent Dirichlet Allocation (LDA) e interpretação de agrupamentos.', TRUE),
    (8, 'reconhecimento-entidades', 'Módulo 8 - Reconhecimento de Entidades Nomeadas', 'Identificação de pessoas, organizações, locais e datas em comunicados.', TRUE),
    (9, 'desinformacao-analise-critica', 'Módulo 9 - Desinformação e Análise Crítica', 'Checagem de fatos, viés de datasets e responsabilidade em IA.', TRUE),
    (10, 'projeto-pratico-final', 'Módulo 10 - Projeto Prático Final', 'Análise textual completa com interpretação crítica e relatório.', TRUE)
ON CONFLICT (slug) DO NOTHING;
