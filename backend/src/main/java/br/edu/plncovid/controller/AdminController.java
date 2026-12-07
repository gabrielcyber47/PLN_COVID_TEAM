package br.edu.plncovid.controller;

import br.edu.plncovid.domain.Role;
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
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

import java.util.*;
import java.util.regex.Pattern;

@RestController
@RequestMapping("/api/admin")
public class AdminController {
    private static final Pattern SLUG_PATTERN = Pattern.compile("[a-z0-9]+(?:-[a-z0-9]+)*");

    private final JdbcTemplate jdbc;
    private final UserRepository users;
    private final JwtService jwtService;
    private final ObjectMapper objectMapper;

    public AdminController(JdbcTemplate jdbc, UserRepository users, JwtService jwtService, ObjectMapper objectMapper) {
        this.jdbc = jdbc;
        this.users = users;
        this.jwtService = jwtService;
        this.objectMapper = objectMapper;
    }

    @GetMapping("/curriculum")
    public ResponseEntity<?> getCurriculum(HttpServletRequest request) {
        if (!isAdmin(request)) return forbidden();

        List<Map<String, Object>> modules = jdbc.queryForList(
                "SELECT id, order_index, slug, title, description, published FROM modules ORDER BY order_index, id");
        for (Map<String, Object> module : modules) {
            Long moduleId = ((Number) module.get("id")).longValue();
            List<Map<String, Object>> lessons = jdbc.queryForList(
                    "SELECT id, module_id, order_index, slug, title, objectives, concept_md, algorithm_md, " +
                            "covid_example_md, interpretation_md, references_md, video_url, materials_url, published " +
                            "FROM lessons WHERE module_id = ? ORDER BY order_index, id", moduleId);
            for (Map<String, Object> lesson : lessons) {
                Long lessonId = ((Number) lesson.get("id")).longValue();
                lesson.put("sections", jdbc.queryForList(
                        "SELECT id, order_index, title, content_md, python_code, exercise_md " +
                                "FROM lesson_sections WHERE lesson_id = ? ORDER BY order_index, id", lessonId));
                List<Map<String, Object>> quizzes = jdbc.queryForList(
                        "SELECT id, lesson_id, slug, title, min_score, xp_reward, questions_per_attempt FROM quizzes WHERE lesson_id = ?", lessonId);
                if (quizzes.isEmpty()) {
                    lesson.put("quiz", null);
                } else {
                    Map<String, Object> quiz = quizzes.get(0);
                    Long quizId = ((Number) quiz.get("id")).longValue();
                    List<Map<String, Object>> questions = jdbc.queryForList(
                            "SELECT id, question_slug, order_index, statement, options_json, correct_option, explanation, " +
                                    "feedback_correct, feedback_incorrect FROM questions WHERE quiz_id = ? ORDER BY order_index, id", quizId);
                    for (Map<String, Object> question : questions) {
                        question.put("options", parseOptions(question.remove("options_json").toString()));
                    }
                    quiz.put("questions", questions);
                    lesson.put("quiz", quiz);
                }
            }
            module.put("lessons", lessons);
        }
        return ResponseEntity.ok(Map.of("modules", modules));
    }

    @PutMapping("/curriculum")
    @Transactional
    public ResponseEntity<?> saveCurriculum(@RequestBody Map<String, Object> body, HttpServletRequest request) {
        if (!isAdmin(request)) return forbidden();
        List<Map<String, Object>> moduleInput = maps(body.get("modules"));
        if (moduleInput.isEmpty()) badRequest("Mantenha ao menos um módulo no currículo.");

        Set<Long> oldModuleIds = ids("SELECT id FROM modules");
        Set<Long> oldLessonIds = ids("SELECT id FROM lessons");
        Set<Long> oldSectionIds = ids("SELECT id FROM lesson_sections");
        Set<Long> oldQuizIds = ids("SELECT id FROM quizzes");
        Set<Long> oldQuestionIds = ids("SELECT id FROM questions");
        Set<Long> keptModuleIds = new HashSet<>();
        Set<Long> keptLessonIds = new HashSet<>();
        Set<Long> keptSectionIds = new HashSet<>();
        Set<Long> keptQuizIds = new HashSet<>();
        Set<Long> keptQuestionIds = new HashSet<>();
        Set<String> moduleSlugs = new HashSet<>();
        Set<String> quizSlugs = new HashSet<>();

        for (int moduleIndex = 0; moduleIndex < moduleInput.size(); moduleIndex++) {
            Map<String, Object> module = moduleInput.get(moduleIndex);
            String title = required(module, "title", "O título do módulo é obrigatório.", 200);
            String slug = slug(module.get("slug"));
            if (!moduleSlugs.add(slug)) badRequest("Cada módulo precisa ter um identificador único.");
            String description = required(module, "description", "A descrição do módulo é obrigatória.", 4000);
            long moduleId = number(module.get("id"));
            boolean published = bool(module.get("published"), true);

            if (moduleId == 0) {
                moduleId = insert("INSERT INTO modules (order_index, slug, title, description, published) " +
                                "VALUES (?, ?, ?, ?, ?) RETURNING id",
                        moduleIndex + 1, slug, title, description, published);
            } else {
                int changed = jdbc.update("UPDATE modules SET order_index = ?, slug = ?, title = ?, description = ?, published = ? WHERE id = ?",
                        moduleIndex + 1, slug, title, description, published, moduleId);
                if (changed == 0) badRequest("Um módulo informado não existe mais. Atualize a página e tente novamente.");
            }
            module.put("id", moduleId);
            keptModuleIds.add(moduleId);

            List<Map<String, Object>> lessonInput = maps(module.get("lessons"));
            Set<String> lessonSlugs = new HashSet<>();
            for (int lessonIndex = 0; lessonIndex < lessonInput.size(); lessonIndex++) {
                Map<String, Object> lesson = lessonInput.get(lessonIndex);
                String lessonTitle = required(lesson, "title", "O título da aula é obrigatório.", 200);
                String lessonSlug = slug(lesson.get("slug"));
                if (!lessonSlugs.add(lessonSlug)) badRequest("Cada aula precisa ter um identificador único dentro do módulo.");
                long lessonId = number(lesson.get("id"));
                String objectives = text(lesson, "objectives");
                String concept = text(lesson, "concept_md");
                String algorithm = text(lesson, "algorithm_md");
                String example = text(lesson, "covid_example_md");
                String interpretation = text(lesson, "interpretation_md");
                String references = text(lesson, "references_md");
                String videoUrl = optionalUrl(lesson.get("video_url"));
                String materialsUrl = optionalUrl(lesson.get("materials_url"));
                boolean lessonPublished = bool(lesson.get("published"), true);

                if (lessonId == 0) {
                    lessonId = insert("INSERT INTO lessons (module_id, order_index, slug, title, objectives, concept_md, " +
                                    "algorithm_md, covid_example_md, interpretation_md, references_md, video_url, materials_url, published) " +
                                    "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?) RETURNING id",
                            moduleId, lessonIndex + 1, lessonSlug, lessonTitle, objectives, concept, algorithm, example,
                            interpretation, references, videoUrl, materialsUrl, lessonPublished);
                } else {
                    int changed = jdbc.update("UPDATE lessons SET module_id = ?, order_index = ?, slug = ?, title = ?, objectives = ?, " +
                                    "concept_md = ?, algorithm_md = ?, covid_example_md = ?, interpretation_md = ?, references_md = ?, " +
                                    "video_url = ?, materials_url = ?, published = ? WHERE id = ?",
                            moduleId, lessonIndex + 1, lessonSlug, lessonTitle, objectives, concept, algorithm, example,
                            interpretation, references, videoUrl, materialsUrl, lessonPublished, lessonId);
                    if (changed == 0) badRequest("Uma aula informada não existe mais. Atualize a página e tente novamente.");
                }
                lesson.put("id", lessonId);
                keptLessonIds.add(lessonId);

                List<Map<String, Object>> sectionInput = maps(lesson.get("sections"));
                jdbc.update("UPDATE lesson_sections SET order_index = -id WHERE lesson_id = ?", lessonId);
                for (int sectionIndex = 0; sectionIndex < sectionInput.size(); sectionIndex++) {
                    Map<String, Object> section = sectionInput.get(sectionIndex);
                    String sectionTitle = required(section, "title", "Cada etapa precisa de um título.", 200);
                    String content = text(section, "content_md");
                    String code = text(section, "python_code");
                    String exercise = text(section, "exercise_md");
                    long sectionId = number(section.get("id"));
                    if (sectionId == 0) {
                        sectionId = insert("INSERT INTO lesson_sections (lesson_id, order_index, title, content_md, python_code, exercise_md) " +
                                        "VALUES (?, ?, ?, ?, ?, ?) RETURNING id",
                                lessonId, sectionIndex + 1, sectionTitle, content, code, exercise);
                    } else {
                        int changed = jdbc.update("UPDATE lesson_sections SET lesson_id = ?, order_index = ?, title = ?, content_md = ?, " +
                                        "python_code = ?, exercise_md = ? WHERE id = ?",
                                lessonId, sectionIndex + 1, sectionTitle, content, code, exercise, sectionId);
                        if (changed == 0) badRequest("Uma etapa informada não existe mais. Atualize a página e tente novamente.");
                    }
                    section.put("id", sectionId);
                    keptSectionIds.add(sectionId);
                }

                Map<String, Object> quiz = objectMap(lesson.get("quiz"));
                if (quiz != null) {
                    String quizTitle = required(quiz, "title", "O título da avaliação é obrigatório.", 200);
                    String quizSlug = slug(quiz.get("slug"));
                    if (!quizSlugs.add(quizSlug)) badRequest("Cada avaliação precisa ter um identificador único.");
                    int minScore = integer(quiz.get("min_score"), 70);
                    int xpReward = integer(quiz.get("xp_reward"), 50);
                    if (minScore < 1 || minScore > 100) badRequest("O critério de aprovação deve ficar entre 1 e 100.");
                    if (xpReward < 0 || xpReward > 10000) badRequest("O XP deve ficar entre 0 e 10.000.");
                    long quizId = number(quiz.get("id"));
                    Integer drawCount = quiz.get("questions_per_attempt") == null ? null : integer(quiz.get("questions_per_attempt"), -1);
                    if (drawCount != null && (drawCount < 1 || drawCount > 1000)) badRequest("A quantidade sorteada deve ficar entre 1 e 1000.");
                    if (quizId == 0) {
                        quizId = insert("INSERT INTO quizzes (module_id, lesson_id, slug, title, min_score, xp_reward, questions_per_attempt) " +
                                        "VALUES (?, ?, ?, ?, ?, ?, ?) RETURNING id",
                                moduleId, lessonId, quizSlug, quizTitle, minScore, xpReward, drawCount == null ? 10 : drawCount);
                    } else {
                        int changed = jdbc.update("UPDATE quizzes SET module_id = ?, lesson_id = ?, slug = ?, title = ?, min_score = ?, xp_reward = ?, questions_per_attempt = COALESCE(?, questions_per_attempt) WHERE id = ?",
                                moduleId, lessonId, quizSlug, quizTitle, minScore, xpReward, drawCount, quizId);
                        if (changed == 0) badRequest("Uma avaliação informada não existe mais. Atualize a página e tente novamente.");
                    }
                    quiz.put("id", quizId);
                    keptQuizIds.add(quizId);

                    List<Map<String, Object>> questionInput = maps(quiz.get("questions"));
                    if (questionInput.isEmpty()) badRequest("A avaliação final precisa ter ao menos uma questão.");
                    jdbc.update("UPDATE questions SET order_index = -id WHERE quiz_id = ?", quizId);
                    for (int questionIndex = 0; questionIndex < questionInput.size(); questionIndex++) {
                        Map<String, Object> question = questionInput.get(questionIndex);
                        String statement = required(question, "statement", "O enunciado da questão é obrigatório.", 4000);
                        List<String> options = strings(question.get("options"));
                        if (options.size() < 2 || options.size() > 6 || options.stream().anyMatch(String::isBlank)) {
                            badRequest("Cada questão precisa ter de duas a seis alternativas preenchidas.");
                        }
                        int correctOption = integer(question.get("correct_option"), -1);
                        if (correctOption < 0 || correctOption >= options.size()) badRequest("Selecione uma alternativa correta válida.");
                        String questionSlug = optional(question.get("question_slug"));
                        if (questionSlug.isBlank()) questionSlug = "questao-" + UUID.randomUUID();
                        String explanation = optional(question.get("explanation"));
                        String correctFeedback = fallback(optional(question.get("feedback_correct")), explanation);
                        String incorrectFeedback = fallback(optional(question.get("feedback_incorrect")), explanation);
                        long questionId = number(question.get("id"));
                        String optionsJson = writeJson(options);
                        if (questionId == 0) {
                            questionId = insert("INSERT INTO questions (quiz_id, question_slug, order_index, statement, options_json, " +
                                            "correct_option, explanation, feedback_correct, feedback_incorrect) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?) RETURNING id",
                                    quizId, questionSlug, questionIndex + 1, statement, optionsJson, correctOption, explanation,
                                    correctFeedback, incorrectFeedback);
                        } else {
                            int changed = jdbc.update("UPDATE questions SET quiz_id = ?, question_slug = ?, order_index = ?, statement = ?, " +
                                            "options_json = ?, correct_option = ?, explanation = ?, feedback_correct = ?, feedback_incorrect = ? WHERE id = ?",
                                    quizId, questionSlug, questionIndex + 1, statement, optionsJson, correctOption, explanation,
                                    correctFeedback, incorrectFeedback, questionId);
                            if (changed == 0) badRequest("Uma questão informada não existe mais. Atualize a página e tente novamente.");
                        }
                        question.put("id", questionId);
                        question.put("question_slug", questionSlug);
                        keptQuestionIds.add(questionId);
                    }
                    // A edição do conteúdo pode alterar alternativas e gabaritos de questões já sorteadas.
                    jdbc.update("DELETE FROM quiz_question_draws WHERE quiz_id = ?", quizId);
                }
            }
        }

        deleteMissing("questions", oldQuestionIds, keptQuestionIds);
        deleteMissing("quizzes", oldQuizIds, keptQuizIds);
        deleteMissing("lesson_sections", oldSectionIds, keptSectionIds);
        deleteMissing("lessons", oldLessonIds, keptLessonIds);
        deleteMissing("modules", oldModuleIds, keptModuleIds);
        return ResponseEntity.ok(Map.of("saved", true));
    }

    private boolean isAdmin(HttpServletRequest request) {
        if (request.getCookies() == null) return false;
        for (Cookie cookie : request.getCookies()) {
            if (!"pln_session".equals(cookie.getName())) continue;
            try {
                Claims claims = jwtService.parseToken(cookie.getValue());
                return users.findByEmail(claims.getSubject()).map(User::getRole).orElse(null) == Role.ADMIN;
            } catch (Exception ignored) {
                return false;
            }
        }
        return false;
    }

    private ResponseEntity<?> forbidden() {
        return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("error", "Acesso permitido apenas para administradores."));
    }

    private Set<Long> ids(String sql) {
        return new HashSet<>(jdbc.queryForList(sql, Long.class));
    }

    private void deleteMissing(String table, Set<Long> oldIds, Set<Long> keptIds) {
        for (Long id : oldIds) if (!keptIds.contains(id)) jdbc.update("DELETE FROM " + table + " WHERE id = ?", id);
    }

    private long insert(String sql, Object... args) {
        Long id = jdbc.queryForObject(sql, Long.class, args);
        if (id == null) throw new IllegalStateException("O banco não retornou o identificador criado.");
        return id;
    }

    private List<String> parseOptions(String json) {
        try {
            return objectMapper.readValue(json, new TypeReference<List<String>>() {});
        } catch (JsonProcessingException e) {
            throw new IllegalStateException("As alternativas de uma questão estão inválidas.", e);
        }
    }

    private String writeJson(Object value) {
        try {
            return objectMapper.writeValueAsString(value);
        } catch (JsonProcessingException e) {
            throw new IllegalArgumentException("Não foi possível preparar o conteúdo da avaliação.", e);
        }
    }

    @SuppressWarnings("unchecked")
    private List<Map<String, Object>> maps(Object value) {
        if (!(value instanceof List<?> list)) return new ArrayList<>();
        List<Map<String, Object>> result = new ArrayList<>();
        for (Object item : list) {
            if (!(item instanceof Map<?, ?> map)) badRequest("A estrutura do currículo está inválida.");
            result.add((Map<String, Object>) item);
        }
        return result;
    }

    @SuppressWarnings("unchecked")
    private Map<String, Object> objectMap(Object value) {
        return value instanceof Map<?, ?> map ? (Map<String, Object>) map : null;
    }

    private List<String> strings(Object value) {
        if (!(value instanceof List<?> list)) return List.of();
        return list.stream().map(item -> item == null ? "" : item.toString().trim()).toList();
    }

    private String required(Map<String, Object> source, String key, String message, int max) {
        String value = optional(source.get(key)).trim();
        if (value.isEmpty() || value.length() > max) badRequest(message);
        return value;
    }

    private String slug(Object value) {
        String slug = optional(value).trim();
        if (slug.length() > 120 || !SLUG_PATTERN.matcher(slug).matches()) {
            badRequest("Use um identificador em minúsculas com letras, números e hífens.");
        }
        return slug;
    }

    private String text(Map<String, Object> source, String key) {
        return optional(source.get(key));
    }

    private String optionalUrl(Object value) {
        String url = optional(value).trim();
        if (url.isEmpty()) return null;
        if (!(url.startsWith("https://") || url.startsWith("http://"))) badRequest("Links de vídeo e material devem começar com http:// ou https://.");
        return url;
    }

    private String optional(Object value) {
        return value == null ? "" : value.toString();
    }

    private String fallback(String value, String defaultValue) {
        return value.isBlank() ? defaultValue : value;
    }

    private long number(Object value) {
        return value instanceof Number number ? number.longValue() : 0;
    }

    private int integer(Object value, int fallback) {
        return value instanceof Number number ? number.intValue() : fallback;
    }

    private boolean bool(Object value, boolean fallback) {
        return value instanceof Boolean bool ? bool : fallback;
    }

    private void badRequest(String message) {
        throw new ResponseStatusException(HttpStatus.BAD_REQUEST, message);
    }
}
