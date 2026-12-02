"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import {
  Award,
  BookOpen,
  CheckCircle2,
  ChevronDown,
  ExternalLink,
  FileText,
  FlaskConical,
  LogOut,
  PlayCircle,
  Trophy,
} from "lucide-react";
import { apiFetch, getCurrentUser, logoutUser, UserProfile } from "@/lib/api";

interface ModuleItem {
  id: number;
  order_index: number;
  slug: string;
  title: string;
  description: string;
}

interface LessonItem {
  id: number;
  module_id: number;
  order_index: number;
  slug: string;
  title: string;
  objectives: string;
  concept_md: string;
  algorithm_md: string;
  covid_example_md: string;
  interpretation_md: string;
  references_md: string;
  video_url?: string | null;
  materials_url?: string | null;
}

interface RankingEntry {
  name: string;
  pictureUrl: string;
  xp: number;
  level: number;
}

interface StudentModulesResponse {
  modules: ModuleItem[];
  lessons: LessonItem[];
  completedLessonIds: number[];
}

interface CompleteLessonResponse {
  alreadyCompleted: boolean;
  xpAwarded: number;
  xp: number;
  level: number;
}

function safeWebUrl(value?: string | null): string | null {
  if (!value) return null;
  try {
    const url = new URL(value);
    return url.protocol === "https:" || url.protocol === "http:" ? url.toString() : null;
  } catch {
    return null;
  }
}

export default function DashboardPage() {
  const router = useRouter();
  const [user, setUser] = useState<UserProfile | null>(null);
  const [modules, setModules] = useState<ModuleItem[]>([]);
  const [lessons, setLessons] = useState<LessonItem[]>([]);
  const [completedIds, setCompletedIds] = useState<number[]>([]);
  const [ranking, setRanking] = useState<RankingEntry[]>([]);
  const [loading, setLoading] = useState(true);
  const [busyLessonId, setBusyLessonId] = useState<number | null>(null);
  const [savingPreference, setSavingPreference] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);

  useEffect(() => {
    let active = true;

    async function loadDashboard() {
      try {
        const currentUser = await getCurrentUser();
        if (!currentUser) {
          router.replace("/login");
          return;
        }
        const [moduleData, rankingData] = await Promise.all([
          apiFetch<StudentModulesResponse>("/student/modules"),
          apiFetch<{ ranking: RankingEntry[] }>("/student/ranking"),
        ]);
        if (!active) return;
        setUser(currentUser);
        setModules(moduleData.modules);
        setLessons(moduleData.lessons);
        setCompletedIds(moduleData.completedLessonIds);
        setRanking(rankingData.ranking);
      } catch (cause) {
        if (active) setError(cause instanceof Error ? cause.message : "Não foi possível carregar a Área do Aluno.");
      } finally {
        if (active) setLoading(false);
      }
    }

    void loadDashboard();
    return () => {
      active = false;
    };
  }, [router]);

  async function refreshRanking() {
    const result = await apiFetch<{ ranking: RankingEntry[] }>("/student/ranking");
    setRanking(result.ranking);
  }

  async function handleCompleteLesson(lessonId: number) {
    setBusyLessonId(lessonId);
    setError(null);
    setNotice(null);
    try {
      const result = await apiFetch<CompleteLessonResponse>(`/student/lessons/${lessonId}/complete`, {
        method: "POST",
      });
      setCompletedIds((previous) => previous.includes(lessonId) ? previous : [...previous, lessonId]);
      setUser((previous) => previous ? { ...previous, xp: result.xp, level: result.level } : previous);
      setNotice(result.alreadyCompleted
        ? "Esta aula já estava concluída; nenhum XP foi duplicado."
        : `Aula concluída. Você ganhou ${result.xpAwarded} XP.`);
      await refreshRanking();
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : "Não foi possível concluir a aula.");
    } finally {
      setBusyLessonId(null);
    }
  }

  async function handleToggleOptOut() {
    if (!user || savingPreference) return;
    setSavingPreference(true);
    setError(null);
    try {
      const result = await apiFetch<{ rankingOptOut: boolean }>("/student/ranking-opt-out", {
        method: "PATCH",
        body: JSON.stringify({ rankingOptOut: !user.rankingOptOut }),
      });
      setUser((previous) => previous ? { ...previous, rankingOptOut: result.rankingOptOut } : previous);
      setNotice(result.rankingOptOut
        ? "Seu nome foi ocultado do ranking. Seu XP e nível continuam sendo salvos."
        : "Sua participação no ranking foi ativada.");
      await refreshRanking();
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : "Não foi possível salvar sua preferência.");
    } finally {
      setSavingPreference(false);
    }
  }

  async function handleLogout() {
    try {
      await logoutUser();
      router.replace("/login");
      router.refresh();
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : "Não foi possível encerrar a sessão. Tente novamente.");
    }
  }

  if (loading) {
    return (
      <div className="mx-auto max-w-7xl px-4 py-20 text-center text-sm text-slate-600 dark:text-slate-300" role="status">
        Carregando sua Área do Aluno…
      </div>
    );
  }
  if (!user) return null;

  const totalLessons = lessons.length;
  const completedCount = completedIds.length;
  const courseProgress = totalLessons ? Math.round((completedCount / totalLessons) * 100) : 0;
  const xpInCurrentLevel = user.xp % 100;
  const xpToNextLevel = 100 - xpInCurrentLevel;

  return (
    <div className="mx-auto max-w-7xl px-4 py-8 sm:px-6 lg:px-8">
      <section className="overflow-hidden rounded-3xl bg-navy-900 text-white shadow-lg dark:bg-[#0b0b2b]">
        <div className="relative p-6 sm:p-8 lg:p-10">
          <div aria-hidden="true" className="absolute -right-12 -top-20 h-64 w-64 rounded-full border-[28px] border-tech-600/20 sm:h-80 sm:w-80" />
          <div className="relative flex flex-wrap items-center justify-between gap-6">
            <div className="flex items-center gap-4">
              {user.pictureUrl ? (
                <img src={user.pictureUrl} alt="" className="h-14 w-14 rounded-full border-2 border-tech-500 object-cover" />
              ) : (
                <div aria-hidden="true" className="flex h-14 w-14 items-center justify-center rounded-full bg-white/10 text-xl font-bold text-white">
                  {user.name.slice(0, 1).toUpperCase()}
                </div>
              )}
              <div>
                <p className="text-xs font-semibold uppercase tracking-[0.16em] text-orange-200">Unilins · Área do Aluno</p>
                <h1 className="mt-1 text-2xl font-bold sm:text-3xl">Olá, {user.name}</h1>
                <p className="mt-1 text-sm text-white/75">Continue sua trilha de Mineração de Texto e PLN.</p>
              </div>
            </div>
            <div className="flex flex-wrap gap-3">
              <Link href="/modulos" className="inline-flex items-center gap-2 rounded-lg border border-white/25 px-4 py-2.5 text-sm font-semibold text-white transition hover:bg-white/10 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-tech-500">
                <BookOpen className="h-4 w-4" /> Atividades
              </Link>
              <Link href="/laboratorio" className="inline-flex items-center gap-2 rounded-lg border border-white/25 px-4 py-2.5 text-sm font-semibold text-white transition hover:bg-white/10 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-tech-500">
                <FlaskConical className="h-4 w-4" /> Laboratório
              </Link>
              <button onClick={handleLogout} className="inline-flex items-center gap-2 rounded-lg bg-white px-4 py-2.5 text-sm font-semibold text-navy-900 transition hover:bg-orange-50 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-tech-500">
                <LogOut className="h-4 w-4" /> Sair
              </button>
            </div>
          </div>
        </div>
      </section>

      {(error || notice) && (
        <div className={`mt-5 rounded-xl border px-4 py-3 text-sm ${error ? "border-red-200 bg-red-50 text-red-800 dark:border-red-900 dark:bg-red-950/40 dark:text-red-200" : "border-green-200 bg-green-50 text-green-800 dark:border-green-900 dark:bg-green-950/30 dark:text-green-200"}`} role={error ? "alert" : "status"}>
          {error || notice}
        </div>
      )}

      <section aria-label="Resumo do progresso" className="mt-6 grid gap-4 md:grid-cols-3">
        <div className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800 md:col-span-2">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div className="flex items-center gap-3">
              <span className="flex h-11 w-11 items-center justify-center rounded-xl bg-orange-100 text-tech-600 dark:bg-tech-600/15 dark:text-orange-300"><Award className="h-6 w-6" /></span>
              <div>
                <p className="text-sm text-slate-500 dark:text-slate-400">Seu nível</p>
                <p className="text-xl font-bold text-navy-900 dark:text-white">Nível {user.level}</p>
              </div>
            </div>
            <p className="text-lg font-bold text-tech-600 dark:text-orange-300">{user.xp} <span className="text-sm font-semibold">XP</span></p>
          </div>
          <div className="mt-5">
            <div className="mb-2 flex justify-between text-xs text-slate-600 dark:text-slate-300">
              <span>Progresso para o nível {user.level + 1}</span><span>{xpInCurrentLevel}/100 XP</span>
            </div>
            <div className="h-3 overflow-hidden rounded-full bg-slate-100 dark:bg-navy-900" role="progressbar" aria-label="Progresso de XP para o próximo nível" aria-valuemin={0} aria-valuemax={100} aria-valuenow={xpInCurrentLevel}>
              <div className="h-full rounded-full bg-tech-600 transition-all duration-500" style={{ width: `${xpInCurrentLevel}%` }} />
            </div>
            <p className="mt-2 text-xs text-slate-500 dark:text-slate-400">Faltam {xpToNextLevel} XP para o próximo nível. Cada aula concluída vale 50 XP.</p>
          </div>
        </div>

        <div className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800">
          <div className="flex items-center gap-3">
            <span className="flex h-11 w-11 items-center justify-center rounded-xl bg-blue-50 text-navy-800 dark:bg-white/10 dark:text-white"><BookOpen className="h-5 w-5" /></span>
            <div>
              <p className="text-sm text-slate-500 dark:text-slate-400">Aulas concluídas</p>
              <p className="text-xl font-bold text-navy-900 dark:text-white">{completedCount} <span className="text-sm font-medium text-slate-500">/ {totalLessons}</span></p>
            </div>
          </div>
          <div className="mt-5 h-2 overflow-hidden rounded-full bg-slate-100 dark:bg-navy-900" role="progressbar" aria-label="Progresso das aulas" aria-valuemin={0} aria-valuemax={100} aria-valuenow={courseProgress}>
            <div className="h-full rounded-full bg-tech-600 transition-all duration-500" style={{ width: `${courseProgress}%` }} />
          </div>
          <p className="mt-2 text-xs text-slate-500 dark:text-slate-400">{courseProgress}% da trilha concluída</p>
        </div>
      </section>

      <div className="mt-8 grid items-start gap-6 lg:grid-cols-[minmax(0,1fr)_320px]">
        <section aria-labelledby="modules-heading" className="min-w-0">
          <div className="mb-4 flex items-end justify-between gap-3">
            <div>
              <p className="text-xs font-bold uppercase tracking-[0.15em] text-tech-600">Sua trilha</p>
              <h2 id="modules-heading" className="mt-1 text-xl font-bold text-navy-900 dark:text-white">Módulos e aulas</h2>
            </div>
            <span className="text-sm text-slate-500 dark:text-slate-400">{modules.length} módulos</span>
          </div>

          {modules.length === 0 ? (
            <div className="rounded-2xl border border-dashed border-slate-300 p-8 text-center text-sm text-slate-500 dark:border-slate-700 dark:text-slate-400">Nenhum módulo publicado no momento.</div>
          ) : (
            <div className="space-y-4">
              {modules.map((module) => {
                const moduleLessons = lessons.filter((lesson) => lesson.module_id === module.id);
                const moduleCompleted = moduleLessons.filter((lesson) => completedIds.includes(lesson.id)).length;
                return (
                  <details key={module.id} className="group overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-sm open:border-tech-600/40 dark:border-slate-800 dark:bg-navy-800" open={modules.length <= 3}>
                    <summary className="flex cursor-pointer list-none items-center justify-between gap-4 p-5 focus-visible:outline focus-visible:outline-2 focus-visible:outline-inset focus-visible:outline-tech-600 [&::-webkit-details-marker]:hidden">
                      <div className="flex min-w-0 items-start gap-3">
                        <span className="mt-0.5 flex h-9 w-9 shrink-0 items-center justify-center rounded-lg bg-orange-100 text-sm font-bold text-tech-600 dark:bg-tech-600/15 dark:text-orange-300">{module.order_index}</span>
                        <div className="min-w-0">
                          <h3 className="font-semibold text-navy-900 dark:text-white">{module.title}</h3>
                          <p className="mt-1 text-sm text-slate-600 dark:text-slate-300">{module.description}</p>
                          <p className="mt-2 text-xs text-slate-500 dark:text-slate-400">{moduleCompleted} de {moduleLessons.length} aulas concluídas</p>
                        </div>
                      </div>
                      <ChevronDown className="h-5 w-5 shrink-0 text-slate-400 transition group-open:rotate-180" />
                    </summary>

                    <div className="space-y-3 border-t border-slate-100 p-4 dark:border-slate-700 sm:p-5">
                      {moduleLessons.length === 0 ? (
                        <p className="text-sm text-slate-500 dark:text-slate-400">As aulas deste módulo ainda não foram publicadas.</p>
                      ) : moduleLessons.map((lesson) => {
                        const done = completedIds.includes(lesson.id);
                        const videoUrl = safeWebUrl(lesson.video_url);
                        const materialsUrl = safeWebUrl(lesson.materials_url);
                        return (
                          <article key={lesson.id} className="rounded-xl border border-slate-200 bg-slate-50 p-4 dark:border-slate-700 dark:bg-navy-900 sm:p-5">
                            <div className="flex flex-wrap items-start justify-between gap-3">
                              <div>
                                <p className="text-xs font-semibold uppercase tracking-wide text-tech-600">Aula {lesson.order_index}</p>
                                <h4 className="mt-1 font-semibold text-navy-900 dark:text-white">{lesson.title}</h4>
                              </div>
                              {done ? (
                                <span className="inline-flex items-center gap-1.5 rounded-full bg-green-50 px-3 py-1.5 text-xs font-semibold text-green-700 dark:bg-green-900/25 dark:text-green-300"><CheckCircle2 className="h-4 w-4" /> Concluída</span>
                              ) : (
                                <button type="button" disabled={busyLessonId === lesson.id} onClick={() => void handleCompleteLesson(lesson.id)} className="rounded-lg bg-tech-600 px-3.5 py-2 text-xs font-bold text-white transition hover:bg-tech-500 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-navy-900 disabled:cursor-wait disabled:opacity-60">
                                  {busyLessonId === lesson.id ? "Salvando…" : "Concluir aula · +50 XP"}
                                </button>
                              )}
                            </div>

                            <p className="mt-3 text-sm leading-6 text-slate-700 dark:text-slate-200">{lesson.concept_md}</p>
                            <details className="mt-3 rounded-lg bg-white p-3 dark:bg-navy-800">
                              <summary className="flex cursor-pointer list-none items-center justify-between gap-2 text-sm font-semibold text-navy-900 focus-visible:outline focus-visible:outline-2 focus-visible:outline-tech-600 dark:text-white [&::-webkit-details-marker]:hidden">
                                Ver conteúdo e referências <ChevronDown className="h-4 w-4 shrink-0" />
                              </summary>
                              <div className="mt-3 space-y-3 text-sm leading-6 text-slate-700 dark:text-slate-200">
                                {lesson.objectives && <p><strong>Objetivos:</strong> {lesson.objectives}</p>}
                                {lesson.algorithm_md && <p><strong>Etapas e métodos:</strong> {lesson.algorithm_md}</p>}
                                {lesson.covid_example_md && <p><strong>Exemplo COVID-19:</strong> {lesson.covid_example_md}</p>}
                                {lesson.interpretation_md && <p><strong>Interpretação:</strong> {lesson.interpretation_md}</p>}
                                {lesson.references_md && <p><strong>Referências:</strong> {lesson.references_md}</p>}
                              </div>
                            </details>

                            {(videoUrl || materialsUrl) && (
                              <div className="mt-3 flex flex-wrap gap-2">
                                {videoUrl && <a href={videoUrl} target="_blank" rel="noreferrer" className="inline-flex items-center gap-2 rounded-lg border border-slate-200 bg-white px-3 py-2 text-xs font-semibold text-navy-800 hover:border-tech-500 dark:border-slate-700 dark:bg-navy-800 dark:text-white"><PlayCircle className="h-4 w-4 text-tech-600" /> Assistir vídeo <ExternalLink className="h-3 w-3" /></a>}
                                {materialsUrl && <a href={materialsUrl} target="_blank" rel="noreferrer" className="inline-flex items-center gap-2 rounded-lg border border-slate-200 bg-white px-3 py-2 text-xs font-semibold text-navy-800 hover:border-tech-500 dark:border-slate-700 dark:bg-navy-800 dark:text-white"><FileText className="h-4 w-4 text-tech-600" /> Material complementar <ExternalLink className="h-3 w-3" /></a>}
                              </div>
                            )}
                          </article>
                        );
                      })}
                    </div>
                  </details>
                );
              })}
            </div>
          )}
        </section>

        <aside className="space-y-5 lg:sticky lg:top-24">
          <section aria-labelledby="ranking-heading" className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800">
            <div className="flex items-center gap-2">
              <Trophy className="h-5 w-5 text-tech-600" />
              <h2 id="ranking-heading" className="font-bold text-navy-900 dark:text-white">Ranking de alunos</h2>
            </div>
            <p className="mt-1 text-xs text-slate-500 dark:text-slate-400">Classificação por XP acumulado.</p>
            {ranking.length === 0 ? (
              <p className="mt-5 rounded-lg bg-slate-50 p-4 text-sm text-slate-500 dark:bg-navy-900 dark:text-slate-400">Ainda não há alunos visíveis no ranking.</p>
            ) : (
              <ol className="mt-4 divide-y divide-slate-100 dark:divide-slate-700">
                {ranking.map((entry, index) => (
                  <li key={`${entry.name}-${index}`} className="flex items-center justify-between gap-3 py-3">
                    <div className="flex min-w-0 items-center gap-3">
                      <span className={`w-6 shrink-0 text-center text-sm font-bold ${index < 3 ? "text-tech-600" : "text-slate-400"}`}>{index + 1}</span>
                      {entry.pictureUrl ? <img src={entry.pictureUrl} alt="" className="h-8 w-8 shrink-0 rounded-full object-cover" /> : <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-slate-100 text-xs font-bold text-navy-800 dark:bg-navy-900 dark:text-white">{entry.name.slice(0, 1).toUpperCase()}</span>}
                      <div className="min-w-0"><p className="truncate text-sm font-semibold text-navy-900 dark:text-white">{entry.name}</p><p className="text-xs text-slate-500 dark:text-slate-400">Nível {entry.level}</p></div>
                    </div>
                    <span className="shrink-0 text-sm font-bold text-tech-600 dark:text-orange-300">{entry.xp} XP</span>
                  </li>
                ))}
              </ol>
            )}
          </section>

          <section aria-labelledby="privacy-heading" className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800">
            <h2 id="privacy-heading" className="font-bold text-navy-900 dark:text-white">Privacidade no ranking</h2>
            <p className="mt-2 text-sm leading-5 text-slate-600 dark:text-slate-300">Você escolhe se seu nome aparece na classificação. Seu XP e seu nível continuam sendo registrados mesmo quando você sai do ranking.</p>
            <label className="mt-4 flex cursor-pointer items-center justify-between gap-3 rounded-xl bg-slate-50 p-3 dark:bg-navy-900">
              <span className="text-sm font-medium text-navy-900 dark:text-white">Participar do ranking</span>
              <input type="checkbox" role="switch" aria-label="Participar do ranking" checked={!user.rankingOptOut} disabled={savingPreference} onChange={() => void handleToggleOptOut()} className="h-5 w-5 accent-tech-600 disabled:opacity-50" />
            </label>
            <p className="mt-2 text-xs text-slate-500 dark:text-slate-400" aria-live="polite">{savingPreference ? "Salvando preferência…" : user.rankingOptOut ? "Seu perfil está oculto do ranking." : "Seu perfil está visível no ranking."}</p>
          </section>
        </aside>
      </div>
    </div>
  );
}
