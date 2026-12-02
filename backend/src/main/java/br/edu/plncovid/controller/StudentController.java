package br.edu.plncovid.controller;

import br.edu.plncovid.domain.User;
import br.edu.plncovid.repository.UserRepository;
import br.edu.plncovid.security.JwtService;
import io.jsonwebtoken.Claims;
import jakarta.servlet.http.Cookie;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;
import java.util.Optional;

@RestController
@RequestMapping("/api/student")
public class StudentController {

    private static final int XP_PER_LESSON = 50;
    private static final int XP_PER_ACTIVITY = 25;

    private final UserRepository userRepository;
    private final JwtService jwtService;
    private final JdbcTemplate jdbcTemplate;

    public StudentController(UserRepository userRepository, JwtService jwtService, JdbcTemplate jdbcTemplate) {
        this.userRepository = userRepository;
        this.jwtService = jwtService;
        this.jdbcTemplate = jdbcTemplate;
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
                "SELECT id, module_id, order_index, slug, title, objectives, concept_md, algorithm_md, " +
                        "covid_example_md, interpretation_md, references_md, video_url, materials_url " +
                        "FROM lessons WHERE published = TRUE ORDER BY module_id, order_index"
        );
        List<Long> completedLessonIds = jdbcTemplate.queryForList(
                "SELECT lesson_id FROM user_progress WHERE user_id = ? AND completed = TRUE",
                Long.class,
                user.getId()
        );

        return ResponseEntity.ok(Map.of(
                "modules", modules,
                "lessons", lessons,
                "completedLessonIds", completedLessonIds
        ));
    }

    @PostMapping("/lessons/{lessonId}/complete")
    @Transactional
    public ResponseEntity<?> completeLesson(@PathVariable Long lessonId, HttpServletRequest request) {
        Optional<User> userOpt = getAuthenticatedUser(request);
        if (userOpt.isEmpty()) return unauthorized();
        Long userId = userOpt.get().getId();

        Boolean lessonExists = jdbcTemplate.queryForObject(
                "SELECT EXISTS (SELECT 1 FROM lessons WHERE id = ? AND published = TRUE)",
                Boolean.class,
                lessonId
        );
        if (!Boolean.TRUE.equals(lessonExists)) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("error", "Aula não encontrada."));
        }

        // The unique (user_id, lesson_id) constraint makes progress and XP idempotent,
        // including when two completion requests arrive at the same time.
        List<Map<String, Object>> awarded = jdbcTemplate.queryForList(
                "WITH target_lesson AS (" +
                        " SELECT id FROM lessons WHERE id = ? AND published = TRUE" +
                        "), completed_progress AS (" +
                        " INSERT INTO user_progress (user_id, lesson_id, completed, completed_at)" +
                        " SELECT ?, id, TRUE, CURRENT_TIMESTAMP FROM target_lesson" +
                        " ON CONFLICT (user_id, lesson_id) DO UPDATE" +
                        " SET completed = TRUE, completed_at = COALESCE(user_progress.completed_at, CURRENT_TIMESTAMP)" +
                        " WHERE user_progress.completed = FALSE" +
                        " RETURNING 1" +
                        ") UPDATE users" +
                        " SET xp = xp + ?, level = ((xp + ?) / 100) + 1, updated_at = CURRENT_TIMESTAMP" +
                        " WHERE id = ? AND EXISTS (SELECT 1 FROM completed_progress)" +
                        " RETURNING xp, level",
                lessonId,
                userId,
                XP_PER_LESSON,
                XP_PER_LESSON,
                userId
        );

        Map<String, Object> stats = jdbcTemplate.queryForMap("SELECT xp, level FROM users WHERE id = ?", userId);
        int xp = ((Number) stats.get("xp")).intValue();
        int level = ((Number) stats.get("level")).intValue();
        boolean alreadyCompleted = awarded.isEmpty();

        return ResponseEntity.ok(Map.of(
                "alreadyCompleted", alreadyCompleted,
                "xpAwarded", alreadyCompleted ? 0 : XP_PER_LESSON,
                "xp", xp,
                "level", level
        ));
    }

    @PostMapping("/activities/{slug}/submit")
    @Transactional
    public ResponseEntity<?> submitActivity(
            @PathVariable String slug,
            @RequestBody Map<String, Integer> body,
            HttpServletRequest request) {
        Optional<User> userOpt = getAuthenticatedUser(request);
        if (userOpt.isEmpty()) return unauthorized();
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

    private ResponseEntity<?> unauthorized() {
        return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body(Map.of("error", "Não autenticado."));
    }
}
