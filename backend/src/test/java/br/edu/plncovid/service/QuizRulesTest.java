package br.edu.plncovid.service;

import org.junit.jupiter.api.Test;
import java.util.HashSet;
import java.util.List;
import java.util.stream.LongStream;
import static org.junit.jupiter.api.Assertions.*;

class QuizRulesTest {
    @Test void drawChangesSubsetAndNeverDuplicatesQuestions() {
        List<Long> pool = LongStream.rangeClosed(1, 20).boxed().toList();
        List<Long> last = List.of();
        for (int i = 0; i < 200; i++) {
            List<Long> next = QuizRules.draw(pool, 10, last);
            assertTrue(QuizRules.isValidDraw(next, pool, 10));
            assertNotEquals(new HashSet<>(last), new HashSet<>(next));
            last = next;
        }
    }
    @Test void smallPoolUsesAllQuestionsAndCanChangeOrder() {
        List<Long> pool = List.of(1L, 2L);
        assertEquals(List.of(2L, 1L), QuizRules.draw(pool, 2, pool));
        assertEquals(List.of(1L), QuizRules.draw(List.of(1L), 1, List.of(1L)));
        assertFalse(QuizRules.isValidDraw(List.of(1L, 1L), pool, 2));
        assertFalse(QuizRules.isValidDraw(List.of(1L, 3L), pool, 2));
    }
    @Test void scoreAndMissingAnswersUseSameThreshold() {
        assertEquals(70, QuizRules.score(7, 10));
        assertEquals(60, QuizRules.score(6, 10));
        assertEquals(7, QuizRules.requiredCorrect(70, 10));
        assertEquals(3, QuizRules.requiredCorrect(70, 3));
        assertEquals(2, QuizRules.requiredCorrect(67, 3));
    }
    @Test void rejectsFractionalAndInvalidOptions() {
        assertTrue(QuizRules.validOption(0, 4));
        assertTrue(QuizRules.validOption(3, 4));
        assertFalse(QuizRules.validOption(1.5, 4));
        assertFalse(QuizRules.validOption(-1, 4));
        assertFalse(QuizRules.validOption(4, 4));
        assertFalse(QuizRules.validOption(Double.NaN, 4));
        assertFalse(QuizRules.validOption(4294967296L, 4));
    }
}
