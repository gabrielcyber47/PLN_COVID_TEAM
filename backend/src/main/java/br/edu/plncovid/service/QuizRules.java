package br.edu.plncovid.service;

import java.security.SecureRandom;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/** Regras puras do quiz, sem dependência do frontend ou banco. */
public final class QuizRules {
    private static final SecureRandom RANDOM = new SecureRandom();
    private QuizRules() {}

    public static List<Long> draw(List<Long> pool, int size, List<Long> previous) {
        List<Long> shuffled = new ArrayList<>(pool);
        Collections.shuffle(shuffled, RANDOM);
        List<Long> result = new ArrayList<>(shuffled.subList(0, size));
        // Se houver questões excedentes, não repetir exatamente o conjunto anterior.
        if (size > 0 && size < pool.size() && new HashSet<>(result).equals(new HashSet<>(previous))) {
            result.set(RANDOM.nextInt(size), shuffled.get(size));
        } else if (size > 1 && result.equals(previous)) {
            Collections.swap(result, 0, 1);
        }
        return result;
    }

    public static boolean isValidDraw(List<Long> drawn, List<Long> pool, int size) {
        Set<Long> unique = new HashSet<>(drawn);
        return size > 0 && drawn.size() == size && unique.size() == size && new HashSet<>(pool).containsAll(unique);
    }

    public static boolean validOption(Number selected, int optionCount) {
        double value = selected.doubleValue();
        return Double.isFinite(value) && value == Math.floor(value) && value >= 0 && value < optionCount;
    }

    public static int score(int correct, int total) {
        return Math.round(correct * 100.0f / total);
    }

    public static int requiredCorrect(int minimum, int total) {
        for (int correct = 0; correct <= total; correct++) {
            if (score(correct, total) >= minimum) return correct;
        }
        return total;
    }
}
