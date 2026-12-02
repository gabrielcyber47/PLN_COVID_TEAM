"use client";

import { useState } from "react";
import { apiFetch } from "@/lib/api";
import { Download, Play, Upload } from "lucide-react";

type Operation = "preprocess" | "frequency" | "sentiment" | "ner";

const EXAMPLES = [
  {
    label: "Vacinação (Ministério da Saúde — Exemplo)",
    text: "A campanha nacional de vacinação contra a COVID-19 ampliou a imunização de grupos prioritários no Brasil, reduzindo internações graves em 2021.",
  },
  {
    label: "Boletim Epidemiológico (Fiocruz — Exemplo)",
    text: "O boletim da Fiocruz aponta queda nos casos graves de síndrome respiratória aguda, mas reforça a importância da vigilância genômica.",
  },
];

export default function LaboratorioPage() {
  const [text, setText] = useState(EXAMPLES[0].text);
  const [operation, setOperation] = useState<Operation>("preprocess");
  const [result, setResult] = useState<Record<string, unknown> | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  async function handleRun() {
    setError(null);
    if (!text.trim()) {
      setError("Insira um texto válido para análise.");
      return;
    }
    setLoading(true);
    try {
      const data = await apiFetch<Record<string, unknown>>(`/nlp/${operation}`, {
        method: "POST",
        body: JSON.stringify({ text }),
      });
      setResult(data);
    } catch (err) {
      setError(
        err instanceof Error
          ? err.message
          : "Erro ao executar análise. Verifique se você está autenticado."
      );
    } finally {
      setLoading(false);
    }
  }

  function handleFileUpload(e: React.ChangeEvent<HTMLInputElement>) {
    const file = e.target.files?.[0];
    if (!file) return;
    if (!file.name.endsWith(".txt") && !file.name.endsWith(".csv")) {
      setError("Apenas arquivos .txt ou .csv são suportados.");
      return;
    }
    const reader = new FileReader();
    reader.onload = () => {
      const content = String(reader.result || "").slice(0, 20000);
      setText(content);
      setError(null);
    };
    reader.readAsText(file);
  }

  function handleExportJson() {
    if (!result) return;
    const blob = new Blob([JSON.stringify(result, null, 2)], { type: "application/json" });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = `resultado-${operation}.json`;
    a.click();
    URL.revokeObjectURL(url);
  }

  return (
    <div className="mx-auto max-w-7xl px-4 py-10 sm:px-6 lg:px-8">
      <h1 className="text-2xl font-bold">Laboratório de Texto (PLN)</h1>
      <p className="mt-1 text-sm text-slate-600 dark:text-slate-300">
        Execute algoritmos reais de Processamento de Linguagem Natural sobre textos da pandemia.
        Os textos enviados não são armazenados por padrão.
      </p>

      <div className="mt-6 grid gap-6 lg:grid-cols-3">
        <div className="space-y-4 lg:col-span-2">
          <div className="flex flex-wrap gap-2">
            {EXAMPLES.map((ex) => (
              <button
                key={ex.label}
                type="button"
                onClick={() => setText(ex.text)}
                className="rounded-lg border border-slate-300 px-3 py-1.5 text-xs font-medium hover:bg-slate-100 dark:border-slate-700 dark:hover:bg-navy-800"
              >
                {ex.label}
              </button>
            ))}
            <label className="inline-flex cursor-pointer items-center gap-1.5 rounded-lg border border-slate-300 px-3 py-1.5 text-xs font-medium hover:bg-slate-100 dark:border-slate-700 dark:hover:bg-navy-800">
              <Upload className="h-3.5 w-3.5" /> Importar TXT/CSV
              <input type="file" accept=".txt,.csv" onChange={handleFileUpload} className="hidden" />
            </label>
          </div>

          <textarea
            value={text}
            onChange={(e) => setText(e.target.value)}
            rows={7}
            maxLength={20000}
            className="w-full rounded-xl border border-slate-300 bg-white p-4 text-sm focus:border-tech-500 focus:outline-none dark:border-slate-700 dark:bg-navy-800"
            placeholder="Digite ou cole um texto em português..."
          />

          <div className="flex flex-wrap items-center gap-3">
            <select
              value={operation}
              onChange={(e) => setOperation(e.target.value as Operation)}
              className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm dark:border-slate-700 dark:bg-navy-800"
            >
              <option value="preprocess">Pré-processamento (Tokens, Stopwords, Stemming, Lematização)</option>
              <option value="frequency">Análise de Frequência de Termos</option>
              <option value="sentiment">Análise de Sentimentos (Léxico)</option>
              <option value="ner">Reconhecimento de Entidades Nomeadas (NER)</option>
            </select>

            <button
              type="button"
              onClick={handleRun}
              disabled={loading}
              className="inline-flex items-center gap-2 rounded-lg bg-navy-900 px-4 py-2 text-sm font-semibold text-white hover:bg-navy-700 disabled:opacity-50 dark:bg-tech-600 dark:hover:bg-tech-500"
            >
              <Play className="h-4 w-4" /> {loading ? "Processando..." : "Executar Análise"}
            </button>
          </div>

          {error && (
            <div className="rounded-lg bg-red-50 p-3 text-sm text-red-700 dark:bg-red-900/30 dark:text-red-300">
              {error}
            </div>
          )}
        </div>

        <div className="rounded-xl border border-slate-200 bg-white p-5 dark:border-slate-800 dark:bg-navy-800">
          <div className="flex items-center justify-between">
            <h2 className="font-semibold">Resultado da Execução</h2>
            {result && (
              <button
                type="button"
                onClick={handleExportJson}
                className="inline-flex items-center gap-1 text-xs font-medium text-tech-600 hover:underline"
              >
                <Download className="h-3.5 w-3.5" /> Exportar JSON
              </button>
            )}
          </div>
          {!result ? (
            <p className="mt-4 text-sm text-slate-500">
              Selecione uma técnica e clique em &quot;Executar Análise&quot; para visualizar os resultados.
            </p>
          ) : (
            <pre className="mt-4 max-h-96 overflow-auto rounded-lg bg-slate-50 p-3 font-mono text-xs dark:bg-navy-900">
              {JSON.stringify(result, null, 2)}
            </pre>
          )}
        </div>
      </div>
    </div>
  );
}
