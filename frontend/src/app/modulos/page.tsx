"use client";

import { useCallback, useEffect, useMemo, useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { ArrowLeft, ArrowRight, BookOpen, CheckCircle2, CircleHelp, Code2, FlaskConical, LoaderCircle, RotateCcw, Trophy } from "lucide-react";
import { apiFetch, getCurrentUser, UserProfile } from "@/lib/api";

type ModuleItem = { id: number; order_index: number; slug: string; title: string; description: string };
type LessonItem = {
  id: number; module_id: number; order_index: number; slug: string; title: string; objectives: string;
  concept_md: string; algorithm_md: string; covid_example_md: string; interpretation_md: string; references_md: string;
  video_url?: string | null; materials_url?: string | null;
};
type SectionItem = { id: number; lesson_id: number; order_index: number; title: string; content_md: string; python_code: string; exercise_md: string };
type QuestionItem = { id: number; statement: string; options: string[] };
type QuizItem = { id: number; lesson_id: number; slug: string; title: string; min_score: number; xp_reward: number; question_pool_size?: number; drawToken: string; questions: QuestionItem[] };
type AssessmentAttempt = { quiz_id: number; score: number; passed: boolean; completed_at: string };
type CurriculumResponse = { modules: ModuleItem[]; lessons: LessonItem[]; sections: SectionItem[]; quizzes: QuizItem[]; completedLessonIds: number[]; assessmentAttempts: AssessmentAttempt[] };
type AssessmentResult = {
  passed: boolean; completed: boolean; alreadyCompleted: boolean; score: number; minScore: number;
  correctCount: number; questionCount: number; missingCorrect: number; xpAwarded: number; xp: number; level: number;
  message: string; feedback: { questionId: number; correct: boolean; correctOption: number; message: string }[];
  nextQuestions?: QuestionItem[]; nextDrawToken: string;
};
type GradedAssessment = AssessmentResult & { gradedQuestions: QuestionItem[] };

function getLabOperation(slug: string): string | null {
  if (/sentiment|sentimento|polaridade/.test(slug)) return "sentiment";
  if (/entidade|ner/.test(slug)) return "ner";
  if (/topico|lda|modelagem/.test(slug)) return "topics";
  if (/classific/.test(slug)) return "classification";
  if (/tf.?idf|vetoriz|representacao/.test(slug)) return "tfidf";
  if (/similar/.test(slug)) return "similarity";
  if (/frequ|termo/.test(slug)) return "frequency";
  if (/token|stopword|preprocess/.test(slug)) return "preprocess";
  return null;
}

export default function ModulosPage() {
  const router = useRouter();
  const [user, setUser] = useState<UserProfile | null>(null);
  const [modules, setModules] = useState<ModuleItem[]>([]);
  const [lessons, setLessons] = useState<LessonItem[]>([]);
  const [sections, setSections] = useState<SectionItem[]>([]);
  const [quizzes, setQuizzes] = useState<QuizItem[]>([]);
  const [completedIds, setCompletedIds] = useState<number[]>([]);
  const [assessmentAttempts, setAssessmentAttempts] = useState<AssessmentAttempt[]>([]);
  const [selectedLessonId, setSelectedLessonId] = useState<number | null>(null);
  const [answers, setAnswers] = useState<Record<number, number>>({});
  const [assessment, setAssessment] = useState<GradedAssessment | null>(null);
  const [loading, setLoading] = useState(true);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const loadCurriculum = useCallback(async () => {
    const currentUser = await getCurrentUser();
    if (!currentUser) {
      router.replace("/login");
      return;
    }
    const data = await apiFetch<CurriculumResponse>("/student/modules");
    setUser(currentUser);
    setModules(data.modules);
    setLessons(data.lessons);
    setSections(data.sections);
    setQuizzes(data.quizzes);
    setCompletedIds(data.completedLessonIds);
    setAssessmentAttempts(data.assessmentAttempts ?? []);
    const requestedId = Number(new URLSearchParams(window.location.search).get("lesson"));
    const initial = data.lessons.find((lesson) => lesson.id === requestedId)
      ?? data.lessons.find((lesson) => !data.completedLessonIds.includes(lesson.id))
      ?? data.lessons[0];
    setSelectedLessonId(initial?.id ?? null);
  }, [router]);

  useEffect(() => {
    let active = true;
    void loadCurriculum().catch((cause) => {
      if (active) setError(cause instanceof Error ? cause.message : "Não foi possível carregar os módulos.");
    }).finally(() => {
      if (active) setLoading(false);
    });
    return () => { active = false; };
  }, [loadCurriculum]);

  const selectedLesson = lessons.find((lesson) => lesson.id === selectedLessonId) ?? null;
  const selectedModule = selectedLesson ? modules.find((module) => module.id === selectedLesson.module_id) : null;
  const selectedSections = useMemo(
    () => sections.filter((section) => section.lesson_id === selectedLessonId).sort((a, b) => a.order_index - b.order_index),
    [sections, selectedLessonId],
  );
  const selectedQuiz = quizzes.find((quiz) => quiz.lesson_id === selectedLessonId) ?? null;
  const previousAttempt = selectedQuiz ? assessmentAttempts.find((attempt) => attempt.quiz_id === selectedQuiz.id) : undefined;
  const courseProgress = lessons.length ? Math.round((completedIds.length / lessons.length) * 100) : 0;
  const feedbackByQuestion = new Map(assessment?.feedback.map((item) => [item.questionId, item]) ?? []);
  // Depois do envio, a tela continua mostrando as questões corrigidas; o próximo sorteio já fica no quiz.
  const displayedQuestions = assessment?.gradedQuestions ?? selectedQuiz?.questions ?? [];
  const questionPoolSize = selectedQuiz?.question_pool_size ?? 0;

  function selectLesson(lessonId: number) {
    if (submitting) return;
    setSelectedLessonId(lessonId);
    setAnswers({});
    setAssessment(null);
    setError(null);
    window.history.replaceState(null, "", `/modulos?lesson=${lessonId}`);
  }

  function startNewAttempt() {
    setAnswers({});
    setAssessment(null);
    setError(null);
    document.getElementById("assessment-heading")?.scrollIntoView({ behavior: "smooth", block: "start" });
  }

  async function submitAssessment() {
    if (!selectedLesson || !selectedQuiz || submitting) return;
    if (Object.keys(answers).length !== selectedQuiz.questions.length) {
      setError("Responda todas as questões antes de enviar.");
      return;
    }
    setSubmitting(true);
    setError(null);
    try {
      const result = await apiFetch<AssessmentResult>(`/student/lessons/${selectedLesson.id}/assessment/submit`, {
        method: "POST",
        body: JSON.stringify({ drawToken: selectedQuiz.drawToken, answers: Object.fromEntries(Object.entries(answers).map(([id, value]) => [String(id), value])) }),
      });
      setAssessment({ ...result, gradedQuestions: selectedQuiz.questions });
      const nextQuestions = result.nextQuestions;
      if (nextQuestions && nextQuestions.length > 0) {
        setQuizzes((previous) => previous.map((quiz) => quiz.id === selectedQuiz.id ? { ...quiz, questions: nextQuestions, drawToken: result.nextDrawToken } : quiz));
      }
      setAssessmentAttempts((previous) => [{ quiz_id: selectedQuiz.id, score: result.score, passed: result.passed, completed_at: new Date().toISOString() }, ...previous.filter((attempt) => attempt.quiz_id !== selectedQuiz.id)]);
      if (result.completed) setCompletedIds((previous) => previous.includes(selectedLesson.id) ? previous : [...previous, selectedLesson.id]);
      setUser((previous) => previous ? { ...previous, xp: result.xp, level: result.level } : previous);
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : "Não foi possível registrar a avaliação.");
    } finally {
      setSubmitting(false);
    }
  }

  if (loading) return <div className="mx-auto max-w-7xl px-4 py-20 text-center text-sm text-slate-600 dark:text-slate-300" role="status">Carregando módulos e aulas…</div>;
  if (!user) return null;

  return (
    <div className="mx-auto max-w-7xl px-4 py-8 sm:px-6 lg:px-8">
      <header className="rounded-3xl bg-navy-900 p-6 text-white shadow-lg dark:bg-[#0b0b2b] sm:p-8">
        <div className="flex flex-wrap items-start justify-between gap-5">
          <div>
            <Link href="/dashboard" className="inline-flex items-center gap-2 text-sm text-orange-200 hover:text-white"><ArrowLeft className="h-4 w-4" /> Minha área</Link>
            <p className="mt-5 text-xs font-bold uppercase tracking-[0.16em] text-orange-200">Trilha de aprendizagem</p>
            <h1 className="mt-2 text-2xl font-bold sm:text-3xl">Mineração de Texto e PLN</h1>
            <p className="mt-2 max-w-2xl text-sm leading-6 text-white/75">Estude cada etapa, pratique com exemplos em Python e conclua a aula ao atingir a pontuação mínima do quiz final.</p>
          </div>
          <div className="rounded-2xl border border-white/15 bg-white/10 px-5 py-4 text-right">
            <p className="text-xs text-white/70">Seu progresso</p>
            <p className="mt-1 text-2xl font-bold">{user.xp} XP</p>
            <p className="text-xs text-white/70">{completedIds.length}/{lessons.length} aulas · {courseProgress}%</p>
          </div>
        </div>
        <div className="mt-5 h-2 overflow-hidden rounded-full bg-white/15" role="progressbar" aria-label="Progresso do curso" aria-valuemin={0} aria-valuemax={100} aria-valuenow={courseProgress}>
          <div className="h-full rounded-full bg-tech-500 transition-all" style={{ width: `${courseProgress}%` }} />
        </div>
      </header>

      {error && <div className="mt-5 rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-800 dark:border-red-900 dark:bg-red-950/40 dark:text-red-200" role="alert">{error} <button type="button" onClick={() => window.location.reload()} className="ml-2 underline">Recarregar página</button></div>}

      <div className="mt-7 grid items-start gap-6 lg:grid-cols-[320px_minmax(0,1fr)]">
        <aside className="space-y-4" aria-label="Módulos e aulas">
          {modules.map((module) => {
            const moduleLessons = lessons.filter((lesson) => lesson.module_id === module.id).sort((a, b) => a.order_index - b.order_index);
            const done = moduleLessons.filter((lesson) => completedIds.includes(lesson.id)).length;
            return (
              <section key={module.id} className="overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-sm dark:border-slate-800 dark:bg-navy-800">
                <div className="border-b border-slate-100 p-4 dark:border-slate-700">
                  <div className="flex items-center justify-between gap-3">
                    <h2 className="text-sm font-bold text-navy-900 dark:text-white">{module.title}</h2>
                    <span className="shrink-0 text-xs text-slate-500">{done}/{moduleLessons.length}</span>
                  </div>
                  <p className="mt-1 text-xs leading-5 text-slate-600 dark:text-slate-300">{module.description}</p>
                </div>
                <ol className="space-y-1 p-2">
                  {moduleLessons.length === 0 && <li className="px-3 py-2 text-xs text-slate-500">Aulas ainda não publicadas.</li>}
                  {moduleLessons.map((lesson) => {
                    const isSelected = selectedLessonId === lesson.id;
                    const isDone = completedIds.includes(lesson.id);
                    return (
                      <li key={lesson.id}>
                        <button type="button" onClick={() => selectLesson(lesson.id)} disabled={submitting} className={`flex w-full items-start gap-2 rounded-xl px-3 py-2.5 text-left text-sm transition ${isSelected ? "bg-orange-50 text-navy-900 dark:bg-tech-500/15 dark:text-white" : "text-slate-700 hover:bg-slate-50 dark:text-slate-200 dark:hover:bg-navy-900"}`}>
                          {isDone ? <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-green-600" /> : <BookOpen className="mt-0.5 h-4 w-4 shrink-0 text-tech-600" />}
                          <span className="min-w-0"><span className="block font-medium">{lesson.title}</span><span className="text-xs text-slate-500 dark:text-slate-400">Aula {lesson.order_index}{isDone ? " · Concluída" : ""}</span></span>
                        </button>
                      </li>
                    );
                  })}
                </ol>
              </section>
            );
          })}
        </aside>

        <main className="min-w-0">
          {!selectedLesson ? (
            <section className="rounded-2xl border border-dashed border-slate-300 bg-white p-10 text-center dark:border-slate-700 dark:bg-navy-800">
              <BookOpen className="mx-auto h-9 w-9 text-tech-600" />
              <h2 className="mt-3 font-semibold">Ainda não há aulas publicadas</h2>
              <p className="mt-2 text-sm text-slate-600 dark:text-slate-300">Os módulos e as aulas aparecerão aqui quando forem publicados.</p>
            </section>
          ) : (
            <>
              <article className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800 sm:p-7">
                <p className="text-xs font-bold uppercase tracking-[0.15em] text-tech-600">{selectedModule?.title ?? "Aula"} · Aula {selectedLesson.order_index}</p>
                <h2 className="mt-2 text-2xl font-bold text-navy-900 dark:text-white">{selectedLesson.title}</h2>
                {selectedLesson.objectives && <div className="mt-5 rounded-xl bg-orange-50 p-4 text-sm leading-6 text-navy-900 dark:bg-tech-500/10 dark:text-white"><strong>Objetivos de aprendizagem:</strong> {selectedLesson.objectives}</div>}

                {selectedSections.length > 0 ? (
                  <div className="mt-6 space-y-5">
                    {selectedSections.map((section) => (
                      <section key={section.id} className="border-t border-slate-100 pt-5 dark:border-slate-700">
                        <h3 className="text-lg font-semibold text-navy-900 dark:text-white">{section.order_index}. {section.title}</h3>
                        {section.content_md && <p className="mt-2 whitespace-pre-wrap text-sm leading-7 text-slate-700 dark:text-slate-200">{section.content_md}</p>}
                        {section.python_code && <div className="mt-4 overflow-hidden rounded-xl border border-slate-700 bg-[#101124]"><div className="flex items-center gap-2 border-b border-white/10 px-4 py-2 text-xs font-semibold text-orange-200"><Code2 className="h-4 w-4" /> Exemplo Python</div><pre className="overflow-x-auto p-4 text-xs leading-6 text-slate-100"><code>{section.python_code}</code></pre></div>}
                        {section.exercise_md && <div className="mt-4 rounded-xl border border-tech-600/20 bg-slate-50 p-4 text-sm leading-6 text-slate-700 dark:bg-navy-900 dark:text-slate-200"><strong className="text-navy-900 dark:text-white">Pratique:</strong> {section.exercise_md}</div>}
                      </section>
                    ))}
                  </div>
                ) : (
                  <div className="mt-6 space-y-4 text-sm leading-7 text-slate-700 dark:text-slate-200">
                    {selectedLesson.concept_md && <p>{selectedLesson.concept_md}</p>}
                    {selectedLesson.algorithm_md && <p><strong>Etapas:</strong> {selectedLesson.algorithm_md}</p>}
                    {selectedLesson.covid_example_md && <p><strong>Exemplo COVID-19:</strong> {selectedLesson.covid_example_md}</p>}
                    {selectedLesson.interpretation_md && <p><strong>Interpretação:</strong> {selectedLesson.interpretation_md}</p>}
                    {selectedLesson.references_md && <p><strong>Referências:</strong> {selectedLesson.references_md}</p>}
                  </div>
                )}
                {selectedLesson.references_md && selectedSections.length > 0 && <details className="mt-5 rounded-xl bg-slate-50 p-4 dark:bg-navy-900"><summary className="cursor-pointer text-sm font-semibold">Referências e leitura complementar</summary><p className="mt-3 whitespace-pre-wrap text-sm leading-6 text-slate-600 dark:text-slate-300">{selectedLesson.references_md}</p></details>}
                <div className="mt-6 flex flex-wrap items-center justify-between gap-3 rounded-xl border border-tech-600/20 bg-orange-50 p-4 dark:bg-tech-600/10"><div><p className="text-sm font-bold text-navy-900 dark:text-white">Pronto para praticar?</p><p className="mt-1 text-xs leading-5 text-slate-600 dark:text-slate-300">Abra o laboratório com esta aula vinculada, execute a técnica e analise os resultados.</p></div><Link href={`/laboratorio?lesson=${selectedLesson.id}${getLabOperation(selectedLesson.slug) ? `&operacao=${getLabOperation(selectedLesson.slug)}` : ""}`} className="inline-flex items-center gap-2 rounded-lg bg-tech-600 px-4 py-2.5 text-sm font-semibold text-white transition hover:bg-tech-500"><FlaskConical className="h-4 w-4" /> Abrir prática no laboratório</Link></div>
              </article>

              <section className="mt-6 rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800 sm:p-7" aria-labelledby="assessment-heading">
                <div className="flex flex-wrap items-start justify-between gap-4">
                  <div className="flex items-start gap-3"><span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-orange-100 text-tech-600 dark:bg-tech-600/15"><Trophy className="h-5 w-5" /></span><div><h2 id="assessment-heading" className="text-lg font-bold text-navy-900 dark:text-white">Kahoot — Avaliação final</h2><p className="mt-1 text-sm text-slate-600 dark:text-slate-300">{selectedQuiz ? `${selectedQuiz.questions.length} questões${questionPoolSize > selectedQuiz.questions.length ? ` sorteadas de ${questionPoolSize}` : ""} · aprovação com ${selectedQuiz.min_score}% · vale ${selectedQuiz.xp_reward} XP` : "Esta aula ainda não possui avaliação publicada."}</p></div></div>
                  {completedIds.includes(selectedLesson.id) && <span className="inline-flex items-center gap-1.5 rounded-full bg-green-50 px-3 py-1.5 text-xs font-semibold text-green-700 dark:bg-green-900/25 dark:text-green-300"><CheckCircle2 className="h-4 w-4" /> Aula concluída</span>}
                </div>

                {selectedQuiz && selectedQuiz.questions.length > 0 && (
                  <div className="mt-6 space-y-5">
                    {!assessment && previousAttempt && <p className="rounded-lg bg-slate-50 px-4 py-3 text-sm text-slate-600 dark:bg-navy-900 dark:text-slate-300">Última tentativa salva: <strong>{previousAttempt.score}%</strong> · {previousAttempt.passed ? "aprovada" : "precisa de nova tentativa"}.</p>}
                    {displayedQuestions.map((question, questionIndex) => {
                      const feedback = feedbackByQuestion.get(question.id);
                      return (
                        <fieldset key={question.id} className="rounded-xl border border-slate-200 p-4 dark:border-slate-700 sm:p-5">
                          <legend className="max-w-full px-1 text-sm font-semibold leading-6 text-navy-900 dark:text-white">{questionIndex + 1}. {question.statement}</legend>
                          <div className="mt-2 space-y-2">
                            {question.options.map((option, optionIndex) => {
                              const selected = answers[question.id] === optionIndex;
                              const isCorrect = feedback?.correctOption === optionIndex;
                              const isWrong = feedback && selected && !feedback.correct;
                              return (
                                <label key={`${question.id}-${optionIndex}`} className={`flex cursor-pointer items-start gap-3 rounded-lg border p-3 text-sm transition ${isCorrect ? "border-green-500 bg-green-50 dark:bg-green-900/20" : isWrong ? "border-red-400 bg-red-50 dark:bg-red-900/20" : selected ? "border-tech-600 bg-orange-50 dark:bg-tech-500/10" : "border-slate-200 hover:border-tech-400 dark:border-slate-700"}`}>
                                  <input type="radio" name={`question-${question.id}`} value={optionIndex} checked={selected} disabled={!!assessment || submitting} onChange={() => setAnswers((previous) => ({ ...previous, [question.id]: optionIndex }))} className="mt-0.5 accent-tech-600" />
                                  <span className="flex-1">{String.fromCharCode(65 + optionIndex)}. {option}</span>{isCorrect && <span className="text-xs font-semibold text-green-700 dark:text-green-300">Correta</span>}{isWrong && <span className="text-xs font-semibold text-red-700 dark:text-red-300">Sua resposta</span>}
                                </label>
                              );
                            })}
                          </div>
                          {feedback && <p className={`mt-3 rounded-lg p-3 text-sm leading-6 ${feedback.correct ? "bg-green-50 text-green-800 dark:bg-green-900/20 dark:text-green-200" : "bg-amber-50 text-amber-900 dark:bg-amber-900/20 dark:text-amber-200"}`} role="status">{feedback.correct ? "Correto. " : "Revise. "}{feedback.message}</p>}
                        </fieldset>
                      );
                    })}

                    {assessment && <div className={`rounded-xl p-4 text-sm ${assessment.passed ? "bg-green-50 text-green-800 dark:bg-green-900/25 dark:text-green-200" : "bg-amber-50 text-amber-900 dark:bg-amber-900/25 dark:text-amber-200"}`} role="status"><p className="font-bold">{assessment.passed ? "Avaliação aprovada" : "Ainda falta pontuação para concluir"} · {assessment.score}%</p><p className="mt-1">{assessment.message} Você acertou {assessment.correctCount} de {assessment.questionCount}; precisa de {assessment.minScore}%. {!assessment.passed && `Faltaram ${assessment.missingCorrect} acerto(s) para atingir a nota mínima. `}{assessment.xpAwarded > 0 ? `Você recebeu ${assessment.xpAwarded} XP.` : assessment.alreadyCompleted ? "Esta aula já estava concluída; nenhum XP foi duplicado." : "Revise o conteúdo e tente novamente."}</p></div>}

                    <div className="flex flex-wrap items-center gap-3">
                      {!assessment ? (
                        <button type="button" onClick={() => void submitAssessment()} disabled={submitting || Object.keys(answers).length !== selectedQuiz.questions.length} className="inline-flex items-center gap-2 rounded-lg bg-tech-600 px-5 py-3 text-sm font-semibold text-white transition hover:bg-tech-500 disabled:cursor-not-allowed disabled:opacity-50">{submitting ? <><LoaderCircle className="h-4 w-4 animate-spin" /> Corrigindo…</> : <>Enviar avaliação <ArrowRight className="h-4 w-4" /></>}</button>
                      ) : !assessment.passed ? (
                        <button type="button" onClick={startNewAttempt} className="inline-flex items-center gap-2 rounded-lg border border-tech-600 px-5 py-3 text-sm font-semibold text-tech-700 hover:bg-orange-50 dark:text-orange-300 dark:hover:bg-navy-900"><RotateCcw className="h-4 w-4" /> Tentar novamente</button>
                      ) : (
                        <button type="button" onClick={startNewAttempt} className="inline-flex items-center gap-2 rounded-lg border border-tech-600 px-5 py-3 text-sm font-semibold text-tech-700 hover:bg-orange-50 dark:text-orange-300 dark:hover:bg-navy-900"><RotateCcw className="h-4 w-4" /> Refazer avaliação</button>
                      )}
                      <span className="text-xs text-slate-500 dark:text-slate-400">{assessment ? `Nova tentativa: ${selectedQuiz.questions.length} questões sorteadas novamente.` : `${Object.keys(answers).length}/${selectedQuiz.questions.length} respondidas`}</span>
                    </div>
                  </div>
                )}
                {selectedQuiz && selectedQuiz.questions.length === 0 && <p className="mt-5 rounded-lg bg-amber-50 p-4 text-sm text-amber-900 dark:bg-amber-900/20 dark:text-amber-200"><CircleHelp className="mr-2 inline h-4 w-4" />A avaliação está sendo preparada.</p>}
              </section>
            </>
          )}
        </main>
      </div>
    </div>
  );
}
