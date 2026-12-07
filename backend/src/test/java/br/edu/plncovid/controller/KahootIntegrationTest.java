package br.edu.plncovid.controller;

import br.edu.plncovid.security.JwtService;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import jakarta.servlet.http.Cookie;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Executar SOMENTE com PostgreSQL local de teste. As fixtures são revertidas ao terminar. */
@SpringBootTest
@AutoConfigureMockMvc
@Transactional
@EnabledIfEnvironmentVariable(named = "KAHOOT_DB_TEST", matches = "true")
class KahootIntegrationTest {
    @Autowired MockMvc mvc;
    @Autowired JdbcTemplate jdbc;
    @Autowired JwtService jwt;
    @Autowired ObjectMapper json;

    @Test void failureApprovalRetryReplayAndSession() throws Exception {
        String suffix = UUID.randomUUID().toString();
        String email = "kahoot-" + suffix + "@example.invalid";
        Long user = jdbc.queryForObject("INSERT INTO users (name,email,role) VALUES ('Teste',?,'STUDENT') RETURNING id", Long.class, email);
        String otherEmail = "other-" + suffix + "@example.invalid";
        jdbc.update("INSERT INTO users (name,email,role) VALUES ('Outro',?,'STUDENT')", otherEmail);
        Cookie session = new Cookie("pln_session", jwt.generateToken(email, "STUDENT"));
        Cookie other = new Cookie("pln_session", jwt.generateToken(otherEmail, "STUDENT"));
        Long module = jdbc.queryForObject("INSERT INTO modules (order_index,slug,title,description) VALUES (999,?,'Teste','Teste') RETURNING id", Long.class, suffix);
        Long lesson = jdbc.queryForObject("INSERT INTO lessons (module_id,order_index,slug,title,objectives,concept_md,algorithm_md,covid_example_md,interpretation_md,references_md) VALUES (?,1,?,'Teste','','','','','','') RETURNING id", Long.class, module, suffix);
        Long quiz = jdbc.queryForObject("INSERT INTO quizzes (module_id,lesson_id,slug,title,min_score,xp_reward,questions_per_attempt) VALUES (?,?,?,'Teste',70,50,10) RETURNING id", Long.class, module, lesson, suffix);
        for (int i = 1; i <= 20; i++) {
            jdbc.update("INSERT INTO questions (quiz_id,question_slug,order_index,statement,options_json,correct_option,explanation) VALUES (?,?,?,?,?,0,'Resposta A')", quiz, "q-" + i, i, "Pergunta " + i, "[\"A\",\"B\",\"C\",\"D\"]");
        }
        String path = "/api/student/lessons/" + lesson + "/assessment/submit";
        mvc.perform(get("/api/student/modules")).andExpect(status().isUnauthorized());
        mvc.perform(post(path).contentType("application/json").content("{}")).andExpect(status().isUnauthorized());
        mvc.perform(post("/api/student/lessons/" + lesson + "/complete").cookie(session)).andExpect(status().isConflict());
        JsonNode first = quizFrom(curriculum(session), quiz);
        assertEquals(10, first.path("questions").size());
        assertEquals(first, quizFrom(curriculum(session), quiz));
        Set<Long> ids = ids(first.path("questions"));
        assertEquals(10, ids.size());
        for (JsonNode q : first.path("questions")) {
            assertFalse(q.has("correct_option")); assertFalse(q.has("correctOption"));
            assertFalse(q.has("explanation")); assertFalse(q.has("feedback_correct")); assertFalse(q.has("order_index"));
        }
        mvc.perform(post(path).cookie(session).contentType("application/json").content(json.writeValueAsString(Map.of("drawToken", first.path("drawToken").asText(), "answers", Map.of())))).andExpect(status().isBadRequest());
        String wrong = payload(first, 1);
        quizFrom(curriculum(other), quiz);
        mvc.perform(post(path).cookie(other).contentType("application/json").content(wrong)).andExpect(status().isConflict());
        JsonNode failed = submit(path, session, wrong);
        assertFalse(failed.path("passed").asBoolean());
        assertEquals(0, failed.path("score").asInt());
        assertEquals(7, failed.path("missingCorrect").asInt());
        assertEquals(0, failed.path("xpAwarded").asInt());
        assertEquals(0, xp(user));
        assertFalse(idsOfNumbers(curriculum(session).path("completedLessonIds")).contains(lesson));
        assertEquals(0, jdbc.queryForObject("SELECT count(*) FROM user_progress WHERE user_id=? AND lesson_id=? AND completed", Integer.class, user, lesson));
        assertNotEquals(ids, ids(failed.path("nextQuestions")));
        mvc.perform(post(path).cookie(session).contentType("application/json").content(wrong)).andExpect(status().isConflict());
        JsonNode next = quizFrom(curriculum(session), quiz);
        assertEquals(failed.path("nextDrawToken"), next.path("drawToken"));
        JsonNode passed = submit(path, session, payload(next, 0));
        assertTrue(passed.path("passed").asBoolean());
        assertTrue(passed.path("completed").asBoolean());
        assertEquals(50, passed.path("xpAwarded").asInt());
        assertEquals(50, xp(user));
        JsonNode again = submit(path, session, payload(quizFrom(curriculum(session), quiz), 0));
        assertTrue(again.path("passed").asBoolean());
        assertEquals(0, again.path("xpAwarded").asInt());
        assertEquals(50, xp(user));
        JsonNode reloaded = curriculum(session);
        assertTrue(idsOfNumbers(reloaded.path("completedLessonIds")).contains(lesson));
        assertEquals(3, jdbc.queryForObject("SELECT count(*) FROM quiz_attempts WHERE user_id=? AND quiz_id=? AND draw_token IS NOT NULL AND completed_at IS NOT NULL", Integer.class, user, quiz));
        assertEquals(3, jdbc.queryForObject("SELECT count(*) FROM quiz_attempts WHERE user_id=? AND quiz_id=? AND (SELECT count(*) FROM jsonb_object_keys(answers_json::jsonb))=10", Integer.class, user, quiz));
        jdbc.update("UPDATE modules SET published=FALSE WHERE id=?", module);
        mvc.perform(post(path).cookie(session).contentType("application/json").content(payload(quizFrom(reloaded,quiz),0))).andExpect(status().isNotFound());
    }

    private int xp(long user) { return jdbc.queryForObject("SELECT xp FROM users WHERE id=?", Integer.class, user); }
    private JsonNode curriculum(Cookie session) throws Exception {
        return json.readTree(mvc.perform(get("/api/student/modules").cookie(session)).andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
    }
    private JsonNode quizFrom(JsonNode data, long id) {
        for (JsonNode q : data.path("quizzes")) if (q.path("id").asLong() == id) return q;
        throw new AssertionError("Quiz não encontrado");
    }
    private Set<Long> ids(JsonNode questions) {
        Set<Long> out = new HashSet<>(); for (JsonNode q : questions) out.add(q.path("id").asLong()); return out;
    }
    private Set<Long> idsOfNumbers(JsonNode numbers) {
        Set<Long> out = new HashSet<>(); for (JsonNode n : numbers) out.add(n.asLong()); return out;
    }
    private String payload(JsonNode quiz, int selected) throws Exception {
        Map<String,Integer> answers = new LinkedHashMap<>();
        for (JsonNode question : quiz.path("questions")) answers.put(question.path("id").asText(), selected);
        return json.writeValueAsString(Map.of("drawToken", quiz.path("drawToken").asText(), "answers", answers));
    }
    private JsonNode submit(String path, Cookie session, String body) throws Exception {
        return json.readTree(mvc.perform(post(path).cookie(session).contentType("application/json").content(body)).andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
    }
}
