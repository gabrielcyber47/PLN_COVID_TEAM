-- Identidade de cada sorteio: impede que o mesmo envio seja contabilizado novamente.
-- PostgreSQL 16 fornece gen_random_uuid() sem extensão adicional.
ALTER TABLE quiz_question_draws
    ADD COLUMN draw_token VARCHAR(36) NOT NULL DEFAULT gen_random_uuid()::text;
ALTER TABLE quiz_attempts ADD COLUMN draw_token VARCHAR(36);
CREATE UNIQUE INDEX uq_quiz_attempt_draw_token ON quiz_attempts (draw_token) WHERE draw_token IS NOT NULL;

-- Padrão de 10 questões para que um banco de 20 permita sorteios de subconjuntos.
-- Mantém critérios de aprovação, XP, perguntas e histórico existentes.
ALTER TABLE quizzes ALTER COLUMN questions_per_attempt SET DEFAULT 10;
UPDATE quizzes SET questions_per_attempt = 10
WHERE lesson_id IS NOT NULL AND questions_per_attempt = 20;
