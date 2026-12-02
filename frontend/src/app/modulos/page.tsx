"use client";

import { useState } from "react";
import Link from "next/link";
import { BookOpen, CheckCircle2 } from "lucide-react";
import { apiFetch } from "@/lib/api";

interface ActivityResult {
  passed: boolean;
  alreadyCompleted: boolean;
  xpAwarded: number;
  xp: number;
  level: number;
  explanation: string;
}

const MODULES_DATA = [
  { id: 1, title: "Módulo 1 — Introdução à Mineração de Texto", desc: "Dados não estruturados, etapas do processo e aplicações na pandemia." },
  { id: 2, title: "Módulo 2 — Fundamentos de Linguagem Natural", desc: "Tokenização, normalização, stopwords, stemming e lematização em pt-BR." },
  { id: 3, title: "Módulo 3 — Preparação e Limpeza de Dados Textuais", desc: "Remoção de ruídos, duplicatas, padronização e ética/privacidade." },
  { id: 4, title: "Módulo 4 — Frequência de Termos e Representação", desc: "N-gramas, Bag of Words, TF-IDF, similaridade do cosseno e embeddings." },
  { id: 5, title: "Módulo 5 — Análise de Sentimentos", desc: "Léxicos, modelos supervisionados e limitações em ironia e negação." },
  { id: 6, title: "Módulo 6 — Classificação Automática de Textos", desc: "Naive Bayes, Regressão Logística, Transformers, precisão, recall e F1." },
  { id: 7, title: "Módulo 7 — Modelagem de Tópicos", desc: "Latent Dirichlet Allocation (LDA) e interpretação de agrupamentos." },
  { id: 8, title: "Módulo 8 — Reconhecimento de Entidades Nomeadas", desc: "Identificação de pessoas, organizações, locais e datas em comunicados." },
  { id: 9, title: "Módulo 9 — Desinformação e Análise Crítica", desc: "Checagem de fatos, viés de datasets e responsabilidade em IA." },
  { id: 10, title: "Módulo 10 — Projeto Prático Final", desc: "Análise textual completa com interpretação crítica e relatório." },
];

export default function ModulosPage() {
  const [selectedAnswer, setSelectedAnswer] = useState<number | null>(null);
  const correctOption = 1;
  const [activityResult, setActivityResult] = useState<ActivityResult | null>(null);
  const [activityError, setActivityError] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);

  async function submitActivity() {
    if (selectedAnswer === null || submitting) return;
    setSubmitting(true);
    setActivityError(null);
    try {
      const result = await apiFetch<ActivityResult>("/student/activities/intro-mining-check/submit", {
        method: "POST",
        body: JSON.stringify({ selectedOption: selectedAnswer }),
      });
      setActivityResult(result);
    } catch (cause) {
      setActivityError(cause instanceof Error ? cause.message : "Não foi possível registrar a atividade.");
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <div className="mx-auto max-w-7xl px-4 py-10 sm:px-6 lg:px-8">
      <h1 className="text-2xl font-bold">Módulos Educacionais</h1>
      <p className="mt-1 text-sm text-slate-600 dark:text-slate-300">
        Trilha completa de Mineração de Texto e PLN aplicada ao contexto da COVID-19.
      </p>

      <div className="mt-8 grid gap-4 md:grid-cols-2">
        {MODULES_DATA.map((m) => (
          <div
            key={m.id}
            className="rounded-xl border border-slate-200 bg-white p-5 dark:border-slate-800 dark:bg-navy-800"
          >
            <div className="flex items-center gap-2 text-tech-600">
              <BookOpen className="h-4 w-4" />
              <span className="text-xs font-semibold uppercase">Módulo {m.id}</span>
            </div>
            <h2 className="mt-2 font-semibold">{m.title}</h2>
            <p className="mt-1 text-sm text-slate-600 dark:text-slate-300">{m.desc}</p>
          </div>
        ))}
      </div>

      {/* Exemplo de Questionário */}
      <div className="mt-12 rounded-2xl border border-slate-200 bg-white p-6 dark:border-slate-800 dark:bg-navy-800">
        <h2 className="text-lg font-bold">Teste seu Conhecimento (Exemplo — Módulo 1)</h2>
        <p className="mt-2 text-sm">
          Qual é a principal diferença entre dados estruturados e textos não estruturados na
          mineração de texto?
        </p>
        <div className="mt-4 space-y-2">
          {[
            "Textos não estruturados já possuem colunas e tipos numéricos definidos.",
            "Textos não estruturados não seguem um esquema rígido de tabela e exigem pré-processamento.",
            "Dados estruturados não podem ser analisados por algoritmos computacionais.",
          ].map((opt, idx) => (
            <button
              key={opt}
              type="button"
              onClick={() => { setSelectedAnswer(idx); setActivityResult(null); setActivityError(null); }}
              className={`block w-full rounded-lg border p-3 text-left text-sm transition ${
                selectedAnswer === idx
                  ? "border-tech-600 bg-tech-500/10"
                  : "border-slate-200 hover:bg-slate-50 dark:border-slate-700 dark:hover:bg-navy-900"
              }`}
            >
              {opt}
            </button>
          ))}
        </div>
        <button
          type="button"
          disabled={selectedAnswer === null || submitting}
          onClick={() => void submitActivity()}
          className="mt-4 rounded-lg bg-tech-600 px-4 py-2.5 text-sm font-semibold text-white transition hover:bg-tech-500 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-navy-900 disabled:cursor-not-allowed disabled:opacity-50"
        >
          {submitting ? "Registrando…" : "Enviar resposta e registrar atividade"}
        </button>
        {selectedAnswer !== null && (
          <div className="mt-4 flex items-start gap-2 rounded-lg bg-slate-100 p-3 text-sm dark:bg-navy-900">
            <CheckCircle2
              className={`mt-0.5 h-4 w-4 ${
                selectedAnswer === correctOption ? "text-green-600" : "text-amber-500"
              }`}
            />
            <p>
              {selectedAnswer === correctOption
                ? "Correto! Textos livres (notícias, comunicados) não possuem esquema tabular fixo e precisam ser tokenizados e vetorizados."
                : "Incorreto. Textos não estruturados não seguem esquema rígido de tabela, exigindo etapas de pré-processamento."}
            </p>
          </div>
        )}
        {activityResult && (
          <div className={`mt-4 rounded-lg p-4 text-sm ${activityResult.passed ? "bg-green-50 text-green-800 dark:bg-green-900/25 dark:text-green-200" : "bg-amber-50 text-amber-900 dark:bg-amber-900/25 dark:text-amber-200"}`} role="status">
            <p className="font-semibold">{activityResult.passed ? activityResult.alreadyCompleted ? "Atividade já concluída" : `Resposta correta · +${activityResult.xpAwarded} XP` : "Atividade não concluída"}</p>
            <p className="mt-1">{activityResult.explanation}</p>
            <p className="mt-2 text-xs">Seu total: {activityResult.xp} XP · Nível {activityResult.level}</p>
          </div>
        )}
        {activityError && (
          <div className="mt-4 rounded-lg bg-red-50 p-4 text-sm text-red-800 dark:bg-red-900/25 dark:text-red-200" role="alert">
            <p>{activityError}</p>
            {activityError.toLowerCase().includes("autenticado") && <Link href="/login" className="mt-2 inline-block font-semibold underline">Entrar para registrar o resultado</Link>}
          </div>
        )}
      </div>
    </div>
  );
}
