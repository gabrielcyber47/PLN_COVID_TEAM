"use client";

import { useState } from "react";
import Link from "next/link";
import { Calendar, ExternalLink, Info } from "lucide-react";

const TIMELINE = [
  {
    year: "2020",
    theme: "Emergência Sanitária e Isolamento",
    source: "OMS / Ministério da Saúde",
    summary: "Predomínio de termos ligados a contágio, quarentena, máscaras, UTI e decretos.",
  },
  {
    year: "2021",
    theme: "Início da Vacinação e Variantes",
    source: "Ministério da Saúde / Fiocruz",
    summary: "Aumento expressivo de textos sobre vacinas, doses, eficácia, imunização e variantes.",
  },
  {
    year: "2022",
    theme: "Ômicron, Doses de Reforço e Retomada",
    source: "Fiocruz / OMS",
    summary: "Discussões sobre dose de reforço, autotestes, retorno presencial e redução de óbitos.",
  },
  {
    year: "2023",
    theme: "Fim da Emergência de Saúde Pública",
    source: "OMS",
    summary: "Transição para vigilância contínua, COVID longa e avaliação histórica da pandemia.",
  },
];

export default function Covid19PanelPage() {
  const [selectedYear, setSelectedYear] = useState<string>("Todos");

  const filtered =
    selectedYear === "Todos" ? TIMELINE : TIMELINE.filter((t) => t.year === selectedYear);

  return (
    <div className="mx-auto max-w-7xl px-4 py-10 sm:px-6 lg:px-8">
      <h1 className="text-2xl font-bold">COVID-19: Análise Histórica de Dados e Textos</h1>
      <p className="mt-1 text-sm text-slate-600 dark:text-slate-300">
        Contextualização histórica (2020–2023) baseada em fontes públicas documentadas: OMS,
        Ministério da Saúde e Fiocruz.
      </p>

      <div className="mt-6 flex flex-wrap gap-2">
        {["Todos", "2020", "2021", "2022", "2023"].map((yr) => (
          <button
            key={yr}
            type="button"
            onClick={() => setSelectedYear(yr)}
            className={`rounded-lg px-3.5 py-1.5 text-sm font-medium ${
              selectedYear === yr
                ? "bg-navy-900 text-white dark:bg-tech-600"
                : "border border-slate-300 hover:bg-slate-100 dark:border-slate-700 dark:hover:bg-navy-800"
            }`}
          >
            {yr}
          </button>
        ))}
      </div>

      <div className="mt-8 grid gap-6 md:grid-cols-2">
        {filtered.map((item) => (
          <div
            key={item.year}
            className="rounded-xl border border-slate-200 bg-white p-6 dark:border-slate-800 dark:bg-navy-800"
          >
            <div className="flex items-center gap-2 text-tech-600">
              <Calendar className="h-4 w-4" />
              <span className="text-sm font-bold">{item.year}</span>
            </div>
            <h2 className="mt-2 text-lg font-semibold">{item.theme}</h2>
            <p className="mt-2 text-sm text-slate-600 dark:text-slate-300">{item.summary}</p>
            <p className="mt-4 text-xs text-slate-500">Fonte de referência: {item.source}</p>
          </div>
        ))}
      </div>

      <div className="mt-10 rounded-xl border border-slate-200 bg-slate-50 p-6 dark:border-slate-800 dark:bg-navy-800/60">
        <div className="flex items-start gap-3">
          <Info className="mt-0.5 h-5 w-5 text-tech-600" />
          <div className="text-sm text-slate-600 dark:text-slate-300">
            <p className="font-semibold text-slate-900 dark:text-white">
              Transparência e Fontes Verificáveis
            </p>
            <p className="mt-1">
              Os metadados completos das fontes utilizadas estão documentados em{" "}
              <code>datasets/covid_corpus_metadata.json</code>. Consulte diretamente os portais
              oficiais da{" "}
              <a
                href="https://www.who.int/emergencies/diseases/novel-coronavirus-2019"
                target="_blank"
                rel="noreferrer"
                className="inline-flex items-center gap-1 text-tech-600 hover:underline"
              >
                OMS <ExternalLink className="h-3 w-3" />
              </a>{" "}
              e{" "}
              <a
                href="https://portal.fiocruz.br/observatorio-covid-19"
                target="_blank"
                rel="noreferrer"
                className="inline-flex items-center gap-1 text-tech-600 hover:underline"
              >
                Fiocruz <ExternalLink className="h-3 w-3" />
              </a>
              .
            </p>
            <p className="mt-2">
              A base populacional oficial (Censo 2022, IBGE), com fontes, definições e limitações, está na página{" "}
              <Link href="/dados-demograficos" className="font-medium text-tech-600 hover:underline">
                Dados demográficos
              </Link>
              .
            </p>
          </div>
        </div>
      </div>
    </div>
  );
}
