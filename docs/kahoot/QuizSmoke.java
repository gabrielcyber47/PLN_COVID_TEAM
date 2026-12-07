import br.edu.plncovid.service.QuizRules;
import java.util.*;
import java.util.stream.LongStream;
public class QuizSmoke {
 public static void main(String[] args) {
  var pool=LongStream.rangeClosed(1,20).boxed().toList(); List<Long> old=List.of();
  for(int i=0;i<1000;i++) {var next=QuizRules.draw(pool,10,old); if(!QuizRules.isValidDraw(next,pool,10)||new HashSet<>(next).equals(new HashSet<>(old))) throw new AssertionError("draw"); old=next;}
  if(!QuizRules.draw(List.of(1L,2L),2,List.of(1L,2L)).equals(List.of(2L,1L))) throw new AssertionError("small pool");
  if(QuizRules.score(7,10)!=70||QuizRules.score(6,10)!=60||QuizRules.requiredCorrect(70,10)!=7||QuizRules.requiredCorrect(67,3)!=2) throw new AssertionError("score");
  if(QuizRules.validOption(1.5,4)||QuizRules.validOption(4,4)||QuizRules.validOption(-1,4)||!QuizRules.validOption(3,4)) throw new AssertionError("option");
  System.out.println("PASS: 1000 sorteios, banco pequeno, notas 60/70, limite e alternativas inválidas.");
 }
}
