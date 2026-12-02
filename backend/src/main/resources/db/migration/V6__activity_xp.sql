ALTER TABLE quizzes ADD COLUMN slug VARCHAR(120);

UPDATE quizzes
SET slug = 'quiz-' || id::TEXT
WHERE slug IS NULL;

ALTER TABLE quizzes ALTER COLUMN slug SET NOT NULL;
CREATE UNIQUE INDEX uq_quizzes_slug ON quizzes (slug);

CREATE TABLE user_activity_completions (
    user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    activity_slug VARCHAR(120) NOT NULL,
    xp_awarded INT NOT NULL,
    completed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, activity_slug)
);

WITH seeded_quiz AS (
    INSERT INTO quizzes (module_id, slug, title, min_score)
    SELECT id, 'intro-mining-check', 'Verificação: conceitos de mineração de texto', 60
    FROM modules
    WHERE slug = 'introducao-mineracao-texto'
    RETURNING id
)
INSERT INTO questions (quiz_id, statement, options_json, correct_option, explanation)
SELECT id,
       'Qual é a principal diferença entre dados estruturados e textos não estruturados?',
       '["Textos não estruturados já possuem colunas e tipos numéricos definidos.","Textos não estruturados não seguem um esquema rígido de tabela e exigem pré-processamento.","Dados estruturados não podem ser analisados por algoritmos computacionais."]',
       1,
       'Textos não estruturados não seguem um esquema tabular fixo e precisam de etapas de pré-processamento.'
FROM seeded_quiz;
