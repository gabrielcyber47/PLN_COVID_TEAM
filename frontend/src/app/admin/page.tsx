"use client";

import { useCallback, useEffect, useMemo, useState } from "react";
import { useRouter } from "next/navigation";
import { AlertCircle, ArrowDown, ArrowUp, BookOpen, Check, CircleHelp, FilePlus2, LoaderCircle, Plus, Save, ShieldAlert, Trash2 } from "lucide-react";
import { apiFetch, getCurrentUser } from "@/lib/api";

type Section = { id?: number; _key: string; order_index: number; title: string; content_md: string; python_code: string; exercise_md: string };
type Question = { id?: number; _key: string; question_slug?: string; order_index: number; statement: string; options: string[]; correct_option: number; explanation: string; feedback_correct: string; feedback_incorrect: string };
type Quiz = { id?: number; _key: string; slug: string; title: string; min_score: number; xp_reward: number; questions_per_attempt: number; questions: Question[] };
type Lesson = {
  id?: number; _key: string; module_id?: number; order_index: number; slug: string; title: string; objectives: string;
  concept_md: string; algorithm_md: string; covid_example_md: string; interpretation_md: string; references_md: string;
  video_url?: string | null; materials_url?: string | null; published: boolean; sections: Section[]; quiz: Quiz | null;
};
type CurriculumModule = { id?: number; _key: string; order_index: number; slug: string; title: string; description: string; published: boolean; lessons: Lesson[] };
type CurriculumResponse = { modules: CurriculumModule[] };

const inputClass = "mt-1 w-full rounded-lg border border-slate-300 bg-white px-3 py-2.5 text-sm text-navy-900 outline-none transition focus:border-tech-600 focus:ring-2 focus:ring-tech-600/15 dark:border-slate-700 dark:bg-navy-900 dark:text-white";
const labelClass = "block text-sm font-medium text-slate-700 dark:text-slate-200";
const textAreaClass = `${inputClass} min-h-24 resize-y`;

function toEditorData(modules: CurriculumModule[]): CurriculumModule[] {
  return modules.map((module) => ({
    ...module,
    _key: `module-${module.id ?? crypto.randomUUID()}`,
    lessons: (module.lessons ?? []).map((lesson) => ({
      ...lesson,
      _key: `lesson-${lesson.id ?? crypto.randomUUID()}`,
      sections: (lesson.sections ?? []).map((section) => ({ ...section, _key: `section-${section.id ?? crypto.randomUUID()}` })),
      quiz: lesson.quiz ? {
        ...lesson.quiz,
        _key: `quiz-${lesson.quiz.id ?? crypto.randomUUID()}`,
        questions: (lesson.quiz.questions ?? []).map((question) => ({ ...question, _key: `question-${question.id ?? crypto.randomUUID()}` })),
      } : null,
    })),
  }));
}

function moveItem<T>(items: T[], index: number, direction: -1 | 1): T[] {
  const target = index + direction;
  if (target < 0 || target >= items.length) return items;
  const result = [...items];
  [result[index], result[target]] = [result[target], result[index]];
  return result;
}

export default function AdminPage() {
  const router = useRouter();
  const [curriculum, setCurriculum] = useState<CurriculumModule[]>([]);
  const [selectedModuleKey, setSelectedModuleKey] = useState<string | null>(null);
  const [selectedLessonKey, setSelectedLessonKey] = useState<string | null>(null);
  const [checking, setChecking] = useState(true);
  const [authorized, setAuthorized] = useState(false);
  const [loading, setLoading] = useState(false);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);

  const loadCurriculum = useCallback(async () => {
    setLoading(true);
    try {
      const result = await apiFetch<CurriculumResponse>("/admin/curriculum");
      const data = toEditorData(result.modules);
      setCurriculum(data);
      setSelectedModuleKey((current) => data.some((module) => module._key === current) ? current : data[0]?._key ?? null);
      setSelectedLessonKey((current) => data.some((module) => module.lessons.some((lesson) => lesson._key === current))
        ? current
        : data[0]?.lessons[0]?._key ?? null);
      setError(null);
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : "Não foi possível carregar o currículo.");
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    let active = true;
    void getCurrentUser().then((user) => {
      if (!active) return;
      if (!user) {
        router.replace("/login");
        return;
      }
      if (user.role !== "ADMIN") {
        setChecking(false);
        return;
      }
      setAuthorized(true);
      setChecking(false);
      void loadCurriculum();
    }).catch(() => {
      if (active) {
        setError("Não foi possível verificar sua sessão.");
        setChecking(false);
      }
    });
    return () => { active = false; };
  }, [loadCurriculum, router]);

  const selectedModule = curriculum.find((module) => module._key === selectedModuleKey) ?? null;
  const selectedLesson = selectedModule?.lessons.find((lesson) => lesson._key === selectedLessonKey) ?? null;
  const lessonCount = curriculum.reduce((total, module) => total + module.lessons.length, 0);
  const questionCount = curriculum.reduce((total, module) => total + module.lessons.reduce((sum, lesson) => sum + (lesson.quiz?.questions.length ?? 0), 0), 0);
  const hasPublishedModules = useMemo(() => curriculum.some((module) => module.published), [curriculum]);

  function updateModule(key: string, patch: Partial<CurriculumModule>) {
    setCurriculum((items) => items.map((module) => module._key === key ? { ...module, ...patch } : module));
  }

  function updateLesson(moduleKey: string, lessonKey: string, patch: Partial<Lesson>) {
    setCurriculum((items) => items.map((module) => module._key === moduleKey
      ? { ...module, lessons: module.lessons.map((lesson) => lesson._key === lessonKey ? { ...lesson, ...patch } : lesson) }
      : module));
  }

  function updateSection(moduleKey: string, lessonKey: string, sectionKey: string, patch: Partial<Section>) {
    const module = curriculum.find((item) => item._key === moduleKey);
    const lesson = module?.lessons.find((item) => item._key === lessonKey);
    if (!lesson) return;
    updateLesson(moduleKey, lessonKey, { sections: lesson.sections.map((section) => section._key === sectionKey ? { ...section, ...patch } : section) });
  }

  function updateQuiz(moduleKey: string, lessonKey: string, patch: Partial<Quiz>) {
    const module = curriculum.find((item) => item._key === moduleKey);
    const lesson = module?.lessons.find((item) => item._key === lessonKey);
    if (!lesson?.quiz) return;
    updateLesson(moduleKey, lessonKey, { quiz: { ...lesson.quiz, ...patch } });
  }

  function updateQuestion(moduleKey: string, lessonKey: string, questionKey: string, patch: Partial<Question>) {
    const module = curriculum.find((item) => item._key === moduleKey);
    const lesson = module?.lessons.find((item) => item._key === lessonKey);
    if (!lesson?.quiz) return;
    updateQuiz(moduleKey, lessonKey, { questions: lesson.quiz.questions.map((question) => question._key === questionKey ? { ...question, ...patch } : question) });
  }

  function addModule() {
    const key = `new-module-${crypto.randomUUID()}`;
    setCurriculum((items) => [...items, { _key: key, order_index: items.length + 1, slug: `novo-modulo-${items.length + 1}`, title: "", description: "", published: false, lessons: [] }]);
    setSelectedModuleKey(key);
    setSelectedLessonKey(null);
    setNotice(null);
    setError(null);
  }

  function addLesson() {
    if (!selectedModule) return;
    const key = `new-lesson-${crypto.randomUUID()}`;
    const lesson: Lesson = {
      _key: key, order_index: selectedModule.lessons.length + 1, slug: `nova-aula-${selectedModule.lessons.length + 1}`,
      title: "", objectives: "", concept_md: "", algorithm_md: "", covid_example_md: "", interpretation_md: "", references_md: "",
      video_url: "", materials_url: "", published: false, sections: [], quiz: null,
    };
    updateModule(selectedModule._key, { lessons: [...selectedModule.lessons, lesson] });
    setSelectedLessonKey(key);
    setNotice(null);
    setError(null);
  }

  function addSection() {
    if (!selectedModule || !selectedLesson) return;
    const section: Section = { _key: `new-section-${crypto.randomUUID()}`, order_index: selectedLesson.sections.length + 1, title: "", content_md: "", python_code: "", exercise_md: "" };
    updateLesson(selectedModule._key, selectedLesson._key, { sections: [...selectedLesson.sections, section] });
  }

  function addQuiz() {
    if (!selectedModule || !selectedLesson) return;
    const slug = `${selectedLesson.slug || "aula"}-quiz`.slice(0, 120);
    const question: Question = { _key: `new-question-${crypto.randomUUID()}`, order_index: 1, statement: "", options: ["", "", "", ""], correct_option: 0, explanation: "", feedback_correct: "", feedback_incorrect: "" };
    updateLesson(selectedModule._key, selectedLesson._key, { quiz: { _key: `new-quiz-${crypto.randomUUID()}`, slug, title: "Avaliação final", min_score: 70, xp_reward: 50, questions_per_attempt: 10, questions: [question] } });
  }

  function addQuestion() {
    if (!selectedModule || !selectedLesson?.quiz) return;
    const question: Question = { _key: `new-question-${crypto.randomUUID()}`, order_index: selectedLesson.quiz.questions.length + 1, statement: "", options: ["", "", "", ""], correct_option: 0, explanation: "", feedback_correct: "", feedback_incorrect: "" };
    updateQuiz(selectedModule._key, selectedLesson._key, { questions: [...selectedLesson.quiz.questions, question] });
  }

  function reorderModule(key: string, direction: -1 | 1) {
    const index = curriculum.findIndex((module) => module._key === key);
    setCurriculum((items) => moveItem(items, index, direction));
  }

  function reorderLesson(moduleKey: string, lessonKey: string, direction: -1 | 1) {
    const module = curriculum.find((item) => item._key === moduleKey);
    if (!module) return;
    const index = module.lessons.findIndex((lesson) => lesson._key === lessonKey);
    updateModule(moduleKey, { lessons: moveItem(module.lessons, index, direction) });
  }

  function reorderSection(sectionKey: string, direction: -1 | 1) {
    if (!selectedModule || !selectedLesson) return;
    const index = selectedLesson.sections.findIndex((section) => section._key === sectionKey);
    updateLesson(selectedModule._key, selectedLesson._key, { sections: moveItem(selectedLesson.sections, index, direction) });
  }

  function reorderQuestion(questionKey: string, direction: -1 | 1) {
    if (!selectedModule || !selectedLesson?.quiz) return;
    const index = selectedLesson.quiz.questions.findIndex((question) => question._key === questionKey);
    updateQuiz(selectedModule._key, selectedLesson._key, { questions: moveItem(selectedLesson.quiz.questions, index, direction) });
  }

  function deleteModule(module: CurriculumModule) {
    const confirmMessage = module.lessons.length
      ? `Excluir “${module.title || "módulo sem título"}” também excluirá suas aulas, avaliações, tentativas e progresso dos alunos. Continuar?`
      : `Excluir o módulo “${module.title || "sem título"}”?`;
    if (!window.confirm(confirmMessage)) return;
    const next = curriculum.filter((item) => item._key !== module._key);
    setCurriculum(next);
    setSelectedModuleKey(next[0]?._key ?? null);
    setSelectedLessonKey(next[0]?.lessons[0]?._key ?? null);
  }

  function deleteLesson(lesson: Lesson) {
    if (!window.confirm(`Excluir “${lesson.title || "aula sem título"}” também remove a avaliação, as tentativas e o progresso registrados para esta aula. Continuar?`)) return;
    if (!selectedModule) return;
    const nextLessons = selectedModule.lessons.filter((item) => item._key !== lesson._key);
    updateModule(selectedModule._key, { lessons: nextLessons });
    setSelectedLessonKey(nextLessons[0]?._key ?? null);
  }

  async function saveCurriculum() {
    if (saving) return;
    if (!curriculum.length) {
      setError("O currículo precisa manter ao menos um módulo.");
      return;
    }
    setSaving(true);
    setError(null);
    setNotice(null);
    try {
      await apiFetch<{ saved: boolean }>("/admin/curriculum", { method: "PUT", body: JSON.stringify({ modules: curriculum }) });
      await loadCurriculum();
      setNotice("Alterações salvas no banco de dados.");
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : "Não foi possível salvar as alterações.");
    } finally {
      setSaving(false);
    }
  }

  if (checking) return <div className="py-20 text-center text-sm text-slate-600 dark:text-slate-300">Verificando permissões…</div>;
  if (!authorized) return <div className="mx-auto max-w-2xl px-4 py-16 text-center"><ShieldAlert className="mx-auto h-10 w-10 text-amber-500" /><h1 className="mt-4 text-xl font-bold">Acesso restrito</h1><p className="mt-2 text-sm text-slate-600 dark:text-slate-300">A edição do conteúdo está disponível somente para contas com papel ADMIN.</p></div>;

  return (
    <div className="mx-auto max-w-7xl px-4 py-8 sm:px-6 lg:px-8">
      <header className="flex flex-wrap items-start justify-between gap-4">
        <div><p className="text-xs font-bold uppercase tracking-[0.15em] text-tech-600">Área administrativa</p><h1 className="mt-1 text-2xl font-bold text-navy-900 dark:text-white">Gerenciar conteúdo da disciplina</h1><p className="mt-2 max-w-3xl text-sm leading-6 text-slate-600 dark:text-slate-300">Edite módulos, aulas, etapas didáticas, exemplos Python, exercícios e avaliações. As alterações são persistidas no PostgreSQL.</p></div>
        <button type="button" onClick={() => void saveCurriculum()} disabled={saving || loading} className="inline-flex items-center gap-2 rounded-lg bg-tech-600 px-5 py-3 text-sm font-semibold text-white transition hover:bg-tech-500 disabled:cursor-wait disabled:opacity-60">{saving ? <LoaderCircle className="h-4 w-4 animate-spin" /> : <Save className="h-4 w-4" />} {saving ? "Salvando…" : "Salvar alterações"}</button>
      </header>

      <div className="mt-5 flex flex-wrap gap-3 text-xs text-slate-600 dark:text-slate-300"><span className="rounded-full bg-slate-100 px-3 py-1.5 dark:bg-navy-800">{curriculum.length} módulos</span><span className="rounded-full bg-slate-100 px-3 py-1.5 dark:bg-navy-800">{lessonCount} aulas</span><span className="rounded-full bg-slate-100 px-3 py-1.5 dark:bg-navy-800">{questionCount} questões</span><span className={`rounded-full px-3 py-1.5 ${hasPublishedModules ? "bg-green-50 text-green-700 dark:bg-green-900/20 dark:text-green-300" : "bg-amber-50 text-amber-800 dark:bg-amber-900/20 dark:text-amber-200"}`}>{hasPublishedModules ? "Há módulos publicados" : "Nenhum módulo publicado"}</span></div>

      {error && <div className="mt-5 flex items-start gap-2 rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-800 dark:border-red-900 dark:bg-red-950/40 dark:text-red-200" role="alert"><AlertCircle className="mt-0.5 h-4 w-4 shrink-0" />{error}</div>}
      {notice && <div className="mt-5 flex items-start gap-2 rounded-xl border border-green-200 bg-green-50 px-4 py-3 text-sm text-green-800 dark:border-green-900 dark:bg-green-950/30 dark:text-green-200" role="status"><Check className="mt-0.5 h-4 w-4 shrink-0" />{notice}</div>}

      <div className="mt-6 grid items-start gap-6 lg:grid-cols-[300px_minmax(0,1fr)]">
        <aside className="rounded-2xl border border-slate-200 bg-white p-4 shadow-sm dark:border-slate-800 dark:bg-navy-800">
          <div className="flex items-center justify-between gap-3"><h2 className="font-bold text-navy-900 dark:text-white">Estrutura do curso</h2><button type="button" onClick={addModule} aria-label="Criar módulo" title="Criar módulo" className="rounded-lg bg-tech-600 p-2 text-white hover:bg-tech-500"><Plus className="h-4 w-4" /></button></div>
          {loading ? <p className="py-8 text-center text-sm text-slate-500">Carregando conteúdo…</p> : curriculum.length === 0 ? <p className="mt-4 rounded-lg bg-slate-50 p-4 text-sm text-slate-500 dark:bg-navy-900">Nenhum módulo cadastrado.</p> : (
            <ol className="mt-4 space-y-3">
              {curriculum.map((module, moduleIndex) => (
                <li key={module._key} className="rounded-xl border border-slate-200 p-2 dark:border-slate-700">
                  <div className="flex items-center gap-1"><button type="button" onClick={() => setSelectedModuleKey(module._key)} className={`min-w-0 flex-1 rounded-lg px-2 py-2 text-left text-sm font-semibold ${selectedModuleKey === module._key ? "bg-orange-50 text-navy-900 dark:bg-tech-500/15 dark:text-white" : "text-slate-700 hover:bg-slate-50 dark:text-slate-200 dark:hover:bg-navy-900"}`}><span className="block truncate">{moduleIndex + 1}. {module.title || "Novo módulo"}</span><span className="text-xs font-normal text-slate-500">{module.lessons.length} aulas{module.published ? " · publicado" : " · rascunho"}</span></button><button type="button" onClick={() => reorderModule(module._key, -1)} disabled={moduleIndex === 0} aria-label="Mover módulo para cima" className="rounded p-1 text-slate-500 disabled:opacity-30"><ArrowUp className="h-4 w-4" /></button><button type="button" onClick={() => reorderModule(module._key, 1)} disabled={moduleIndex === curriculum.length - 1} aria-label="Mover módulo para baixo" className="rounded p-1 text-slate-500 disabled:opacity-30"><ArrowDown className="h-4 w-4" /></button></div>
                  {selectedModuleKey === module._key && <ol className="mt-1 space-y-1 border-l border-slate-200 pl-2 dark:border-slate-700">{module.lessons.map((lesson, lessonIndex) => <li key={lesson._key} className="flex items-center gap-1"><button type="button" onClick={() => setSelectedLessonKey(lesson._key)} className={`min-w-0 flex-1 truncate rounded-md px-2 py-1.5 text-left text-xs ${selectedLessonKey === lesson._key ? "bg-slate-100 font-semibold text-navy-900 dark:bg-navy-900 dark:text-white" : "text-slate-600 hover:bg-slate-50 dark:text-slate-300"}`}>{lessonIndex + 1}. {lesson.title || "Nova aula"}</button><button type="button" onClick={() => reorderLesson(module._key, lesson._key, -1)} disabled={lessonIndex === 0} aria-label="Mover aula para cima" className="rounded p-1 text-slate-500 disabled:opacity-30"><ArrowUp className="h-3.5 w-3.5" /></button><button type="button" onClick={() => reorderLesson(module._key, lesson._key, 1)} disabled={lessonIndex === module.lessons.length - 1} aria-label="Mover aula para baixo" className="rounded p-1 text-slate-500 disabled:opacity-30"><ArrowDown className="h-3.5 w-3.5" /></button></li>)}</ol>}
                </li>
              ))}
            </ol>
          )}
        </aside>

        <main className="min-w-0 space-y-6">
          {!selectedModule ? <div className="rounded-2xl border border-dashed border-slate-300 bg-white p-10 text-center dark:border-slate-700 dark:bg-navy-800"><BookOpen className="mx-auto h-9 w-9 text-tech-600" /><h2 className="mt-3 font-semibold">Selecione ou crie um módulo</h2><p className="mt-2 text-sm text-slate-600 dark:text-slate-300">Os módulos existentes serão listados aqui para edição.</p></div> : (
            <>
              <section className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800 sm:p-6">
                <div className="flex flex-wrap items-center justify-between gap-3"><div className="flex items-center gap-2"><BookOpen className="h-5 w-5 text-tech-600" /><h2 className="text-lg font-bold">Dados do módulo</h2></div><button type="button" onClick={() => deleteModule(selectedModule)} className="inline-flex items-center gap-2 rounded-lg border border-red-200 px-3 py-2 text-xs font-semibold text-red-700 hover:bg-red-50 dark:border-red-900 dark:text-red-300 dark:hover:bg-red-950/30"><Trash2 className="h-4 w-4" /> Excluir módulo</button></div>
                <div className="mt-5 grid gap-4 sm:grid-cols-2"><label className={labelClass}>Título<input className={inputClass} value={selectedModule.title} onChange={(event) => updateModule(selectedModule._key, { title: event.target.value })} maxLength={200} placeholder="Ex.: Introdução à Mineração de Texto" /></label><label className={labelClass}>Identificador (slug)<input className={inputClass} value={selectedModule.slug} onChange={(event) => updateModule(selectedModule._key, { slug: event.target.value.toLowerCase().replace(/\s+/g, "-") })} maxLength={120} placeholder="introducao-mineracao-texto" /></label><label className={`${labelClass} sm:col-span-2`}>Descrição<textarea className={textAreaClass} value={selectedModule.description} onChange={(event) => updateModule(selectedModule._key, { description: event.target.value })} maxLength={4000} placeholder="Apresente o conteúdo e o propósito deste módulo." /></label></div>
                <label className="mt-4 inline-flex items-center gap-2 text-sm font-medium text-slate-700 dark:text-slate-200"><input type="checkbox" checked={selectedModule.published} onChange={(event) => updateModule(selectedModule._key, { published: event.target.checked })} className="h-4 w-4 accent-tech-600" /> Publicar módulo e suas aulas publicadas</label>
                <div className="mt-5 border-t border-slate-100 pt-5 dark:border-slate-700"><div className="flex flex-wrap items-center justify-between gap-3"><div><h3 className="font-semibold">Aulas do módulo</h3><p className="text-xs text-slate-500">Organize a ordem pelos controles ao lado dos títulos.</p></div><button type="button" onClick={addLesson} className="inline-flex items-center gap-2 rounded-lg border border-tech-600 px-3 py-2 text-xs font-semibold text-tech-700 hover:bg-orange-50 dark:text-orange-300 dark:hover:bg-navy-900"><FilePlus2 className="h-4 w-4" /> Adicionar aula</button></div></div>
              </section>

              {!selectedLesson ? <div className="rounded-2xl border border-dashed border-slate-300 bg-white p-8 text-center text-sm text-slate-600 dark:border-slate-700 dark:bg-navy-800 dark:text-slate-300">Selecione uma aula na estrutura ou adicione uma nova para editar seu conteúdo.</div> : (
                <>
                  <section className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800 sm:p-6">
                    <div className="flex flex-wrap items-center justify-between gap-3"><div><p className="text-xs font-bold uppercase tracking-wide text-tech-600">Aula {selectedLesson.order_index}</p><h2 className="mt-1 text-lg font-bold">Conteúdo da aula</h2></div><div className="flex items-center gap-3"><label className="inline-flex items-center gap-2 text-xs font-medium"><input type="checkbox" checked={selectedLesson.published} onChange={(event) => updateLesson(selectedModule._key, selectedLesson._key, { published: event.target.checked })} className="h-4 w-4 accent-tech-600" /> Publicada</label><button type="button" onClick={() => deleteLesson(selectedLesson)} className="inline-flex items-center gap-1 rounded-lg border border-red-200 px-3 py-2 text-xs font-semibold text-red-700 hover:bg-red-50 dark:border-red-900 dark:text-red-300"><Trash2 className="h-4 w-4" /> Excluir aula</button></div></div>
                    <div className="mt-5 grid gap-4 sm:grid-cols-2"><label className={labelClass}>Título<input className={inputClass} value={selectedLesson.title} onChange={(event) => updateLesson(selectedModule._key, selectedLesson._key, { title: event.target.value })} maxLength={200} /></label><label className={labelClass}>Slug<input className={inputClass} value={selectedLesson.slug} onChange={(event) => updateLesson(selectedModule._key, selectedLesson._key, { slug: event.target.value.toLowerCase().replace(/\s+/g, "-") })} maxLength={120} /></label><label className={`${labelClass} sm:col-span-2`}>Objetivos de aprendizagem<textarea className={textAreaClass} value={selectedLesson.objectives} onChange={(event) => updateLesson(selectedModule._key, selectedLesson._key, { objectives: event.target.value })} /></label><label className={labelClass}>Conceito principal<textarea className={textAreaClass} value={selectedLesson.concept_md} onChange={(event) => updateLesson(selectedModule._key, selectedLesson._key, { concept_md: event.target.value })} /></label><label className={labelClass}>Etapas e métodos<textarea className={textAreaClass} value={selectedLesson.algorithm_md} onChange={(event) => updateLesson(selectedModule._key, selectedLesson._key, { algorithm_md: event.target.value })} /></label><label className={labelClass}>Exemplo contextualizado<textarea className={textAreaClass} value={selectedLesson.covid_example_md} onChange={(event) => updateLesson(selectedModule._key, selectedLesson._key, { covid_example_md: event.target.value })} /></label><label className={labelClass}>Interpretação e limitações<textarea className={textAreaClass} value={selectedLesson.interpretation_md} onChange={(event) => updateLesson(selectedModule._key, selectedLesson._key, { interpretation_md: event.target.value })} /></label><label className={`${labelClass} sm:col-span-2`}>Referências<textarea className={textAreaClass} value={selectedLesson.references_md} onChange={(event) => updateLesson(selectedModule._key, selectedLesson._key, { references_md: event.target.value })} /></label><label className={labelClass}>URL de vídeo<input className={inputClass} type="url" value={selectedLesson.video_url ?? ""} onChange={(event) => updateLesson(selectedModule._key, selectedLesson._key, { video_url: event.target.value })} placeholder="https://…" /></label><label className={labelClass}>URL de material complementar<input className={inputClass} type="url" value={selectedLesson.materials_url ?? ""} onChange={(event) => updateLesson(selectedModule._key, selectedLesson._key, { materials_url: event.target.value })} placeholder="https://…" /></label></div>
                  </section>

                  <section className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800 sm:p-6"><div className="flex flex-wrap items-start justify-between gap-3"><div><h2 className="text-lg font-bold">Etapas, textos, exemplos e atividades</h2><p className="mt-1 text-sm text-slate-600 dark:text-slate-300">Cada etapa pode ter explicação, código Python e exercício prático.</p></div><button type="button" onClick={addSection} className="inline-flex items-center gap-2 rounded-lg border border-tech-600 px-3 py-2 text-xs font-semibold text-tech-700 hover:bg-orange-50 dark:text-orange-300"><Plus className="h-4 w-4" /> Adicionar etapa</button></div>
                    {selectedLesson.sections.length === 0 ? <p className="mt-5 rounded-lg bg-slate-50 p-4 text-sm text-slate-600 dark:bg-navy-900 dark:text-slate-300">Esta aula ainda não tem etapas didáticas. Adicione uma para separar o conteúdo em partes.</p> : <div className="mt-5 space-y-4">{selectedLesson.sections.map((section, sectionIndex) => <article key={section._key} className="rounded-xl border border-slate-200 p-4 dark:border-slate-700"><div className="flex items-center justify-between gap-3"><h3 className="text-sm font-bold">Etapa {sectionIndex + 1}</h3><div className="flex items-center gap-1"><button type="button" onClick={() => reorderSection(section._key, -1)} disabled={sectionIndex === 0} aria-label="Mover etapa para cima" className="rounded p-1 text-slate-500 disabled:opacity-30"><ArrowUp className="h-4 w-4" /></button><button type="button" onClick={() => reorderSection(section._key, 1)} disabled={sectionIndex === selectedLesson.sections.length - 1} aria-label="Mover etapa para baixo" className="rounded p-1 text-slate-500 disabled:opacity-30"><ArrowDown className="h-4 w-4" /></button><button type="button" onClick={() => updateLesson(selectedModule._key, selectedLesson._key, { sections: selectedLesson.sections.filter((item) => item._key !== section._key) })} aria-label="Excluir etapa" className="rounded p-1 text-red-600"><Trash2 className="h-4 w-4" /></button></div></div><label className={`${labelClass} mt-3`}>Título<input className={inputClass} value={section.title} onChange={(event) => updateSection(selectedModule._key, selectedLesson._key, section._key, { title: event.target.value })} maxLength={200} /></label><label className={`${labelClass} mt-3`}>Explicação / texto didático<textarea className={textAreaClass} value={section.content_md} onChange={(event) => updateSection(selectedModule._key, selectedLesson._key, section._key, { content_md: event.target.value })} /></label><label className={`${labelClass} mt-3`}>Código Python<textarea className={`${textAreaClass} min-h-40 font-mono text-xs leading-6`} value={section.python_code} onChange={(event) => updateSection(selectedModule._key, selectedLesson._key, section._key, { python_code: event.target.value })} spellCheck={false} /></label><label className={`${labelClass} mt-3`}>Atividade / exercício<textarea className={textAreaClass} value={section.exercise_md} onChange={(event) => updateSection(selectedModule._key, selectedLesson._key, section._key, { exercise_md: event.target.value })} /></label></article>)}</div>}
                  </section>

                  <section className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800 sm:p-6"><div className="flex flex-wrap items-start justify-between gap-3"><div className="flex items-start gap-3"><CircleHelp className="mt-0.5 h-5 w-5 text-tech-600" /><div><h2 className="text-lg font-bold">Avaliação final</h2><p className="mt-1 text-sm text-slate-600 dark:text-slate-300">O servidor corrige as respostas e conclui a aula somente ao atingir o critério.</p></div></div>{!selectedLesson.quiz && <button type="button" onClick={addQuiz} className="inline-flex items-center gap-2 rounded-lg bg-tech-600 px-3 py-2 text-xs font-semibold text-white hover:bg-tech-500"><Plus className="h-4 w-4" /> Criar avaliação</button>}</div>
                    {!selectedLesson.quiz ? <p className="mt-5 rounded-lg bg-amber-50 p-4 text-sm text-amber-900 dark:bg-amber-900/20 dark:text-amber-200">Sem avaliação. Crie uma avaliação para habilitar conclusão e XP nesta aula.</p> : <><div className="mt-5 grid gap-4 sm:grid-cols-2"><label className={labelClass}>Título<input className={inputClass} value={selectedLesson.quiz.title} onChange={(event) => updateQuiz(selectedModule._key, selectedLesson._key, { title: event.target.value })} maxLength={200} /></label><label className={labelClass}>Slug único<input className={inputClass} value={selectedLesson.quiz.slug} onChange={(event) => updateQuiz(selectedModule._key, selectedLesson._key, { slug: event.target.value.toLowerCase().replace(/\s+/g, "-") })} maxLength={120} /></label><label className={labelClass}>Nota mínima para aprovação (%)<input className={inputClass} type="number" min={1} max={100} value={selectedLesson.quiz.min_score} onChange={(event) => updateQuiz(selectedModule._key, selectedLesson._key, { min_score: Number(event.target.value) })} /></label><label className={labelClass}>XP concedido após aprovação<input className={inputClass} type="number" min={0} max={10000} value={selectedLesson.quiz.xp_reward} onChange={(event) => updateQuiz(selectedModule._key, selectedLesson._key, { xp_reward: Number(event.target.value) })} /></label><label className={labelClass}>Questões sorteadas por tentativa<input className={inputClass} type="number" min={1} max={1000} value={selectedLesson.quiz.questions_per_attempt} onChange={(event) => updateQuiz(selectedModule._key, selectedLesson._key, { questions_per_attempt: Number(event.target.value) })} /><span className="text-xs text-slate-500">Se houver menos questões no banco, todas serão usadas.</span></label></div><div className="mt-5 flex flex-wrap items-center justify-between gap-3 border-t border-slate-100 pt-5 dark:border-slate-700"><div><h3 className="font-semibold">Questões ({selectedLesson.quiz.questions.length})</h3><p className="text-xs text-slate-500">Organize a ordem e marque a alternativa correta.</p></div><div className="flex gap-2"><button type="button" onClick={() => { if (window.confirm("Excluir a avaliação e suas tentativas?")) updateLesson(selectedModule._key, selectedLesson._key, { quiz: null }); }} className="inline-flex items-center gap-1 rounded-lg border border-red-200 px-3 py-2 text-xs font-semibold text-red-700 hover:bg-red-50 dark:border-red-900 dark:text-red-300"><Trash2 className="h-4 w-4" /> Excluir avaliação</button><button type="button" onClick={addQuestion} className="inline-flex items-center gap-1 rounded-lg border border-tech-600 px-3 py-2 text-xs font-semibold text-tech-700 dark:text-orange-300"><Plus className="h-4 w-4" /> Adicionar questão</button></div></div>
                      <div className="mt-4 space-y-4">{selectedLesson.quiz.questions.map((question, questionIndex) => <article key={question._key} className="rounded-xl border border-slate-200 p-4 dark:border-slate-700"><div className="flex items-center justify-between gap-3"><h4 className="font-semibold">Questão {questionIndex + 1}</h4><div className="flex items-center gap-1"><button type="button" onClick={() => reorderQuestion(question._key, -1)} disabled={questionIndex === 0} aria-label="Mover questão para cima" className="rounded p-1 text-slate-500 disabled:opacity-30"><ArrowUp className="h-4 w-4" /></button><button type="button" onClick={() => reorderQuestion(question._key, 1)} disabled={questionIndex === selectedLesson.quiz!.questions.length - 1} aria-label="Mover questão para baixo" className="rounded p-1 text-slate-500 disabled:opacity-30"><ArrowDown className="h-4 w-4" /></button><button type="button" onClick={() => updateQuiz(selectedModule._key, selectedLesson._key, { questions: selectedLesson.quiz!.questions.filter((item) => item._key !== question._key) })} aria-label="Excluir questão" className="rounded p-1 text-red-600"><Trash2 className="h-4 w-4" /></button></div></div><label className={`${labelClass} mt-3`}>Enunciado<textarea className={textAreaClass} value={question.statement} onChange={(event) => updateQuestion(selectedModule._key, selectedLesson._key, question._key, { statement: event.target.value })} /></label><div className="mt-3 grid gap-3 sm:grid-cols-2">{question.options.map((option, optionIndex) => <label key={optionIndex} className={labelClass}><span className="flex items-center gap-2"><input type="radio" name={`correct-${question._key}`} checked={question.correct_option === optionIndex} onChange={() => updateQuestion(selectedModule._key, selectedLesson._key, question._key, { correct_option: optionIndex })} className="accent-tech-600" />Alternativa {String.fromCharCode(65 + optionIndex)} correta</span><input className={inputClass} value={option} onChange={(event) => { const options = [...question.options]; options[optionIndex] = event.target.value; updateQuestion(selectedModule._key, selectedLesson._key, question._key, { options }); }} /></label>)}</div><div className="mt-3 flex gap-2"><button type="button" disabled={question.options.length >= 6} onClick={() => updateQuestion(selectedModule._key, selectedLesson._key, question._key, { options: [...question.options, ""] })} className="rounded-lg border border-slate-300 px-3 py-2 text-xs font-semibold disabled:opacity-40 dark:border-slate-700">Adicionar alternativa</button><button type="button" disabled={question.options.length <= 2} onClick={() => { const options = question.options.slice(0, -1); updateQuestion(selectedModule._key, selectedLesson._key, question._key, { options, correct_option: Math.min(question.correct_option, options.length - 1) }); }} className="rounded-lg border border-slate-300 px-3 py-2 text-xs font-semibold disabled:opacity-40 dark:border-slate-700">Remover última alternativa</button></div><div className="mt-3 grid gap-3 sm:grid-cols-2"><label className={labelClass}>Feedback ao acertar<textarea className={textAreaClass} value={question.feedback_correct} onChange={(event) => updateQuestion(selectedModule._key, selectedLesson._key, question._key, { feedback_correct: event.target.value })} /></label><label className={labelClass}>Feedback ao errar<textarea className={textAreaClass} value={question.feedback_incorrect} onChange={(event) => updateQuestion(selectedModule._key, selectedLesson._key, question._key, { feedback_incorrect: event.target.value })} /></label><label className={`${labelClass} sm:col-span-2`}>Explicação / justificativa<textarea className={textAreaClass} value={question.explanation} onChange={(event) => updateQuestion(selectedModule._key, selectedLesson._key, question._key, { explanation: event.target.value })} /></label></div></article>)}</div>
                    </>}
                  </section>
                </>
              )}
            </>
          )}
        </main>
      </div>
    </div>
  );
}
