"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import { ArrowRight, Cpu, Database, FileText, ShieldCheck } from "lucide-react";
import { getCurrentUser, UserProfile } from "@/lib/api";

const MODULES = [
  "1. Introdução à Mineração de Texto",
  "2. Fundamentos de Linguagem Natural",
  "3. Preparação e Limpeza de Dados",
  "4. Frequência de Termos e Representação",
  "5. Análise de Sentimentos",
  "6. Classificação Automática de Textos",
  "7. Modelagem de Tópicos (LDA)",
  "8. Reconhecimento de Entidades (NER)",
  "9. Desinformação e Análise Crítica",
  "10. Projeto Prático Final",
];

export default function HomePage() {
  const [user, setUser] = useState<UserProfile | null>(null);
  const [sampleText, setSampleText] = useState(
    "A vacinação contra a COVID-19 reduziu internações graves no Brasil entre 2021 e 2023."
  );

  useEffect(() => {
    let active = true;
    void getCurrentUser().then((currentUser) => {
      if (active) setUser(currentUser);
    });
    return () => { active = false; };
  }, []);

  const tokens = sampleText
    .toLowerCase()
    .replace(/[^\w\sÀ-ÿ-]/g, "")
    .split(/\s+/)
    .filter(Boolean);

  return (
    <div className="space-y-20 pb-20">
      {/* Hero */}
      <section className="bg-gradient-to-b from-navy-900 to-navy-800 py-20 text-white">
        <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
          <span className="inline-block rounded-full border border-tech-400/30 bg-tech-500/10 px-3 py-1 text-xs font-medium text-tech-400">
            Disciplina de Engenharia de Software
          </span>
          <h1 className="mt-4 max-w-4xl text-3xl font-bold tracking-tight sm:text-5xl">
            Mineração de Texto e Processamento de Linguagem Natural
          </h1>
          <p className="mt-4 max-w-3xl text-lg text-slate-300">
            Uma análise da informação durante a pandemia de COVID-19 (2020–2023): aprenda como
            transformar textos não estruturados em conhecimento verificável.
          </p>
          <div className="mt-8 flex flex-wrap gap-4">
            <Link
              href={user ? "/modulos" : "/cadastro"}
              className="inline-flex items-center gap-2 rounded-lg bg-tech-600 px-5 py-3 text-sm font-semibold text-white hover:bg-tech-500"
            >
              {user ? "Continuar aprendendo" : "Começar a aprender"} <ArrowRight className="h-4 w-4" />
            </Link>
            <Link
              href={user ? "/dashboard" : "/#demo"}
              className="inline-flex items-center gap-2 rounded-lg border border-slate-600 px-5 py-3 text-sm font-semibold text-slate-200 hover:bg-navy-700"
            >
              {user ? "Minha área do aluno" : "Testar demonstração"}
            </Link>
          </div>
        </div>
      </section>

      {/* Contextualização */}
      <section className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <div className="grid gap-8 md:grid-cols-3">
          <div className="rounded-xl border border-slate-200 bg-white p-6 dark:border-slate-800 dark:bg-navy-800">
            <FileText className="h-7 w-7 text-tech-600" />
            <h2 className="mt-4 text-lg font-semibold">Contexto da Pandemia</h2>
            <p className="mt-2 text-sm text-slate-600 dark:text-slate-300">
              Entre 2020 e 2023, comunicados oficiais, notícias e artigos científicos geraram um
              volume inédito de dados textuais sobre saúde pública.
            </p>
          </div>
          <div className="rounded-xl border border-slate-200 bg-white p-6 dark:border-slate-800 dark:bg-navy-800">
            <Cpu className="h-7 w-7 text-tech-600" />
            <h2 className="mt-4 text-lg font-semibold">Algoritmos Reais</h2>
            <p className="mt-2 text-sm text-slate-600 dark:text-slate-300">
              Execute tokenização, TF-IDF, similaridade do cosseno, análise de sentimentos, NER e
              modelagem de tópicos com explicação passo a passo.
            </p>
          </div>
          <div className="rounded-xl border border-slate-200 bg-white p-6 dark:border-slate-800 dark:bg-navy-800">
            <ShieldCheck className="h-7 w-7 text-tech-600" />
            <h2 className="mt-4 text-lg font-semibold">Rigor Acadêmico</h2>
            <p className="mt-2 text-sm text-slate-600 dark:text-slate-300">
              Dados com fontes identificadas (OMS, Ministério da Saúde, Fiocruz) e discussão crítica
              sobre limitações e vieses dos modelos.
            </p>
          </div>
        </div>
      </section>

      {/* Módulos */}
      <section id="modulos" className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <h2 className="text-2xl font-bold tracking-tight">Trilha de Aprendizagem (10 Módulos)</h2>
        <p className="mt-2 text-sm text-slate-600 dark:text-slate-300">
          Conteúdo progressivo do nível introdutório ao projeto prático final.
        </p>
        <div className="mt-6 grid gap-4 sm:grid-cols-2 lg:grid-cols-5">
          {MODULES.map((title) => (
            <div
              key={title}
              className="rounded-xl border border-slate-200 bg-white p-4 text-sm font-medium shadow-sm dark:border-slate-800 dark:bg-navy-800"
            >
              {title}
            </div>
          ))}
        </div>
      </section>

      {/* Demonstração Simplificada */}
      <section id="demo" className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <div className="rounded-2xl border border-slate-200 bg-white p-6 shadow-sm dark:border-slate-800 dark:bg-navy-800 sm:p-8">
          <div className="flex items-center gap-2 text-tech-600">
            <Database className="h-5 w-5" />
            <span className="text-xs font-semibold uppercase tracking-wider">
              Demonstração Simplificada (Sem Login)
            </span>
          </div>
          <h2 className="mt-2 text-xl font-bold">Pré-visualização de Tokenização</h2>
          <p className="mt-1 text-sm text-slate-600 dark:text-slate-300">
            Edite a frase abaixo para observar a segmentação em tokens. Para análises completas com
            spaCy e scikit-learn, acesse o Laboratório de Texto.
          </p>

          <textarea
            value={sampleText}
            onChange={(e) => setSampleText(e.target.value)}
            rows={3}
            className="mt-4 w-full rounded-lg border border-slate-300 bg-slate-50 p-3 text-sm focus:border-tech-500 focus:outline-none dark:border-slate-700 dark:bg-navy-900"
          />

          <div className="mt-4">
            <p className="text-xs font-medium text-slate-500 dark:text-slate-400">
              Tokens extraídos ({tokens.length}):
            </p>
            <div className="mt-2 flex flex-wrap gap-2">
              {tokens.map((tok, i) => (
                <span
                  key={`${tok}-${i}`}
                  className="rounded-md bg-slate-100 px-2.5 py-1 font-mono text-xs text-navy-900 dark:bg-navy-900 dark:text-tech-400"
                >
                  {tok}
                </span>
              ))}
            </div>
          </div>
        </div>
      </section>
    </div>
  );
}
