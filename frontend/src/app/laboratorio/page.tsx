"use client";

import { ChangeEvent, useEffect, useState } from "react";
import Link from "next/link";
import {
  ArrowLeft, BarChart3, BookOpen, CheckCircle2, Clipboard, Download, FileText,
  FlaskConical, Info, LoaderCircle, Play, RotateCcw, Upload,
} from "lucide-react";
import { apiFetch } from "@/lib/api";

type Operation = "preprocess" | "frequency" | "tfidf" | "similarity" | "sentiment" | "ner" | "topics" | "classification";
type Lesson = { id: number; title: string; slug: string; module_id: number };
type Curriculum = { lessons: Lesson[]; modules: { id: number; title: string }[] };
type FrequencyResult = { total_tokens: number; unique_tokens: number; top_terms: { term: string; count: number; relative_frequency: number }[] };
type PreprocessResult = { original_text: string; tokens: string[]; tokens_without_stopwords: string[]; stems: string[]; lemmas: string[]; steps_explanation: string[] };
type SimilarityResult = { cosine_similarity: number; explanation: string };
type SentimentResult = { label: string; score: number; positive_matches: string[]; negative_matches: string[]; method_note: string; limitations: string };
type NerResult = { entities: { text: string; label: string; description: string }[]; method_note: string };
type TfidfResult = { documents_count: number; top_terms_per_doc: { term: string; score: number }[][] };
type TopicsResult = { topics: { topic_id: number; top_words: string[] }[]; limitations: string };
type ClassificationResult = { examples_count: number; train_count: number; test_count: number; classes: string[]; accuracy: number; macro_f1: number; confusion_matrix: number[][]; classification_report: Record<string, { precision: number; recall: number; f1_score: number; support: number }>; test_examples: { text: string; expected: string; predicted: string; correct: boolean }[]; method_note: string; limitations: string };
type Result = FrequencyResult | PreprocessResult | SimilarityResult | SentimentResult | NerResult | TfidfResult | TopicsResult | ClassificationResult;

const OPERATIONS: { id: Operation; label: string; description: string; icon: typeof FlaskConical }[] = [
  { id: "preprocess", label: "Pré-processamento", description: "Veja tokenização, stopwords, stemming e lematização.", icon: FlaskConical },
  { id: "frequency", label: "Frequência de termos", description: "Descubra os termos mais recorrentes e sua frequência relativa.", icon: BarChart3 },
  { id: "tfidf", label: "TF-IDF", description: "Compare o peso dos termos em dois ou mais documentos.", icon: FileText },
  { id: "similarity", label: "Similaridade textual", description: "Compare dois textos usando similaridade de cosseno.", icon: Clipboard },
  { id: "sentiment", label: "Análise de sentimentos", description: "Identifique polaridade e os termos que influenciaram o resultado.", icon: Info },
  { id: "ner", label: "Entidades nomeadas", description: "Localize pessoas, locais e organizações mencionadas.", icon: BookOpen },
  { id: "topics", label: "Modelagem de tópicos", description: "Agrupe termos relacionados em tópicos latentes (LDA).", icon: BarChart3 },
  { id: "classification", label: "Classificação supervisionada", description: "Treine um modelo TF-IDF + Regressão Logística e avalie no conjunto de teste.", icon: FlaskConical },
];

const SAMPLE_TEXT = "A vacinação contra a COVID-19 ampliou a proteção dos grupos prioritários no Brasil. A campanha reduziu internações graves, mas a vigilância epidemiológica continua importante.";
const SAMPLE_TEXT_B = "O Ministério da Saúde informou que a vacinação protegeu grupos prioritários e ajudou a reduzir os casos graves da doença.";
const SAMPLE_DOCUMENTS = [
  "A vacinação ampliou a proteção contra a COVID-19 e reduziu internações graves.",
  "A vigilância epidemiológica acompanha casos de COVID-19 e novas variantes.",
  "Hospitais registraram redução de internações após a campanha de vacinação.",
];
const SAMPLE_CLASSIFICATION = [
  "prevencao|A vacinação reduz o risco de internação e ajuda a proteger grupos prioritários.",
  "prevencao|O uso de máscaras e a ventilação adequada ajudam a reduzir a transmissão.",
  "prevencao|Lavar as mãos e manter ambientes ventilados são medidas preventivas.",
  "prevencao|A campanha de imunização ampliou a proteção da população contra a doença.",
  "sintomas|Febre, tosse e cansaço podem aparecer durante a infecção respiratória.",
  "sintomas|A pessoa infectada relatou perda de olfato e dor de garganta.",
  "sintomas|Falta de ar e febre alta são sinais que precisam de avaliação médica.",
  "sintomas|Tosse persistente e dores no corpo foram relatadas pelo paciente.",
];

const OPERATION_BY_SLUG: Record<string, Operation> = {
  "tokenizacao-stopwords": "preprocess",
  "frequencia-termos": "frequency",
  "tfidf": "tfidf",
  "similaridade-textual": "similarity",
  "analise-sentimentos-covid": "sentiment",
  "analise-sentimentos": "sentiment",
  "entidades-nomeadas": "ner",
  "modelagem-topicos-lda": "topics",
  "classificacao-automatica-textos-covid": "classification",
  "classificacao-automatica-textos": "classification",
};

export default function LaboratorioPage() {
  const [operation, setOperation] = useState<Operation>("preprocess");
  const [text, setText] = useState(SAMPLE_TEXT);
  const [secondText, setSecondText] = useState(SAMPLE_TEXT_B);
  const [documentsText, setDocumentsText] = useState(SAMPLE_DOCUMENTS.join("\n"));
  const [removeStopwords, setRemoveStopwords] = useState(true);
  const [topicCount, setTopicCount] = useState(3);
  const [result, setResult] = useState<Result | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);
  const [copied, setCopied] = useState(false);
  const [lesson, setLesson] = useState<Lesson | null>(null);
  const [moduleTitle, setModuleTitle] = useState("");
  const selectedOperation = OPERATIONS.find((item) => item.id === operation)!;

  useEffect(() => {
    const params = new URLSearchParams(window.location.search);
    const requestedLessonId = params.get("lesson");
    const requestedOperation = params.get("operacao") as Operation | null;
    if (requestedOperation && OPERATIONS.some((item) => item.id === requestedOperation)) setOperation(requestedOperation);
    if (!requestedLessonId) return;
    apiFetch<Curriculum>("/student/modules").then((curriculum) => {
      const requestedLesson = curriculum.lessons.find((item) => item.id === Number(requestedLessonId));
      if (!requestedLesson) return;
      setLesson(requestedLesson);
      setModuleTitle(curriculum.modules.find((item) => item.id === requestedLesson.module_id)?.title ?? "Módulo");
      const suggestedOperation = OPERATION_BY_SLUG[requestedLesson.slug]
        ?? (/sentimento|sentiment/.test(requestedLesson.slug) ? "sentiment" : undefined)
        ?? (/entidade|ner/.test(requestedLesson.slug) ? "ner" : undefined)
        ?? (/topico|lda|modelagem/.test(requestedLesson.slug) ? "topics" : undefined)
        ?? (/classific/.test(requestedLesson.slug) ? "classification" : undefined)
        ?? (/tf.?idf|vetoriz|representacao/.test(requestedLesson.slug) ? "tfidf" : undefined)
        ?? (/similar/.test(requestedLesson.slug) ? "similarity" : undefined)
        ?? (/frequ|termo/.test(requestedLesson.slug) ? "frequency" : undefined)
        ?? (/token|stopword|preprocess/.test(requestedLesson.slug) ? "preprocess" : undefined);
      if (suggestedOperation) {
        setOperation(suggestedOperation);
        if (suggestedOperation === "classification") setDocumentsText(SAMPLE_CLASSIFICATION.join("\n"));
      }
    }).catch(() => setLesson(null));
  }, []);

  function setOperationAndClear(next: Operation) {
    setOperation(next);
    if (next === "classification") setDocumentsText(SAMPLE_CLASSIFICATION.join("\n"));
    if (next === "tfidf" || next === "topics") setDocumentsText(SAMPLE_DOCUMENTS.join("\n"));
    setResult(null);
    setError(null);
  }

  function loadSamples() {
    setText(SAMPLE_TEXT);
    setSecondText(SAMPLE_TEXT_B);
    setDocumentsText(operation === "classification" ? SAMPLE_CLASSIFICATION.join("\n") : SAMPLE_DOCUMENTS.join("\n"));
    setResult(null);
    setError(null);
  }

  function importFile(event: ChangeEvent<HTMLInputElement>) {
    const file = event.target.files?.[0];
    event.target.value = "";
    if (!file) return;
    if (!/\.(txt|csv)$/i.test(file.name)) {
      setError("Escolha um arquivo .txt ou .csv.");
      return;
    }
    if (file.size > 1_000_000) {
      setError("O arquivo precisa ter até 1 MB.");
      return;
    }
    const reader = new FileReader();
    reader.onload = () => {
      const content = String(reader.result ?? "").slice(0, 20_000);
      setText(content);
      const rows = content.split(/\r?\n/).map((row) => row.trim()).filter(Boolean);
      if (file.name.toLowerCase().endsWith(".csv")) setDocumentsText(rows.map((row) => row.split(",").join(" ")).join("\n"));
      setError(null);
      setResult(null);
    };
    reader.onerror = () => setError("Não foi possível ler o arquivo. Tente salvá-lo como UTF-8.");
    reader.readAsText(file, "UTF-8");
  }

  async function runAnalysis() {
    setError(null);
    setResult(null);
    let path = `/nlp/${operation}`;
    let payload: Record<string, unknown>;
    if (operation === "similarity") {
      if (!text.trim() || !secondText.trim()) return setError("Preencha os dois textos para compará-los.");
      payload = { text_a: text.trim(), text_b: secondText.trim() };
    } else if (operation === "tfidf" || operation === "topics") {
      const documents = documentsText.split(/\r?\n/).map((item) => item.trim()).filter(Boolean);
      if (documents.length < 2) return setError("Adicione pelo menos dois documentos, um por linha.");
      if (documents.length > 50) return setError("Use até 50 documentos por análise.");
      if (documents.some((item) => item.length > 20_000)) return setError("Cada documento pode ter até 20.000 caracteres.");
      payload = operation === "tfidf" ? { documents } : { documents, num_topics: topicCount };
    } else if (operation === "classification") {
      const examples = documentsText.split(/\r?\n/).map((line) => {
        const separator = line.indexOf("|");
        return separator < 0 ? null : { label: line.slice(0, separator).trim(), text: line.slice(separator + 1).trim() };
      }).filter((item): item is { label: string; text: string } => Boolean(item?.label && item.text));
      const counts = examples.reduce<Record<string, number>>((all, example) => ({ ...all, [example.label]: (all[example.label] ?? 0) + 1 }), {});
      if (examples.length < 8) return setError("Informe pelo menos oito exemplos válidos no formato categoria|texto.");
      if (Object.keys(counts).length < 2) return setError("Inclua pelo menos duas categorias diferentes.");
      if (Object.values(counts).some((count) => count < 4)) return setError("Inclua pelo menos quatro exemplos em cada categoria.");
      payload = { examples };
    } else {
      if (!text.trim()) return setError("Digite ou importe um texto antes de executar.");
      payload = operation === "frequency" ? { text: text.trim(), remove_stopwords: removeStopwords } : { text: text.trim() };
    }

    setLoading(true);
    try {
      const response = await apiFetch<Result>(path, { method: "POST", body: JSON.stringify(payload) });
      setResult(response);
    } catch (cause) {
      setError(cause instanceof Error ? cause.message : "Não foi possível executar a análise. Verifique sua conexão e tente novamente.");
    } finally {
      setLoading(false);
    }
  }

  function exportResult() {
    if (!result) return;
    const blob = new Blob([JSON.stringify(result, null, 2)], { type: "application/json;charset=utf-8" });
    const url = URL.createObjectURL(blob);
    const anchor = document.createElement("a");
    anchor.href = url;
    anchor.download = `laboratorio-${operation}.json`;
    anchor.click();
    URL.revokeObjectURL(url);
  }

  async function copyResult() {
    if (!result) return;
    await navigator.clipboard.writeText(JSON.stringify(result, null, 2));
    setCopied(true);
    window.setTimeout(() => setCopied(false), 1800);
  }

  return (
    <div className="mx-auto max-w-7xl px-4 py-8 sm:px-6 lg:px-8">
      {lesson && <Link href={`/modulos?lesson=${lesson.id}`} className="inline-flex items-center gap-2 text-sm font-medium text-tech-600 hover:underline"><ArrowLeft className="h-4 w-4" /> Voltar para a aula</Link>}

      <header className="mt-2 overflow-hidden rounded-3xl bg-navy-900 p-6 text-white shadow-lg dark:bg-[#0b0b2b] sm:p-8">
        <div className="flex flex-wrap items-start justify-between gap-5">
          <div className="max-w-3xl">
            <p className="text-xs font-bold uppercase tracking-[0.16em] text-orange-200">Ambiente de prática</p>
            <h1 className="mt-2 text-3xl font-bold">Laboratório de Texto e PLN</h1>
            <p className="mt-3 text-sm leading-6 text-white/75">Da preparação do texto à interpretação dos resultados: escolha uma técnica, use seus próprios dados, execute a análise e leve as evidências de volta para a aula. Tudo funciona dentro da plataforma.</p>
          </div>
          <div className="flex items-center gap-2 rounded-2xl border border-white/15 bg-white/10 px-4 py-3 text-sm text-white/85"><CheckCircle2 className="h-5 w-5 text-orange-200" /> Execução e resultados em um só lugar</div>
        </div>
        {lesson && <div className="mt-5 rounded-xl border border-white/15 bg-white/10 px-4 py-3"><p className="text-xs font-semibold uppercase tracking-wide text-orange-200">Prática vinculada à aula</p><p className="mt-1 text-sm font-semibold">{moduleTitle} · {lesson.title}</p></div>}
        <ol className="mt-7 grid gap-3 sm:grid-cols-3" aria-label="Etapas da atividade">
          {["1. Prepare o texto", "2. Execute a técnica", "3. Interprete e registre"].map((step) => <li key={step} className="rounded-xl border border-white/10 bg-white/5 px-4 py-3 text-sm font-semibold">{step}</li>)}
        </ol>
      </header>

      <div className="mt-7 grid items-start gap-6 lg:grid-cols-[300px_minmax(0,1fr)]">
        <aside className="space-y-4" aria-label="Técnicas disponíveis">
          <section className="rounded-2xl border border-slate-200 bg-white p-4 shadow-sm dark:border-slate-800 dark:bg-navy-800">
            <h2 className="text-sm font-bold">Escolha uma prática</h2>
            <div className="mt-3 space-y-2">
              {OPERATIONS.map(({ id, label, description, icon: Icon }) => <button key={id} type="button" onClick={() => setOperationAndClear(id)} aria-pressed={operation === id} className={`flex w-full items-start gap-3 rounded-xl border p-3 text-left transition ${operation === id ? "border-tech-600 bg-orange-50 dark:bg-tech-500/10" : "border-slate-200 hover:border-tech-400 dark:border-slate-700"}`}><Icon className={`mt-0.5 h-4 w-4 shrink-0 ${operation === id ? "text-tech-600" : "text-slate-500"}`} /><span><span className="block text-sm font-semibold">{label}</span><span className="mt-0.5 block text-xs leading-5 text-slate-500 dark:text-slate-400">{description}</span></span></button>)}
            </div>
          </section>
          <section className="rounded-2xl border border-orange-200 bg-orange-50 p-4 text-sm leading-6 text-navy-900 dark:border-tech-600/30 dark:bg-tech-600/10 dark:text-slate-100">
            <h2 className="font-bold">Roteiro da atividade</h2>
            <ol className="mt-2 list-inside list-decimal space-y-1 text-xs leading-5">
              <li>Use o exemplo ou traga um texto sobre a COVID-19.</li>
              <li>Confira os campos necessários para a técnica.</li>
              <li>Execute e leia cada indicador do resultado.</li>
              <li>Exporte o JSON para guardar sua evidência.</li>
            </ol>
            <p className="mt-3 text-xs text-slate-600 dark:text-slate-300">Os textos são processados para a análise e não são salvos no seu perfil.</p>
          </section>
        </aside>

        <main className="min-w-0 space-y-6">
          <section className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800 sm:p-7">
            <div className="flex flex-wrap items-start justify-between gap-4">
              <div><p className="text-xs font-bold uppercase tracking-[0.14em] text-tech-600">Atividade prática</p><h2 className="mt-1 text-xl font-bold">{selectedOperation.label}</h2><p className="mt-1 text-sm text-slate-600 dark:text-slate-300">{selectedOperation.description}</p></div>
              <button type="button" onClick={loadSamples} className="inline-flex items-center gap-2 rounded-lg border border-slate-300 px-3 py-2 text-xs font-semibold hover:bg-slate-50 dark:border-slate-700 dark:hover:bg-navy-900"><RotateCcw className="h-3.5 w-3.5" /> Restaurar exemplos</button>
            </div>

            <div className="mt-6 space-y-4">
              {operation === "tfidf" || operation === "topics" || operation === "classification" ? <div>
                <label htmlFor="documents" className="text-sm font-semibold">{operation === "classification" ? "Exemplos rotulados" : "Documentos"} <span className="font-normal text-slate-500">{operation === "classification" ? "(categoria|texto; mínimo 4 por categoria)" : "(um por linha; mínimo 2)"}</span></label>
                <textarea id="documents" value={documentsText} onChange={(event) => setDocumentsText(event.target.value)} rows={8} className="mt-2 w-full rounded-xl border border-slate-300 bg-white p-4 text-sm leading-6 focus:border-tech-600 focus:outline-none dark:border-slate-700 dark:bg-navy-900" placeholder={operation === "classification" ? "prevencao|Texto de exemplo..." : "Cole um documento por linha..."} />
                <p className="mt-1 text-xs text-slate-500">{documentsText.split(/\r?\n/).filter((item) => item.trim()).length} linha(s) · {operation === "classification" ? "Use categoria|texto em cada linha; exemplos demonstrativos podem produzir métricas instáveis." : "Até 50 documentos por execução"}</p>
                {operation === "topics" && <label className="mt-4 flex max-w-xs items-center gap-3 text-sm font-medium">Quantidade de tópicos <select value={topicCount} onChange={(event) => setTopicCount(Number(event.target.value))} className="rounded-lg border border-slate-300 bg-white px-3 py-2 dark:border-slate-700 dark:bg-navy-900">{[2, 3, 4, 5, 6].map((count) => <option key={count} value={count}>{count}</option>)}</select></label>}
              </div> : <div>
                <div className="flex flex-wrap items-center justify-between gap-2"><label htmlFor="text" className="text-sm font-semibold">{operation === "similarity" ? "Texto A" : "Texto para analisar"}</label><label className="inline-flex cursor-pointer items-center gap-2 rounded-lg border border-slate-300 px-3 py-2 text-xs font-semibold hover:bg-slate-50 dark:border-slate-700 dark:hover:bg-navy-900"><Upload className="h-3.5 w-3.5" /> Importar TXT/CSV<input type="file" accept=".txt,.csv,text/plain,text/csv" onChange={importFile} className="sr-only" /></label></div>
                <textarea id="text" value={text} onChange={(event) => setText(event.target.value)} rows={6} maxLength={20_000} className="mt-2 w-full rounded-xl border border-slate-300 bg-white p-4 text-sm leading-6 focus:border-tech-600 focus:outline-none dark:border-slate-700 dark:bg-navy-900" placeholder="Digite, cole ou importe um texto..." />
                <p className="mt-1 text-xs text-slate-500">{text.length.toLocaleString("pt-BR")}/20.000 caracteres · Português · TXT ou CSV até 1 MB</p>
                {operation === "similarity" && <div className="mt-4"><label htmlFor="second-text" className="text-sm font-semibold">Texto B</label><textarea id="second-text" value={secondText} onChange={(event) => setSecondText(event.target.value)} rows={5} maxLength={20_000} className="mt-2 w-full rounded-xl border border-slate-300 bg-white p-4 text-sm leading-6 focus:border-tech-600 focus:outline-none dark:border-slate-700 dark:bg-navy-900" placeholder="Cole o segundo texto para comparar..." /><p className="mt-1 text-xs text-slate-500">{secondText.length.toLocaleString("pt-BR")}/20.000 caracteres</p></div>}
                {operation === "frequency" && <label className="mt-3 flex items-center gap-2 text-sm text-slate-700 dark:text-slate-200"><input type="checkbox" checked={removeStopwords} onChange={(event) => setRemoveStopwords(event.target.checked)} className="accent-tech-600" /> Remover stopwords antes de contar os termos</label>}
              </div>}
            </div>

            {error && <div className="mt-4 rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-800 dark:border-red-900 dark:bg-red-950/40 dark:text-red-200" role="alert">{error}</div>}
            <div className="mt-5 flex flex-wrap items-center gap-3">
              <button type="button" onClick={() => void runAnalysis()} disabled={loading} className="inline-flex items-center gap-2 rounded-lg bg-tech-600 px-5 py-3 text-sm font-bold text-white transition hover:bg-tech-500 disabled:cursor-not-allowed disabled:opacity-60">{loading ? <><LoaderCircle className="h-4 w-4 animate-spin" /> Analisando...</> : <><Play className="h-4 w-4" /> Executar atividade</>}</button>
              <span className="text-xs text-slate-500">A execução pode levar alguns segundos.</span>
            </div>
          </section>

          <section className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800 sm:p-7" aria-live="polite">
            <div className="flex flex-wrap items-center justify-between gap-3"><div><p className="text-xs font-bold uppercase tracking-[0.14em] text-tech-600">Etapa 3 · interpretação</p><h2 className="mt-1 text-lg font-bold">Resultado e evidências</h2></div>{result && <div className="flex gap-2"><button type="button" onClick={() => void copyResult()} className="inline-flex items-center gap-1.5 rounded-lg border border-slate-300 px-3 py-2 text-xs font-semibold hover:bg-slate-50 dark:border-slate-700 dark:hover:bg-navy-900"><Clipboard className="h-3.5 w-3.5" />{copied ? "Copiado" : "Copiar"}</button><button type="button" onClick={exportResult} className="inline-flex items-center gap-1.5 rounded-lg border border-slate-300 px-3 py-2 text-xs font-semibold hover:bg-slate-50 dark:border-slate-700 dark:hover:bg-navy-900"><Download className="h-3.5 w-3.5" /> Baixar JSON</button></div>}</div>
              {!result ? <div className="mt-5 rounded-xl border border-dashed border-slate-300 px-5 py-10 text-center dark:border-slate-700"><FlaskConical className="mx-auto h-8 w-8 text-slate-400" /><p className="mt-3 text-sm font-semibold">Seu resultado aparecerá aqui</p><p className="mt-1 text-sm text-slate-500">Preencha os dados acima e execute a atividade para ver os indicadores e a interpretação.</p></div> : <ResultView operation={operation} result={result} />}
          </section>
        </main>
      </div>
    </div>
  );
}

function ResultView({ operation, result }: { operation: Operation; result: Result }) {
  if (operation === "preprocess") {
    const data = result as PreprocessResult;
    const rows = [["Tokens", data.tokens], ["Sem stopwords", data.tokens_without_stopwords], ["Stems", data.stems], ["Lemas", data.lemmas]] as const;
    return <div className="mt-5 space-y-4"><div className="grid gap-3 sm:grid-cols-2">{rows.map(([label, items]) => <div key={label} className="rounded-xl bg-slate-50 p-4 dark:bg-navy-900"><h3 className="text-sm font-bold">{label} <span className="font-normal text-slate-500">({items.length})</span></h3><p className="mt-2 break-words text-sm leading-6 text-slate-700 dark:text-slate-200">{items.length ? items.join(" · ") : "Nenhum termo nesta etapa."}</p></div>)}</div><Interpretation title="Etapas executadas" items={data.steps_explanation} /></div>;
  }
  if (operation === "frequency") {
    const data = result as FrequencyResult;
    const max = Math.max(...data.top_terms.map((item) => item.count), 1);
    return <div className="mt-5 space-y-4"><div className="grid gap-3 sm:grid-cols-3"><Metric label="Tokens considerados" value={data.total_tokens} /><Metric label="Termos únicos" value={data.unique_tokens} /><Metric label="Termos exibidos" value={data.top_terms.length} /></div><div className="space-y-3 rounded-xl bg-slate-50 p-4 dark:bg-navy-900"><h3 className="text-sm font-bold">Termos mais frequentes</h3>{data.top_terms.length ? data.top_terms.map((item) => <div key={item.term} className="grid grid-cols-[minmax(80px,1fr)_2fr_auto] items-center gap-3 text-sm"><span className="truncate font-medium">{item.term}</span><div className="h-2 overflow-hidden rounded-full bg-slate-200 dark:bg-navy-700"><div className="h-full rounded-full bg-tech-600" style={{ width: `${Math.max((item.count / max) * 100, 4)}%` }} /></div><span className="text-xs text-slate-500">{item.count} · {(item.relative_frequency * 100).toFixed(1)}%</span></div>) : <p className="text-sm text-slate-500">Nenhum termo encontrado.</p>}</div><p className="text-xs leading-5 text-slate-500">Frequência relativa indica a proporção de ocorrências do termo entre os tokens considerados.</p></div>;
  }
  if (operation === "similarity") {
    const data = result as SimilarityResult;
    const percent = Math.round(data.cosine_similarity * 100);
    return <div className="mt-5 rounded-xl bg-slate-50 p-5 dark:bg-navy-900"><div className="flex flex-wrap items-end justify-between gap-3"><div><p className="text-sm text-slate-500">Similaridade entre os textos</p><p className="mt-1 text-4xl font-bold text-tech-600">{percent}%</p></div><p className="max-w-md text-sm leading-6 text-slate-600 dark:text-slate-300">{percent >= 70 ? "Os textos compartilham muitos termos relevantes." : percent >= 35 ? "Os textos compartilham alguns termos, mas também têm diferenças." : "Os textos apresentam poucos termos em comum."}</p></div><div className="mt-4 h-3 overflow-hidden rounded-full bg-slate-200 dark:bg-navy-700"><div className="h-full rounded-full bg-tech-600" style={{ width: `${percent}%` }} /></div><p className="mt-3 text-xs leading-5 text-slate-500">{data.explanation}</p></div>;
  }
  if (operation === "sentiment") {
    const data = result as SentimentResult;
    const tone = data.label === "positivo" ? "text-green-700 bg-green-50 dark:bg-green-900/20 dark:text-green-200" : data.label === "negativo" ? "text-red-700 bg-red-50 dark:bg-red-900/20 dark:text-red-200" : "text-slate-700 bg-slate-100 dark:bg-slate-800 dark:text-slate-200";
    return <div className="mt-5 space-y-4"><div className={`rounded-xl p-5 ${tone}`}><p className="text-xs font-bold uppercase tracking-wide">Polaridade identificada</p><p className="mt-1 text-3xl font-bold capitalize">{data.label}</p><p className="mt-1 text-sm">Pontuação normalizada: {data.score}</p></div><div className="grid gap-3 sm:grid-cols-2"><TermList label="Indícios positivos" terms={data.positive_matches} /><TermList label="Indícios negativos" terms={data.negative_matches} /></div><Interpretation title="Como interpretar" items={[data.method_note, `Limitação: ${data.limitations}`]} /></div>;
  }
  if (operation === "ner") {
    const data = result as NerResult;
    return <div className="mt-5 space-y-4"><p className="text-sm text-slate-600 dark:text-slate-300">{data.entities.length} entidade(s) candidata(s) encontrada(s).</p>{data.entities.length ? <div className="overflow-x-auto rounded-xl border border-slate-200 dark:border-slate-700"><table className="w-full text-left text-sm"><thead className="bg-slate-50 text-xs uppercase text-slate-500 dark:bg-navy-900"><tr><th className="px-4 py-3">Trecho</th><th className="px-4 py-3">Categoria</th><th className="px-4 py-3">Origem</th></tr></thead><tbody>{data.entities.map((entity, index) => <tr key={`${entity.text}-${index}`} className="border-t border-slate-100 dark:border-slate-700"><td className="px-4 py-3 font-semibold">{entity.text}</td><td className="px-4 py-3">{entity.label}</td><td className="px-4 py-3 text-xs text-slate-500">{entity.description}</td></tr>)}</tbody></table></div> : <p className="rounded-xl bg-slate-50 p-4 text-sm text-slate-600 dark:bg-navy-900 dark:text-slate-300">Nenhuma entidade foi identificada. Tente um texto com nomes de pessoas, cidades ou instituições.</p>}<p className="text-xs leading-5 text-slate-500">{data.method_note}</p></div>;
  }
  if (operation === "tfidf") {
    const data = result as TfidfResult;
    return <div className="mt-5 space-y-4"><p className="text-sm text-slate-600 dark:text-slate-300">TF-IDF calculado para {data.documents_count} documentos. Termos com maior peso ajudam a caracterizar cada texto.</p><div className="grid gap-3 md:grid-cols-2">{data.top_terms_per_doc.map((terms, index) => <div key={index} className="rounded-xl bg-slate-50 p-4 dark:bg-navy-900"><h3 className="text-sm font-bold">Documento {index + 1}</h3>{terms.length ? <div className="mt-3 space-y-2">{terms.map(({ term, score }) => <div key={term} className="flex justify-between gap-3 text-sm"><span>{term}</span><span className="font-mono text-xs text-tech-600">{score.toFixed(4)}</span></div>)}</div> : <p className="mt-2 text-sm text-slate-500">Não foram encontrados termos úteis.</p>}</div>)}</div><p className="text-xs text-slate-500">Escores mais altos indicam termos mais representativos daquele documento em relação ao conjunto analisado.</p></div>;
  }
  if (operation === "classification") {
    const data = result as ClassificationResult;
    return <div className="mt-5 space-y-4"><div className="grid gap-3 sm:grid-cols-4"><Metric label="Acurácia" value={Math.round(data.accuracy * 100)} /><Metric label="Macro-F1" value={Math.round(data.macro_f1 * 100)} /><Metric label="Treino" value={data.train_count} /><Metric label="Teste" value={data.test_count} /></div><p className="text-xs text-slate-500">Acurácia e Macro-F1 são mostrados em porcentagem; quantidade de exemplos está indicada separadamente.</p><div className="overflow-x-auto rounded-xl border border-slate-200 dark:border-slate-700"><table className="w-full text-left text-sm"><caption className="px-4 py-3 text-left font-bold">Matriz de confusão · linhas: categoria real · colunas: categoria prevista</caption><thead className="bg-slate-50 dark:bg-navy-900"><tr><th className="px-4 py-3">Real / prevista</th>{data.classes.map((label) => <th key={label} className="px-4 py-3">{label}</th>)}</tr></thead><tbody>{data.confusion_matrix.map((row, index) => <tr key={data.classes[index]} className="border-t border-slate-100 dark:border-slate-700"><th className="px-4 py-3">{data.classes[index]}</th>{row.map((count, column) => <td key={`${index}-${column}`} className={`px-4 py-3 ${index === column ? "font-bold text-green-700 dark:text-green-300" : ""}`}>{count}</td>)}</tr>)}</tbody></table></div><div className="overflow-x-auto rounded-xl border border-slate-200 dark:border-slate-700"><table className="w-full text-left text-sm"><caption className="px-4 py-3 text-left font-bold">Métricas por categoria</caption><thead className="bg-slate-50 text-xs uppercase text-slate-500 dark:bg-navy-900"><tr><th className="px-4 py-3">Categoria</th><th className="px-4 py-3">Precisão</th><th className="px-4 py-3">Recall</th><th className="px-4 py-3">F1</th><th className="px-4 py-3">Suporte</th></tr></thead><tbody>{data.classes.map((label) => { const metric = data.classification_report[label]; return <tr key={label} className="border-t border-slate-100 dark:border-slate-700"><th className="px-4 py-3">{label}</th><td className="px-4 py-3">{(metric.precision * 100).toFixed(1)}%</td><td className="px-4 py-3">{(metric.recall * 100).toFixed(1)}%</td><td className="px-4 py-3">{(metric.f1_score * 100).toFixed(1)}%</td><td className="px-4 py-3">{metric.support}</td></tr>; })}</tbody></table></div><details className="rounded-xl bg-slate-50 p-4 dark:bg-navy-900"><summary className="cursor-pointer text-sm font-bold">Inspecionar erros no conjunto de teste</summary><div className="mt-3 space-y-2">{data.test_examples.map((item, index) => <div key={index} className={`rounded-lg border p-3 text-sm ${item.correct ? "border-green-200 bg-green-50 dark:border-green-900 dark:bg-green-900/20" : "border-red-200 bg-red-50 dark:border-red-900 dark:bg-red-900/20"}`}><p className="font-semibold">Real: {item.expected} · Prevista: {item.predicted}</p><p className="mt-1 text-slate-600 dark:text-slate-300">{item.text}</p></div>)}</div></details><Interpretation title="Método e limitações" items={[data.method_note, data.limitations]} /></div>;
  }
  const data = result as TopicsResult;
  return <div className="mt-5 space-y-4"><p className="text-sm text-slate-600 dark:text-slate-300">Tópicos sugeridos pelo modelo para o conjunto enviado:</p><div className="grid gap-3 sm:grid-cols-2">{data.topics.map((topic) => <div key={topic.topic_id} className="rounded-xl border border-tech-600/20 bg-orange-50 p-4 dark:bg-tech-600/10"><p className="text-xs font-bold uppercase tracking-wide text-tech-600">Tópico {topic.topic_id}</p><p className="mt-2 text-base font-semibold">{topic.top_words.join(" · ") || "Sem termos"}</p></div>)}</div><p className="rounded-xl bg-slate-50 p-4 text-xs leading-5 text-slate-600 dark:bg-navy-900 dark:text-slate-300">{data.limitations}</p></div>;
}

function Metric({ label, value }: { label: string; value: number }) { return <div className="rounded-xl bg-orange-50 p-4 dark:bg-tech-600/10"><p className="text-xs text-slate-600 dark:text-slate-300">{label}</p><p className="mt-1 text-2xl font-bold text-navy-900 dark:text-white">{value}</p></div>; }
function TermList({ label, terms }: { label: string; terms: string[] }) { return <div className="rounded-xl bg-slate-50 p-4 dark:bg-navy-900"><h3 className="text-sm font-bold">{label}</h3><p className="mt-2 text-sm text-slate-600 dark:text-slate-300">{terms.length ? terms.join(" · ") : "Nenhum termo do léxico identificado."}</p></div>; }
function Interpretation({ title, items }: { title: string; items: string[] }) { return <div className="rounded-xl border border-slate-200 p-4 dark:border-slate-700"><h3 className="text-sm font-bold">{title}</h3><ul className="mt-2 space-y-1 text-sm leading-6 text-slate-600 dark:text-slate-300">{items.map((item, index) => <li key={`${index}-${item}`}>• {item}</li>)}</ul></div>; }
