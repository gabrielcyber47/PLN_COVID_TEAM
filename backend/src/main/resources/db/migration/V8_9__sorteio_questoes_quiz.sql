-- Sorteio de questões por tentativa.
-- Cada quiz tem um banco de questões (40 por módulo) e mostra apenas questions_per_attempt
-- delas por tentativa (padrão 20). Quizzes com menos questões que esse valor mostram todas.
ALTER TABLE quizzes
    ADD COLUMN questions_per_attempt INT NOT NULL DEFAULT 20 CHECK (questions_per_attempt > 0);

-- Sorteio ativo de cada aluno em cada quiz. Ele é guardado no servidor para que a correção
-- aceite somente as questões sorteadas e para que recarregar a página não troque as questões.
-- Depois de cada envio, o servidor faz um novo sorteio para a próxima tentativa.
CREATE TABLE quiz_question_draws (
    user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    quiz_id BIGINT NOT NULL REFERENCES quizzes(id) ON DELETE CASCADE,
    question_ids_json TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, quiz_id)
);
