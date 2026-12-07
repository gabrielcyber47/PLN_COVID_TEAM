package br.edu.plncovid.controller;

import br.edu.plncovid.domain.User;
import br.edu.plncovid.repository.UserRepository;
import br.edu.plncovid.security.JwtService;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import io.jsonwebtoken.Claims;
import jakarta.servlet.http.Cookie;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.http.HttpStatus;
import org.springframework.http.CacheControl;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

import br.edu.plncovid.service.QuizRules;
import java.util.UUID;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Optional;
import java.util.Set;
import java.util.stream.Collectors;

@RestController
@RequestMapping("/api/student")
public class StudentController {

    private static final int XP_PER_ACTIVITY = 25;
    private record Draw(String token, List<Long> ids) {}

    private final UserRepository userRepository;
    private final JwtService jwtService;
    private final JdbcTemplate jdbcTemplate;
    private final ObjectMapper objectMapper;

    public StudentController(UserRepository userRepository, JwtService jwtService, JdbcTemplate jdbcTemplate, ObjectMapper objectMapper) {
        this.userRepository = userRepository;
        this.jwtService = jwtService;
        this.jdbcTemplate = jdbcTemplate;
        this.objectMapper = objectMapper;
    }

    private Optional<User> getAuthenticatedUser(HttpServletRequest request) {
        if (request.getCookies() == null) return Optional.empty();
        for (Cookie cookie : request.getCookies()) {
            if ("pln_session".equals(cookie.getName())) {
                try {
                    Claims claims = jwtService.parseToken(cookie.getValue());
                    return userRepository.findByEmail(claims.getSubject());
                } catch (Exception ignored) {
                    return Optional.empty();
                }
            }
        }
        return Optional.empty();
    }

    @GetMapping("/modules")
    public ResponseEntity<?> getModulesAndLessons(HttpServletRequest request) {
        Optional<User> userOpt = getAuthenticatedUser(request);
        if (userOpt.isEmpty()) return unauthorized();
        User user = userOpt.get();

        List<Map<String, Object>> modules = jdbcTemplate.queryForList(
                "SELECT id, order_index, slug, title, description FROM modules WHERE published = TRUE ORDER BY order_index"
        );
        List<Map<String, Object>> lessons = jdbcTemplate.queryForList(
                "SELECT l.id, l.module_id, l.order_index, l.slug, l.title, l.objectives, l.concept_md, l.algorithm_md, " +
                        "covid_example_md, interpretation_md, references_md, video_url, materials_url " +
                        "FROM lessons l JOIN modules m ON m.id = l.module_id " +
                        "WHERE l.published = TRUE AND m.published = TRUE ORDER BY l.module_id, l.order_index"
        );
        List<Long> completedLessonIds = jdbcTemplate.queryForList(
                "SELECT lesson_id FROM user_progress WHERE user_id = ? AND completed = TRUE",
                Long.class,
                user.getId()
        );

        List<Map<String, Object>> sections = jdbcTemplate.queryForList(
                "SELECT s.id, s.lesson_id, s.order_index, s.title, s.content_md, s.python_code, s.exercise_md " +
                        "FROM lesson_sections s JOIN lessons l ON l.id = s.lesson_id " +
                        "JOIN modules m ON m.id = l.module_id " +
                        "WHERE l.published = TRUE AND m.published = TRUE ORDER BY s.lesson_id, s.order_index");
        List<Map<String, Object>> quizzes = jdbcTemplate.queryForList(
                "SELECT id, lesson_id, slug, title, min_score, xp_reward, questions_per_attempt FROM quizzes " +
                        "WHERE lesson_id IN (SELECT l.id FROM lessons l JOIN modules m ON m.id = l.module_id " +
                        "WHERE l.published = TRUE AND m.published = TRUE) ORDER BY lesson_id");
        for (Map<String, Object> quiz : quizzes) {
            Long quizId = ((Number) quiz.get("id")).longValue();
            int questionsPerAttempt = ((Number) quiz.get("questions_per_attempt")).intValue();
            List<Long> pool = jdbcTemplate.queryForList(
                    "SELECT id FROM questions WHERE quiz_id = ? ORDER BY order_index, id", Long.class, quizId);
            Draw draw = currentDraw(user.getId(), quizId, pool, questionsPerAttempt);
            quiz.put("drawToken", draw.token());
            quiz.put("question_pool_size", pool.size());
            quiz.put("questions", publicQuestions(quizId, draw.ids()));
        }
        List<Map<String, Object>> assessmentAttempts = jdbcTemplate.queryForList(
                "SELECT quiz_id, score, passed, completed_at FROM quiz_attempts WHERE user_id = ? ORDER BY completed_at DESC",
                user.getId()
        );

        return ResponseEntity.ok().cacheControl(CacheControl.noStore()).body(Map.of(
                "modules", modules,
                "lessons", lessons,
                "sections", sections,
                "quizzes", quizzes,
                "completedLessonIds", completedLessonIds,
                "assessmentAttempts", assessmentAttempts
        ));
    }

    @PostMapping("/lessons/{lessonId}/complete")
    @Transactional
    public ResponseEntity<?> completeLesson(@PathVariable Long lessonId, HttpServletRequest request) {
        Optional<User> userOpt = getAuthenticatedUser(request);
        if (userOpt.isEmpty()) return unauthorized();
        Long userId = userOpt.get().getId();

        Boolean alreadyCompleted = jdbcTemplate.queryForObject(
                "SELECT EXISTS (SELECT 1 FROM user_progress WHERE user_id = ? AND lesson_id = ? AND completed = TRUE)",
                Boolean.class,
                userId,
                lessonId
        );
        if (Boolean.TRUE.equals(alreadyCompleted)) {
            Map<String, Object> stats = jdbcTemplate.queryForMap("SELECT xp, level FROM users WHERE id = ?", userId);
            return ResponseEntity.ok(Map.of(
                    "alreadyCompleted", true,
                    "xpAwarded", 0,
                    "xp", ((Number) stats.get("xp")).intValue(),
                    "level", ((Number) stats.get("level")).intValue()
            ));
        }

        Boolean lessonExists = jdbcTemplate.queryForObject(
                "SELECT EXISTS (SELECT 1 FROM lessons WHERE id = ? AND published = TRUE)", Boolean.class, lessonId);
        if (!Boolean.TRUE.equals(lessonExists)) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("error", "Aula não encontrada."));
        }
        return ResponseEntity.status(HttpStatus.CONFLICT).body(Map.of(
                "error", "Conclua a avaliação final com a pontuação mínima para registrar esta aula e receber XP."
        ));
    }

    @PostMapping("/lessons/{lessonId}/assessment/submit")
    @Transactional
    public ResponseEntity<?> submitAssessment(
            @PathVariable Long lessonId,
            @RequestBody Map<String, Object> body,
            HttpServletRequest request) {
        Optional<User> userOpt = getAuthenticatedUser(request);
        if (userOpt.isEmpty()) return unauthorized();
        Long userId = userOpt.get().getId();
        Object rawAnswers = body == null ? null : body.get("answers");
        Object token = body == null ? null : body.get("drawToken");
        if (!(token instanceof String drawToken) || drawToken.isBlank()) {
            return ResponseEntity.badRequest().body(Map.of("error", "Identificador da tentativa ausente. Recarregue a página."));
        }
        if (!(rawAnswers instanceof Map<?, ?> answerMap)) {
            return ResponseEntity.badRequest().body(Map.of("error", "Envie uma resposta para cada questão."));
        }

        List<Map<String, Object>> quizzes = jdbcTemplate.queryForList(
                "SELECT id, slug, min_score, xp_reward, questions_per_attempt FROM quizzes WHERE lesson_id = ? " +
                        "AND EXISTS (SELECT 1 FROM lessons l JOIN modules m ON m.id = l.module_id " +
                        "WHERE l.id = ? AND l.published = TRUE AND m.published = TRUE) FOR SHARE", lessonId, lessonId);
        if (quizzes.isEmpty()) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("error", "A avaliação desta aula não está disponível."));
        }
        Map<String, Object> quiz = quizzes.get(0);
        Long quizId = ((Number) quiz.get("id")).longValue();
        int questionsPerAttempt = ((Number) quiz.get("questions_per_attempt")).intValue();
        List<Map<String, Object>> allQuestions = jdbcTemplate.queryForList(
                "SELECT id, correct_option, explanation, feedback_correct, feedback_incorrect, " +
                        "jsonb_array_length(options_json::jsonb) AS options_count FROM questions WHERE quiz_id = ? ORDER BY order_index, id",
                quizId);
        if (allQuestions.isEmpty()) {
            return ResponseEntity.status(HttpStatus.CONFLICT).body(Map.of("error", "A avaliação ainda não possui questões."));
        }

        // A correção usa somente as questões sorteadas para este aluno (bloqueando o sorteio contra envios simultâneos).
        List<Long> pool = allQuestions.stream().map(question -> ((Number) question.get("id")).longValue()).toList();
        int drawSize = Math.min(questionsPerAttempt, pool.size());
        List<Map<String, Object>> storedDraw = jdbcTemplate.queryForList(
                "SELECT question_ids_json, draw_token FROM quiz_question_draws WHERE user_id = ? AND quiz_id = ? FOR UPDATE",
                userId, quizId);
        List<Long> drawn = storedDraw.isEmpty() ? List.of() : parseIds(storedDraw.get(0).get("question_ids_json").toString());
        if (storedDraw.isEmpty() || !drawToken.equals(storedDraw.get(0).get("draw_token"))
                || !QuizRules.isValidDraw(drawn, pool, drawSize)) {
            return ResponseEntity.status(HttpStatus.CONFLICT).body(Map.of(
                    "error", "Esta tentativa expirou, já foi enviada ou foi atualizada. Recarregue a página para continuar."));
        }
        Set<String> expectedKeys = drawn.stream().map(String::valueOf).collect(Collectors.toSet());
        Set<String> receivedKeys = answerMap.keySet().stream().map(String::valueOf).collect(Collectors.toSet());
        if (!receivedKeys.equals(expectedKeys)) {
            if (answerMap.size() < drawn.size()) {
                return ResponseEntity.badRequest().body(Map.of("error", "Responda todas as questões antes de enviar."));
            }
            return ResponseEntity.status(HttpStatus.CONFLICT).body(Map.of(
                    "error", "As respostas não correspondem às questões sorteadas. Recarregue a página para continuar."));
        }
        Map<Long, Map<String, Object>> questionsById = allQuestions.stream()
                .collect(Collectors.toMap(question -> ((Number) question.get("id")).longValue(), question -> question));
        List<Map<String, Object>> questions = drawn.stream().map(questionsById::get).toList();

        int correctCount = 0;
        Map<String, Integer> savedAnswers = new LinkedHashMap<>();
        List<Map<String, Object>> feedback = new ArrayList<>();
        for (Map<String, Object> question : questions) {
            Long questionId = ((Number) question.get("id")).longValue();
            Object rawAnswer = answerMap.get(questionId.toString());
            if (!(rawAnswer instanceof Number selected)) {
                return ResponseEntity.badRequest().body(Map.of("error", "Uma resposta enviada é inválida."));
            }
            int selectedOption = selected.intValue();
            int optionsCount = ((Number) question.get("options_count")).intValue();
            if (!QuizRules.validOption(selected, optionsCount)) {
                return ResponseEntity.badRequest().body(Map.of("error", "Uma alternativa selecionada não existe."));
            }
            int correctOption = ((Number) question.get("correct_option")).intValue();
            boolean correct = selectedOption == correctOption;
            if (correct) correctCount++;
            savedAnswers.put(questionId.toString(), selectedOption);
            String explanation = Objects.toString(question.get("explanation"), "");
            String message = correct
                    ? fallback(Objects.toString(question.get("feedback_correct"), ""), explanation)
                    : fallback(Objects.toString(question.get("feedback_incorrect"), ""), explanation);
            feedback.add(Map.of("questionId", questionId, "correct", correct, "correctOption", correctOption, "message", message));
        }

        int score = QuizRules.score(correctCount, questions.size());
        int minScore = ((Number) quiz.get("min_score")).intValue();
        int xpReward = ((Number) quiz.get("xp_reward")).intValue();
        boolean passed = score >= minScore;
        jdbcTemplate.update("INSERT INTO quiz_attempts (user_id, quiz_id, score, answers_json, passed, draw_token) VALUES (?, ?, ?, ?, ?, ?)",
                userId, quizId, score, writeJson(savedAnswers), passed, drawToken);

        int xpAwarded = 0;
        boolean alreadyCompleted = Boolean.TRUE.equals(jdbcTemplate.queryForObject(
                "SELECT EXISTS (SELECT 1 FROM user_progress WHERE user_id = ? AND lesson_id = ? AND completed = TRUE)",
                Boolean.class, userId, lessonId));
        if (passed && !alreadyCompleted) {
            List<Map<String, Object>> awarded = jdbcTemplate.queryForList(
                    "WITH completed_progress AS (" +
                            " INSERT INTO user_progress (user_id, lesson_id, completed, completed_at) VALUES (?, ?, TRUE, CURRENT_TIMESTAMP)" +
                            " ON CONFLICT (user_id, lesson_id) DO UPDATE SET completed = TRUE," +
                            " completed_at = COALESCE(user_progress.completed_at, CURRENT_TIMESTAMP)" +
                            " WHERE user_progress.completed = FALSE RETURNING 1" +
                            ") UPDATE users SET xp = xp + ?, level = ((xp + ?) / 100) + 1, updated_at = CURRENT_TIMESTAMP" +
                            " WHERE id = ? AND EXISTS (SELECT 1 FROM completed_progress) RETURNING xp, level",
                    userId, lessonId, xpReward, xpReward, userId);
            if (!awarded.isEmpty()) xpAwarded = xpReward;
            else alreadyCompleted = true;
        }

        // Novo sorteio para a próxima tentativa; as questões seguem sem gabarito.
        List<Long> nextDraw = QuizRules.draw(pool, drawSize, drawn);
        String nextToken = UUID.randomUUID().toString();
        jdbcTemplate.update(
                "UPDATE quiz_question_draws SET question_ids_json = ?, draw_token = ?, created_at = CURRENT_TIMESTAMP WHERE user_id = ? AND quiz_id = ?",
                writeJson(nextDraw), nextToken, userId, quizId);

        Map<String, Object> stats = jdbcTemplate.queryForMap("SELECT xp, level FROM users WHERE id = ?", userId);
        Map<String, Object> response = new LinkedHashMap<>();
        response.put("passed", passed);
        response.put("completed", passed || alreadyCompleted);
        response.put("alreadyCompleted", alreadyCompleted);
        response.put("score", score);
        response.put("minScore", minScore);
        response.put("correctCount", correctCount);
        response.put("questionCount", questions.size());
        response.put("missingCorrect", Math.max(0, QuizRules.requiredCorrect(minScore, questions.size()) - correctCount));
        response.put("nextDrawToken", nextToken);
        response.put("xpAwarded", xpAwarded);
        response.put("xp", ((Number) stats.get("xp")).intValue());
        response.put("level", ((Number) stats.get("level")).intValue());
        response.put("feedback", feedback);
        response.put("message", passed ? "Avaliação aprovada." : "A pontuação mínima ainda não foi atingida. Revise o conteúdo e tente novamente.");
        response.put("nextQuestions", publicQuestions(quizId, nextDraw));
        return ResponseEntity.ok().cacheControl(CacheControl.noStore()).body(response);
    }

    @PostMapping("/activities/{slug}/submit")
    @Transactional
    public ResponseEntity<?> submitActivity(
            @PathVariable String slug,
            @RequestBody Map<String, Integer> body,
            HttpServletRequest request) {
        Optional<User> userOpt = getAuthenticatedUser(request);
        if (userOpt.isEmpty()) return unauthorized();
        Boolean isLessonAssessment = jdbcTemplate.queryForObject(
                "SELECT EXISTS (SELECT 1 FROM quizzes WHERE slug = ? AND lesson_id IS NOT NULL)", Boolean.class, slug);
        if (Boolean.TRUE.equals(isLessonAssessment)) {
            return ResponseEntity.status(HttpStatus.CONFLICT).body(Map.of(
                    "error", "Esta avaliação deve ser enviada pela página da aula para aplicar a aprovação e o XP corretamente."
            ));
        }
        if (body == null || body.get("selectedOption") == null) {
            return ResponseEntity.badRequest().body(Map.of("error", "Selecione uma resposta para enviar."));
        }

        int selectedOption = body.get("selectedOption");
        List<Map<String, Object>> questionRows = jdbcTemplate.queryForList(
                "SELECT q.id AS question_id, q.correct_option, q.explanation, " +
                        "jsonb_array_length(q.options_json::jsonb) AS options_count, quiz.min_score " +
                        "FROM quizzes quiz JOIN questions q ON q.quiz_id = quiz.id " +
                        "WHERE quiz.slug = ? ORDER BY q.id LIMIT 1",
                slug
        );
        if (questionRows.isEmpty()) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("error", "Atividade não encontrada."));
        }

        Map<String, Object> question = questionRows.get(0);
        int optionsCount = ((Number) question.get("options_count")).intValue();
        if (selectedOption < 0 || selectedOption >= optionsCount) {
            return ResponseEntity.badRequest().body(Map.of("error", "A resposta selecionada não é válida."));
        }

        boolean correct = selectedOption == ((Number) question.get("correct_option")).intValue();
        int score = correct ? 100 : 0;
        boolean passed = score >= ((Number) question.get("min_score")).intValue();
        Long userId = userOpt.get().getId();
        Long quizId = jdbcTemplate.queryForObject("SELECT id FROM quizzes WHERE slug = ?", Long.class, slug);
        String answersJson = "{\"" + question.get("question_id") + "\":" + selectedOption + "}";

        jdbcTemplate.update(
                "INSERT INTO quiz_attempts (user_id, quiz_id, score, answers_json) VALUES (?, ?, ?, ?)",
                userId,
                quizId,
                score,
                answersJson
        );

        int xpAwarded = 0;
        boolean alreadyCompleted = false;
        if (passed) {
            int inserted = jdbcTemplate.update(
                    "INSERT INTO user_activity_completions (user_id, activity_slug, xp_awarded) VALUES (?, ?, ?) " +
                            "ON CONFLICT (user_id, activity_slug) DO NOTHING",
                    userId,
                    slug,
                    XP_PER_ACTIVITY
            );
            alreadyCompleted = inserted == 0;
            if (!alreadyCompleted) {
                jdbcTemplate.update(
                        "UPDATE users SET xp = xp + ?, level = ((xp + ?) / 100) + 1, updated_at = CURRENT_TIMESTAMP WHERE id = ?",
                        XP_PER_ACTIVITY,
                        XP_PER_ACTIVITY,
                        userId
                );
                xpAwarded = XP_PER_ACTIVITY;
            }
        }

        Map<String, Object> stats = jdbcTemplate.queryForMap("SELECT xp, level FROM users WHERE id = ?", userId);
        return ResponseEntity.ok(Map.of(
                "passed", passed,
                "alreadyCompleted", alreadyCompleted,
                "xpAwarded", xpAwarded,
                "xp", ((Number) stats.get("xp")).intValue(),
                "level", ((Number) stats.get("level")).intValue(),
                "explanation", question.get("explanation").toString()
        ));
    }

    @GetMapping("/ranking")
    public ResponseEntity<?> getRanking(HttpServletRequest request) {
        if (getAuthenticatedUser(request).isEmpty()) return unauthorized();

        List<Map<String, Object>> ranking = userRepository.findTop20ByRankingOptOutFalseOrderByXpDescIdAsc()
                .stream()
                .map(user -> Map.<String, Object>of(
                        "name", user.getName(),
                        "pictureUrl", user.getPictureUrl() != null ? user.getPictureUrl() : "",
                        "xp", user.getXp(),
                        "level", user.getLevel()
                ))
                .toList();

        return ResponseEntity.ok(Map.of("ranking", ranking));
    }

    @PatchMapping("/ranking-opt-out")
    public ResponseEntity<?> toggleRankingOptOut(@RequestBody Map<String, Boolean> body, HttpServletRequest request) {
        Optional<User> userOpt = getAuthenticatedUser(request);
        if (userOpt.isEmpty()) return unauthorized();
        if (body == null || body.get("rankingOptOut") == null) {
            return ResponseEntity.badRequest().body(Map.of("error", "Informe a preferência de participação no ranking."));
        }

        User user = userOpt.get();
        boolean rankingOptOut = body.get("rankingOptOut");
        jdbcTemplate.update(
                "UPDATE users SET ranking_opt_out = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?",
                rankingOptOut,
                user.getId()
        );

        return ResponseEntity.ok(Map.of("rankingOptOut", rankingOptOut));
    }

    /**
     * Devolve o sorteio ativo do aluno para o quiz, criando ou refazendo o sorteio quando ele não existe
     * ou não corresponde mais ao banco de questões (por exemplo, depois de uma edição no painel admin).
     * A inserção usa ON CONFLICT DO NOTHING e a troca é condicional ao valor lido, para que requisições
     * simultâneas terminem com o mesmo sorteio.
     */
    private Draw currentDraw(Long userId, Long quizId, List<Long> pool, int questionsPerAttempt) {
        int drawSize = Math.min(questionsPerAttempt, pool.size());
        if (drawSize == 0) return new Draw("", List.of());
        for (int round = 0; round < 5; round++) {
            List<Map<String, Object>> stored = jdbcTemplate.queryForList(
                    "SELECT question_ids_json, draw_token FROM quiz_question_draws WHERE user_id = ? AND quiz_id = ?",
                    userId, quizId);
            if (stored.isEmpty()) {
                jdbcTemplate.update(
                        "INSERT INTO quiz_question_draws (user_id, quiz_id, question_ids_json, draw_token) VALUES (?, ?, ?, ?) " +
                                "ON CONFLICT (user_id, quiz_id) DO NOTHING",
                        userId, quizId, writeJson(QuizRules.draw(pool, drawSize, List.of())), UUID.randomUUID().toString());
                continue;
            }
            Map<String, Object> row = stored.get(0);
            String token = row.get("draw_token").toString();
            List<Long> ids = parseIds(row.get("question_ids_json").toString());
            if (QuizRules.isValidDraw(ids, pool, drawSize)) return new Draw(token, ids);
            jdbcTemplate.update(
                    "UPDATE quiz_question_draws SET question_ids_json = ?, draw_token = ?, created_at = CURRENT_TIMESTAMP " +
                            "WHERE user_id = ? AND quiz_id = ? AND draw_token = ?",
                    writeJson(QuizRules.draw(pool, drawSize, ids)), UUID.randomUUID().toString(), userId, quizId, token);
        }
        throw new IllegalStateException("Não foi possível sortear as questões da avaliação.");
    }

    /** Questões do sorteio, na ordem sorteada, sem gabarito nem feedback. */
    private List<Map<String, Object>> publicQuestions(Long quizId, List<Long> drawn) {
        Map<Long, Map<String, Object>> byId = new LinkedHashMap<>();
        for (Map<String, Object> question : jdbcTemplate.queryForList(
                "SELECT id, statement, options_json FROM questions WHERE quiz_id = ?", quizId)) {
            question.put("options", parseOptions(question.remove("options_json").toString()));
            byId.put(((Number) question.get("id")).longValue(), question);
        }
        List<Map<String, Object>> result = new ArrayList<>();
        for (Long id : drawn) {
            Map<String, Object> question = byId.get(id);
            if (question != null) result.add(question);
        }
        return result;
    }

    private List<Long> parseIds(String json) {
        try {
            List<Long> ids = objectMapper.readValue(json, new TypeReference<List<Long>>() {});
            return ids == null ? List.of() : ids;
        } catch (JsonProcessingException e) {
            return List.of();
        }
    }

    private ResponseEntity<?> unauthorized() {
        return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body(Map.of("error", "Não autenticado."));
    }

    private List<String> parseOptions(String json) {
        try {
            return objectMapper.readValue(json, new TypeReference<List<String>>() {});
        } catch (JsonProcessingException e) {
            throw new IllegalStateException("As alternativas da avaliação estão inválidas.", e);
        }
    }

    private String writeJson(Object value) {
        try {
            return objectMapper.writeValueAsString(value);
        } catch (JsonProcessingException e) {
            throw new IllegalArgumentException("Não foi possível registrar as respostas.", e);
        }
    }

    private String fallback(String value, String explanation) {
        return value == null || value.isBlank() ? explanation : value;
    }
}
