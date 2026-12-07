"use client";

import { useEffect, useMemo, useState, type ReactNode } from "react";
import Link from "next/link";
import {
  AlertTriangle, BarChart3, BookOpen, Database, Download, ExternalLink, Info, LoaderCircle, MapPin, RotateCcw, Table2,
} from "lucide-react";
import {
  Bar, BarChart, CartesianGrid, Cell, LabelList, ReferenceLine, ResponsiveContainer, Tooltip, XAxis, YAxis,
  type LabelProps, type TooltipProps,
} from "recharts";
import {
  DEMOGRAPHICS_DATA_URL, INDICATORS, demographicsSchema, formatDate, formatNumber, getIndicator, localityLabel, shortAgeLabel,
  type DemographicsDataset, type IndicatorDefinition, type IndicatorKey, type Locality,
} from "@/lib/demographics";

type LoadState =
  | { status: "loading" }
  | { status: "error"; message: string }
  | { status: "ready"; data: DemographicsDataset };

const DEFAULT_LOCALITY = "N1-1";
const SIDRA_TABLE_URL = (id: number) => `https://sidra.ibge.gov.br/tabela/${id}`;

export function DemographicsView() {
  const [state, setState] = useState<LoadState>({ status: "loading" });
  const [attempt, setAttempt] = useState(0);

  useEffect(() => {
    const controller = new AbortController();
    setState({ status: "loading" });
    fetch(DEMOGRAPHICS_DATA_URL, { signal: controller.signal, cache: "no-cache" })
      .then(async (response) => {
        if (!response.ok) throw new Error(`O arquivo de dados respondeu com o código HTTP ${response.status}.`);
        let json: unknown;
        try {
          json = await response.json();
        } catch {
          throw new Error("O arquivo de dados não pôde ser lido como JSON.");
        }
        const parsed = demographicsSchema.safeParse(json);
        if (!parsed.success) throw new Error("O arquivo de dados não está no formato esperado.");
        setState({ status: "ready", data: parsed.data });
      })
      .catch((error: unknown) => {
        if (controller.signal.aborted) return;
        setState({ status: "error", message: error instanceof Error ? error.message : "Erro desconhecido ao carregar os dados." });
      });
    return () => controller.abort();
  }, [attempt]);

  return (
    <div className="mx-auto max-w-7xl px-4 py-8 sm:px-6 lg:px-8">
      <header className="overflow-hidden rounded-3xl bg-navy-900 p-6 text-white shadow-lg dark:bg-[#0b0b2b] sm:p-8">
        <p className="text-xs font-bold uppercase tracking-[0.16em] text-orange-200">Contexto populacional · COVID-19</p>
        <h1 className="mt-2 text-3xl font-bold">Dados demográficos do Brasil</h1>
        <p className="mt-3 max-w-3xl text-sm leading-6 text-white/80">
          Estrutura da população residente segundo o Censo Demográfico 2022 do IBGE, por sexo, idade e território. Estes
          números descrevem a população — não casos, óbitos ou vacinação de COVID-19 — e servem como base (denominador)
          para interpretar indicadores epidemiológicos publicados por outras fontes.
        </p>
        {state.status === "ready" && <DatasetCard data={state.data} />}
        {state.status === "loading" && <div className="mt-6 h-28 animate-pulse rounded-2xl bg-white/10" aria-hidden="true" />}
      </header>

      <div aria-live="polite" aria-busy={state.status === "loading"}>
        {state.status === "loading" && <LoadingState />}
        {state.status === "error" && <ErrorState message={state.message} onRetry={() => setAttempt((value) => value + 1)} />}
        {state.status === "ready" && (state.data.localities.length === 0 ? <EmptyState /> : <DemographicsContent data={state.data} />)}
      </div>
    </div>
  );
}

function DatasetCard({ data }: { data: DemographicsDataset }) {
  const tableIds = data.tables.map((table) => table.id).sort((a, b) => a - b);
  const items: [string, ReactNode][] = [
    ["Período", <>Censo {data.source.period} · data de referência: {data.source.referenceDateLabel.toLowerCase()}</>],
    ["Unidade", "Pessoas residentes; cada indicador informa sua própria unidade"],
    ["Recorte geográfico", "Brasil, 5 Grandes Regiões e 27 Unidades da Federação"],
    [
      "Fonte",
      <>
        {data.source.publisher} — {data.source.survey} ({data.source.dataScope}), SIDRA tabelas{" "}
        {tableIds.map((id, index) => (
          <span key={id}>
            <a href={SIDRA_TABLE_URL(id)} target="_blank" rel="noreferrer" className="font-semibold text-orange-200 underline-offset-2 hover:underline">{id}</a>
            {index < tableIds.length - 2 ? ", " : index === tableIds.length - 2 ? " e " : ""}
          </span>
        ))}
      </>,
    ],
    ["Versão", <>Extraído em {formatDate(data.generatedAt)} da API de agregados do IBGE; inclui as correções publicadas pelo IBGE em 22/12/2023</>],
  ];
  return (
    <dl className="mt-6 grid gap-3 rounded-2xl border border-white/15 bg-white/5 p-4 text-sm sm:grid-cols-2 lg:grid-cols-5">
      {items.map(([term, description]) => (
        <div key={term}>
          <dt className="text-xs font-semibold uppercase tracking-wide text-orange-200">{term}</dt>
          <dd className="mt-1 leading-5 text-white/85">{description}</dd>
        </div>
      ))}
    </dl>
  );
}

function LoadingState() {
  return (
    <div className="mt-8 space-y-4">
      <p className="flex items-center gap-2 text-sm text-slate-600 dark:text-slate-300">
        <LoaderCircle className="h-4 w-4 animate-spin text-tech-600" aria-hidden="true" /> Carregando os dados do Censo 2022…
      </p>
      <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3" aria-hidden="true">
        {Array.from({ length: 6 }, (_, index) => <div key={index} className="h-32 animate-pulse rounded-2xl bg-slate-100 dark:bg-navy-800" />)}
      </div>
      <div className="h-96 animate-pulse rounded-2xl bg-slate-100 dark:bg-navy-800" aria-hidden="true" />
    </div>
  );
}

function ErrorState({ message, onRetry }: { message: string; onRetry: () => void }) {
  return (
    <div role="alert" className="mt-8 rounded-2xl border border-red-200 bg-red-50 p-6 text-sm text-red-900 dark:border-red-900 dark:bg-red-950/40 dark:text-red-100">
      <p className="flex items-center gap-2 font-semibold"><AlertTriangle className="h-5 w-5" aria-hidden="true" /> Não foi possível carregar os dados demográficos.</p>
      <p className="mt-2">{message} Nenhum número é exibido sem o arquivo de origem.</p>
      <button type="button" onClick={onRetry} className="mt-4 inline-flex items-center gap-2 rounded-lg bg-navy-900 px-4 py-2 font-semibold text-white hover:bg-navy-700 dark:bg-tech-600 dark:hover:bg-tech-500">
        <RotateCcw className="h-4 w-4" aria-hidden="true" /> Tentar novamente
      </button>
    </div>
  );
}

function EmptyState({ text = "O arquivo de dados foi carregado, mas não contém recortes geográficos." }: { text?: string }) {
  return (
    <div className="mt-8 rounded-2xl border border-dashed border-slate-300 px-6 py-12 text-center dark:border-slate-700">
      <Database className="mx-auto h-8 w-8 text-slate-400" aria-hidden="true" />
      <p className="mt-3 text-sm font-semibold">Nenhum dado disponível</p>
      <p className="mt-1 text-sm text-slate-600 dark:text-slate-300">{text}</p>
    </div>
  );
}

function DemographicsContent({ data }: { data: DemographicsDataset }) {
  const [selectedId, setSelectedId] = useState(DEFAULT_LOCALITY);
  const [indicatorKey, setIndicatorKey] = useState<IndicatorKey>("share60Plus");

  const byId = useMemo(() => new Map(data.localities.map((locality) => [locality.id, locality])), [data]);
  const country = data.localities.find((locality) => locality.level === "N1") ?? null;
  const regions = useMemo(() => data.localities.filter((l) => l.level === "N2").sort((a, b) => Number(a.ibgeCode) - Number(b.ibgeCode)), [data]);
  const states = useMemo(() => data.localities.filter((l) => l.level === "N3").sort((a, b) => a.name.localeCompare(b.name, "pt-BR")), [data]);

  useEffect(() => {
    const requested = new URLSearchParams(window.location.search).get("recorte");
    if (requested && byId.has(requested)) setSelectedId(requested);
  }, [byId]);

  function selectLocality(id: string) {
    setSelectedId(id);
    const url = new URL(window.location.href);
    if (id === DEFAULT_LOCALITY) url.searchParams.delete("recorte");
    else url.searchParams.set("recorte", id);
    window.history.replaceState(null, "", url);
  }

  const selected = byId.get(selectedId) ?? country ?? data.localities[0];
  const region = selected.regionId ? byId.get(selected.regionId) : undefined;

  return (
    <div className="mt-8 space-y-8">
      <ScopeNotice />

      <section aria-labelledby="filtro-titulo" className="flex flex-wrap items-end gap-4 rounded-2xl border border-slate-200 bg-white p-4 shadow-sm dark:border-slate-800 dark:bg-navy-800">
        <h2 id="filtro-titulo" className="sr-only">Filtro</h2>
        <label className="flex min-w-[16rem] flex-1 flex-col gap-1.5 text-sm font-semibold sm:max-w-sm">
          <span className="flex items-center gap-2"><MapPin className="h-4 w-4 text-tech-600" aria-hidden="true" /> Recorte geográfico</span>
          <select
            value={selected.id}
            onChange={(event) => selectLocality(event.target.value)}
            aria-describedby="filtro-ajuda"
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 font-normal focus:border-tech-600 focus:outline-none dark:border-slate-700 dark:bg-navy-900"
          >
            {country && <optgroup label="País"><option value={country.id}>{country.name}</option></optgroup>}
            <optgroup label="Grandes Regiões">{regions.map((l) => <option key={l.id} value={l.id}>Região {l.name}</option>)}</optgroup>
            <optgroup label="Unidades da Federação">{states.map((l) => <option key={l.id} value={l.id}>{localityLabel(l)}</option>)}</optgroup>
          </select>
        </label>
        <p id="filtro-ajuda" className="max-w-xl text-xs leading-5 text-slate-600 dark:text-slate-300">
          Atualiza os indicadores e a pirâmide etária e destaca as UFs correspondentes na comparação. Os níveis disponíveis são os
          publicados pelo IBGE para estas tabelas (municípios não foram integrados).
        </p>
      </section>

      <IndicatorTiles locality={selected} regionName={region?.name} />
      <AgePyramid locality={selected} />
      <StateComparison
        data={data}
        states={states}
        country={country}
        selected={selected}
        indicatorKey={indicatorKey}
        onIndicatorChange={setIndicatorKey}
      />
      <Definitions data={data} />
      <Sources data={data} />
      <Limitations data={data} />
    </div>
  );
}

function ScopeNotice() {
  return (
    <section aria-labelledby="escopo-titulo" className="rounded-2xl border border-orange-200 bg-orange-50 p-5 text-sm leading-6 text-navy-900 dark:border-tech-600/30 dark:bg-tech-600/10 dark:text-slate-100">
      <h2 id="escopo-titulo" className="flex items-center gap-2 font-bold"><Info className="h-4 w-4 text-tech-600" aria-hidden="true" /> Como ler esta página</h2>
      <ul className="mt-2 list-disc space-y-1 pl-5">
        <li>Taxas de casos, óbitos e vacinação costumam ser calculadas por habitante e analisadas por idade e sexo. Aqui está apenas essa base populacional oficial.</li>
        <li>Nenhum número desta página mede a pandemia, e nenhum vem do corpus de textos usado nos módulos e no Laboratório.</li>
        <li>Os dados retratam um único momento (2022). Diferenças entre territórios descrevem a população e, sozinhas, não explicam resultados da COVID-19.</li>
      </ul>
    </section>
  );
}

function SourceLink({ tableId, derived = false }: { tableId: number; derived?: boolean }) {
  return (
    <p className="mt-3 text-xs leading-5 text-slate-500 dark:text-slate-400">
      {derived ? "Cálculo da plataforma sobre " : "Fonte: "}
      <a href={SIDRA_TABLE_URL(tableId)} target="_blank" rel="noreferrer" className="inline-flex items-center gap-1 font-medium text-tech-600 hover:underline">
        IBGE, Censo 2022, Tabela {tableId} <ExternalLink className="h-3 w-3" aria-hidden="true" />
        <span className="sr-only">(abre em nova aba)</span>
      </a>
    </p>
  );
}

function Missing() {
  return <span className="text-base font-semibold text-slate-500" title="Valor não publicado ou não numérico na fonte; não equivale a zero.">Não disponível</span>;
}

function IndicatorTiles({ locality, regionName }: { locality: Locality; regionName?: string }) {
  const tiles = INDICATORS.map((indicator) => ({ indicator, value: indicator.read(locality) }));
  const order: IndicatorKey[] = ["population", "density", "medianAge", "agingIndex", "sexRatio", "share60Plus"];
  tiles.sort((a, b) => order.indexOf(a.indicator.key) - order.indexOf(b.indicator.key));

  return (
    <section aria-labelledby="indicadores-titulo">
      <div className="flex flex-wrap items-baseline justify-between gap-2">
        <h2 id="indicadores-titulo" className="text-xl font-bold">Indicadores · {localityLabel(locality)}</h2>
        <p className="text-xs text-slate-500 dark:text-slate-400">
          {regionName ? `Região ${regionName} · ` : ""}Censo 2022 · data de referência 31/07–01/08/2022
        </p>
      </div>
      <div className="mt-4 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
        {tiles.map(({ indicator, value }) => {
          const formatted = formatNumber(value, indicator.decimals);
          return (
            <article key={indicator.key} className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800">
              <h3 className="text-sm font-medium text-slate-600 dark:text-slate-300">{indicator.label}</h3>
              <p className="mt-2">
                {formatted === null ? <Missing /> : (
                  <>
                    <span className="text-3xl font-bold text-navy-900 dark:text-white">{formatted}{indicator.key === "share60Plus" ? "%" : ""}</span>{" "}
                    <span className="text-sm text-slate-600 dark:text-slate-300">{indicator.key === "share60Plus" ? "da população residente" : indicator.unit}</span>
                  </>
                )}
              </p>
              {indicator.key === "share60Plus" && (
                <p className="mt-1 text-sm text-slate-600 dark:text-slate-300">
                  {formatNumber(locality.derived.population60Plus) === null ? "Contagem não disponível" : `${formatNumber(locality.derived.population60Plus)} pessoas com 60 anos ou mais`}
                </p>
              )}
              {indicator.key === "sexRatio" && locality.indicators.men !== null && locality.indicators.women !== null && (
                <p className="mt-1 text-sm text-slate-600 dark:text-slate-300">
                  {formatNumber(locality.indicators.men)} homens e {formatNumber(locality.indicators.women)} mulheres (Tabela 9514)
                </p>
              )}
              {indicator.key === "density" && locality.indicators.areaKm2 !== null && (
                <p className="mt-1 text-sm text-slate-600 dark:text-slate-300">Área: {formatNumber(locality.indicators.areaKm2, 3)} km²</p>
              )}
              <SourceLink tableId={indicator.tableId} derived={indicator.derived} />
            </article>
          );
        })}
      </div>
    </section>
  );
}

/* ---------------------------------------------------------------- Pirâmide etária */

type PyramidRow = {
  label: string;
  fullLabel: string;
  men: number | null;
  women: number | null;
  menPct: number | null;
  womenPct: number | null;
  menCount: number | null;
  womenCount: number | null;
};

function percentTick(value: number) {
  const abs = Math.abs(value);
  return `${formatNumber(abs, Number.isInteger(abs) ? 0 : 1)}%`;
}

function PyramidTooltip({ active, payload }: TooltipProps<number, string>) {
  const row = payload?.[0]?.payload as PyramidRow | undefined;
  if (!active || !row) return null;
  const line = (label: string, color: string, pct: number | null, count: number | null) => (
    <p className="flex items-center gap-2">
      <span className="inline-block h-2.5 w-2.5 rounded-sm" style={{ background: color }} aria-hidden="true" />
      <span>{label}: {pct === null ? "não disponível" : `${formatNumber(pct, 2)}%`}{count === null ? "" : ` · ${formatNumber(count)} pessoas`}</span>
    </p>
  );
  return (
    <div className="rounded-lg border border-slate-200 bg-white px-3 py-2 text-xs shadow-lg dark:border-slate-700 dark:bg-navy-900">
      <p className="font-semibold">{row.fullLabel}</p>
      <div className="mt-1 space-y-0.5 text-slate-700 dark:text-slate-200">
        {line("Homens", "var(--viz-men)", row.menPct, row.menCount)}
        {line("Mulheres", "var(--viz-women)", row.womenPct, row.womenCount)}
      </div>
    </div>
  );
}

function AgePyramid({ locality }: { locality: Locality }) {
  const rows: PyramidRow[] = [...locality.ageGroups].reverse().map((group) => ({
    label: shortAgeLabel(group.label),
    fullLabel: group.label,
    men: group.menPct === null ? null : -group.menPct,
    women: group.womenPct,
    menPct: group.menPct,
    womenPct: group.womenPct,
    menCount: group.men,
    womenCount: group.women,
  }));
  const values = rows.flatMap((row) => [row.menPct, row.womenPct]).filter((value): value is number => value !== null);
  const hasData = values.length > 0;
  const step = Math.max(...values, 0) > 5 ? 2 : 1;
  const limit = Math.max(step, Math.ceil(Math.max(...values, 0) / step) * step);
  const ticks = Array.from({ length: (limit / step) * 2 + 1 }, (_, index) => -limit + index * step);

  return (
    <section aria-labelledby="piramide-titulo" className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800 sm:p-7">
      <div className="flex items-start gap-3">
        <BarChart3 className="mt-1 h-5 w-5 shrink-0 text-tech-600" aria-hidden="true" />
        <div>
          <h2 id="piramide-titulo" className="text-xl font-bold">Pirâmide etária · {localityLabel(locality)}</h2>
          <p id="piramide-descricao" className="mt-1 text-sm text-slate-600 dark:text-slate-300">
            Percentual da população residente do recorte em cada grupo de idade de 5 anos, por sexo (homens à esquerda, mulheres à direita).
            Censo 2022, data de referência 31/07–01/08/2022. Os percentuais são os publicados pelo IBGE, com duas casas decimais.
          </p>
        </div>
      </div>

      {!hasData ? <EmptyState text="Este recorte não tem dados de idade e sexo publicados nesta extração." /> : (
        <figure className="viz-root mt-5">
          <div className="flex flex-wrap items-center justify-between gap-3 text-xs text-slate-600 dark:text-slate-300">
            <ul className="flex flex-wrap gap-4" aria-label="Legenda">
              <li className="flex items-center gap-2"><span className="inline-block h-3 w-3 rounded-sm bg-[var(--viz-men)]" aria-hidden="true" /> Homens (à esquerda)</li>
              <li className="flex items-center gap-2"><span className="inline-block h-3 w-3 rounded-sm bg-[var(--viz-women)]" aria-hidden="true" /> Mulheres (à direita)</li>
            </ul>
            <span>Eixo horizontal: % da população residente do recorte · Eixo vertical: idade (anos)</span>
          </div>
          <div className="mt-3 h-[560px] w-full" aria-describedby="piramide-descricao">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={rows} layout="vertical" stackOffset="sign" barCategoryGap={2} margin={{ top: 4, right: 12, bottom: 4, left: 0 }} accessibilityLayer>
                <CartesianGrid horizontal={false} stroke="var(--viz-grid)" />
                <XAxis type="number" domain={[-limit, limit]} ticks={ticks} tickFormatter={percentTick} tick={{ fill: "var(--viz-text)", fontSize: 12 }} stroke="var(--viz-axis)" />
                <YAxis type="category" dataKey="label" width={52} tick={{ fill: "var(--viz-text)", fontSize: 12 }} stroke="var(--viz-axis)" interval={0} />
                <ReferenceLine x={0} stroke="var(--viz-axis)" />
                <Tooltip content={<PyramidTooltip />} cursor={{ fill: "var(--viz-cursor)" }} />
                <Bar dataKey="men" name="Homens" stackId="piramide" fill="var(--viz-men)" radius={[0, 4, 4, 0]} maxBarSize={24} isAnimationActive={false} />
                <Bar dataKey="women" name="Mulheres" stackId="piramide" fill="var(--viz-women)" radius={[0, 4, 4, 0]} maxBarSize={24} isAnimationActive={false} />
              </BarChart>
            </ResponsiveContainer>
          </div>
          <figcaption className="sr-only">Pirâmide etária de {localityLabel(locality)}. Os valores completos estão na tabela a seguir.</figcaption>
          <SourceLink tableId={9514} />
          <DataTableToggle summary="Ver os dados da pirâmide em tabela">
            <table className="w-full min-w-[640px] text-left text-sm">
              <caption className="px-4 py-3 text-left text-sm font-bold">
                População residente por sexo e grupo de idade · {localityLabel(locality)} · Censo 2022 (pessoas e % da população do recorte)
              </caption>
              <thead className="bg-slate-50 text-xs uppercase text-slate-500 dark:bg-navy-900 dark:text-slate-400">
                <tr>
                  <th scope="col" className="px-4 py-2">Grupo de idade</th>
                  <th scope="col" className="px-4 py-2 text-right">Homens (pessoas)</th>
                  <th scope="col" className="px-4 py-2 text-right">Homens (%)</th>
                  <th scope="col" className="px-4 py-2 text-right">Mulheres (pessoas)</th>
                  <th scope="col" className="px-4 py-2 text-right">Mulheres (%)</th>
                  <th scope="col" className="px-4 py-2 text-right">Total (pessoas)</th>
                  <th scope="col" className="px-4 py-2 text-right">Total (%)</th>
                </tr>
              </thead>
              <tbody className="tabular-nums">
                {locality.ageGroups.map((group) => (
                  <tr key={group.id} className="border-t border-slate-100 dark:border-slate-700">
                    <th scope="row" className="px-4 py-2 font-medium">{group.label}</th>
                    <NumberCell value={group.men} />
                    <NumberCell value={group.menPct} decimals={2} suffix="%" />
                    <NumberCell value={group.women} />
                    <NumberCell value={group.womenPct} decimals={2} suffix="%" />
                    <NumberCell value={group.total} />
                    <NumberCell value={group.totalPct} decimals={2} suffix="%" />
                  </tr>
                ))}
              </tbody>
            </table>
          </DataTableToggle>
        </figure>
      )}
    </section>
  );
}

function NumberCell({ value, decimals = 0, suffix = "" }: { value: number | null; decimals?: number; suffix?: string }) {
  const formatted = formatNumber(value, decimals);
  return (
    <td className="px-4 py-2 text-right">
      {formatted === null ? <span className="text-slate-500" title="Não publicado na fonte; não equivale a zero.">não disponível</span> : `${formatted}${suffix}`}
    </td>
  );
}

function DataTableToggle({ summary, children }: { summary: string; children: ReactNode }) {
  return (
    <details className="mt-4 rounded-xl border border-slate-200 dark:border-slate-700">
      <summary className="flex cursor-pointer items-center gap-2 px-4 py-3 text-sm font-semibold">
        <Table2 className="h-4 w-4 text-tech-600" aria-hidden="true" /> {summary}
      </summary>
      <div className="overflow-x-auto border-t border-slate-200 dark:border-slate-700">{children}</div>
    </details>
  );
}

/* ------------------------------------------------------- Comparação entre UFs */

type StateRow = { id: string; abbreviation: string; name: string; regionName: string; value: number; highlighted: boolean; labeled: boolean };

function StateTooltip({ active, payload, indicator }: TooltipProps<number, string> & { indicator: IndicatorDefinition }) {
  const row = payload?.[0]?.payload as StateRow | undefined;
  if (!active || !row) return null;
  return (
    <div className="rounded-lg border border-slate-200 bg-white px-3 py-2 text-xs shadow-lg dark:border-slate-700 dark:bg-navy-900">
      <p className="font-semibold">{row.name} ({row.abbreviation}) · Região {row.regionName}</p>
      <p className="mt-1 text-slate-700 dark:text-slate-200">{indicator.label}: {formatIndicator(row.value, indicator)}</p>
    </div>
  );
}

function formatIndicator(value: number | null, indicator: IndicatorDefinition) {
  const formatted = formatNumber(value, indicator.decimals);
  if (formatted === null) return "não disponível";
  return indicator.key === "share60Plus" ? `${formatted}%` : `${formatted} ${indicator.shortUnit}`;
}

const compact = new Intl.NumberFormat("pt-BR", { notation: "compact", maximumFractionDigits: 1 });

function StateComparison({
  data, states, country, selected, indicatorKey, onIndicatorChange,
}: {
  data: DemographicsDataset;
  states: Locality[];
  country: Locality | null;
  selected: Locality;
  indicatorKey: IndicatorKey;
  onIndicatorChange: (key: IndicatorKey) => void;
}) {
  const indicator = getIndicator(indicatorKey);
  const regionNames = new Map(data.localities.filter((l) => l.level === "N2").map((l) => [l.id, l.name]));
  const isHighlighted = (uf: Locality) =>
    selected.level === "N1" ? true : selected.level === "N2" ? uf.regionId === selected.id : uf.id === selected.id;

  const withValues = states.map((uf) => ({ uf, value: indicator.read(uf) }));
  const missing = withValues.filter((item) => item.value === null).map((item) => item.uf);
  const sorted = withValues
    .filter((item): item is { uf: Locality; value: number } => item.value !== null)
    .sort((a, b) => b.value - a.value);
  const rows: StateRow[] = sorted.map(({ uf, value }, index) => ({
    id: uf.id,
    abbreviation: uf.abbreviation ?? uf.name,
    name: uf.name,
    regionName: (uf.regionId && regionNames.get(uf.regionId)) || "—",
    value,
    highlighted: isHighlighted(uf),
    labeled: index === 0 || index === sorted.length - 1 || (selected.level === "N3" && uf.id === selected.id),
  }));
  const countryValue = country ? indicator.read(country) : null;
  const focusText = selected.level === "N1"
    ? "Todas as UFs aparecem em destaque."
    : selected.level === "N2"
      ? `UFs da Região ${selected.name} em destaque; as demais em cinza.`
      : `${selected.name} em destaque; as demais em cinza.`;

  const renderLabel = (props: LabelProps) => {
    const { x, y, width, height, index } = props as LabelProps & { index: number };
    const row = rows[index];
    if (!row?.labeled) return null;
    return (
      <text x={Number(x) + Number(width) + 6} y={Number(y) + Number(height) / 2} dominantBaseline="central" fontSize={12} fill="var(--viz-text-strong)">
        {formatIndicator(row.value, indicator)}
      </text>
    );
  };

  return (
    <section aria-labelledby="ufs-titulo" className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800 sm:p-7">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div className="flex items-start gap-3">
          <BarChart3 className="mt-1 h-5 w-5 shrink-0 text-tech-600" aria-hidden="true" />
          <div>
            <h2 id="ufs-titulo" className="text-xl font-bold">Comparação entre Unidades da Federação</h2>
            <p id="ufs-descricao" className="mt-1 max-w-3xl text-sm text-slate-600 dark:text-slate-300">
              {indicator.label} ({indicator.unit}) nas 27 UFs, do maior para o menor valor. A linha vertical marca o valor do Brasil. {focusText}
            </p>
          </div>
        </div>
        <label className="flex flex-col gap-1.5 text-sm font-semibold">
          Indicador comparado
          <select
            value={indicatorKey}
            onChange={(event) => onIndicatorChange(event.target.value as IndicatorKey)}
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 font-normal focus:border-tech-600 focus:outline-none dark:border-slate-700 dark:bg-navy-900"
          >
            {INDICATORS.map((item) => <option key={item.key} value={item.key}>{item.label}</option>)}
          </select>
        </label>
      </div>

      {rows.length === 0 ? <EmptyState text="Nenhuma UF tem valor publicado para este indicador nesta extração." /> : (
        <figure className="viz-root mt-5">
          <p className="text-xs text-slate-600 dark:text-slate-300">
            Eixo horizontal: {indicator.unit} · Eixo vertical: UF (sigla)
            {countryValue !== null && <> · Brasil: {formatIndicator(countryValue, indicator)}</>}
          </p>
          <div className="mt-3 w-full" style={{ height: rows.length * 24 + 56 }} aria-describedby="ufs-descricao">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={rows} layout="vertical" barCategoryGap={4} margin={{ top: 24, right: 96, bottom: 4, left: 0 }} accessibilityLayer>
                <CartesianGrid horizontal={false} stroke="var(--viz-grid)" />
                <XAxis
                  type="number"
                  domain={[0, "auto"]}
                  tickFormatter={(value: number) => (indicatorKey === "population" ? compact.format(value) : formatNumber(value, 0) ?? "")}
                  tick={{ fill: "var(--viz-text)", fontSize: 12 }}
                  stroke="var(--viz-axis)"
                />
                <YAxis type="category" dataKey="abbreviation" width={36} interval={0} tick={{ fill: "var(--viz-text)", fontSize: 12 }} stroke="var(--viz-axis)" />
                <Tooltip content={<StateTooltip indicator={indicator} />} cursor={{ fill: "var(--viz-cursor)" }} />
                {countryValue !== null && (
                  <ReferenceLine
                    x={countryValue}
                    stroke="var(--viz-ref)"
                    strokeWidth={1}
                    label={{ value: `Brasil: ${formatIndicator(countryValue, indicator)}`, position: "top", fill: "var(--viz-text-strong)", fontSize: 12 }}
                  />
                )}
                <Bar dataKey="value" name={indicator.label} radius={[0, 4, 4, 0]} maxBarSize={20} isAnimationActive={false}>
                  {rows.map((row) => <Cell key={row.id} fill={row.highlighted ? "var(--viz-series)" : "var(--viz-muted)"} />)}
                  <LabelList dataKey="value" content={renderLabel} />
                </Bar>
              </BarChart>
            </ResponsiveContainer>
          </div>
          <figcaption className="sr-only">Gráfico de barras: {indicator.label} por UF. Os valores completos estão na tabela a seguir.</figcaption>
          <SourceLink tableId={indicator.tableId} derived={indicator.derived} />
          {missing.length > 0 && (
            <p className="mt-2 text-xs text-slate-600 dark:text-slate-300">Sem valor publicado (fora do gráfico, não tratado como zero): {missing.map(localityLabel).join(", ")}.</p>
          )}
          <DataTableToggle summary="Ver a comparação entre UFs em tabela">
            <table className="w-full min-w-[480px] text-left text-sm">
              <caption className="px-4 py-3 text-left text-sm font-bold">{indicator.label} por UF · Censo 2022 · {indicator.unit}</caption>
              <thead className="bg-slate-50 text-xs uppercase text-slate-500 dark:bg-navy-900 dark:text-slate-400">
                <tr>
                  <th scope="col" className="px-4 py-2">UF</th>
                  <th scope="col" className="px-4 py-2">Grande Região</th>
                  <th scope="col" className="px-4 py-2 text-right">{indicator.label} ({indicator.shortUnit})</th>
                </tr>
              </thead>
              <tbody className="tabular-nums">
                {country && (
                  <tr className="border-t border-slate-100 bg-slate-50/60 dark:border-slate-700 dark:bg-navy-900/40">
                    <th scope="row" className="px-4 py-2 font-semibold">Brasil (referência)</th>
                    <td className="px-4 py-2">—</td>
                    <NumberCell value={countryValue} decimals={indicator.decimals} suffix={indicator.key === "share60Plus" ? "%" : ""} />
                  </tr>
                )}
                {[...sorted.map((item) => item.uf), ...missing].map((uf) => (
                  <tr key={uf.id} className="border-t border-slate-100 dark:border-slate-700">
                    <th scope="row" className="px-4 py-2 font-medium">{localityLabel(uf)}</th>
                    <td className="px-4 py-2">{(uf.regionId && regionNames.get(uf.regionId)) || "—"}</td>
                    <NumberCell value={indicator.read(uf)} decimals={indicator.decimals} suffix={indicator.key === "share60Plus" ? "%" : ""} />
                  </tr>
                ))}
              </tbody>
            </table>
          </DataTableToggle>
        </figure>
      )}
    </section>
  );
}

/* ------------------------------------------------ Definições, fontes, limitações */

function Definitions({ data }: { data: DemographicsDataset }) {
  return (
    <section aria-labelledby="definicoes-titulo" className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800 sm:p-7">
      <h2 id="definicoes-titulo" className="flex items-center gap-2 text-xl font-bold"><BookOpen className="h-5 w-5 text-tech-600" aria-hidden="true" /> Definições</h2>
      <dl className="mt-4 grid gap-4 md:grid-cols-2">
        {INDICATORS.map((indicator) => (
          <div key={indicator.key} className="rounded-xl bg-slate-50 p-4 dark:bg-navy-900">
            <dt className="font-semibold">{indicator.label}</dt>
            <dd className="mt-1 space-y-1 text-sm leading-6 text-slate-600 dark:text-slate-300">
              <p>{indicator.definition}</p>
              <p><span className="font-medium text-slate-800 dark:text-slate-100">Unidade:</span> {indicator.unit}.</p>
              <p>
                <span className="font-medium text-slate-800 dark:text-slate-100">Origem:</span>{" "}
                {indicator.derived ? "calculado pela plataforma a partir da " : "publicado pelo IBGE na "}
                <a href={SIDRA_TABLE_URL(indicator.tableId)} target="_blank" rel="noreferrer" className="text-tech-600 hover:underline">Tabela {indicator.tableId}</a>.
              </p>
            </dd>
          </div>
        ))}
        <div className="rounded-xl bg-slate-50 p-4 dark:bg-navy-900">
          <dt className="font-semibold">Percentual por sexo e grupo de idade (pirâmide)</dt>
          <dd className="mt-1 text-sm leading-6 text-slate-600 dark:text-slate-300">
            Variável “População residente - percentual do total geral” da Tabela 9514: participação de cada combinação de sexo e grupo de
            idade na população residente total do recorte, publicada pelo IBGE com duas casas decimais.
          </dd>
        </div>
        <div className="rounded-xl bg-slate-50 p-4 dark:bg-navy-900">
          <dt className="font-semibold">Dado ausente × zero</dt>
          <dd className="mt-1 text-sm leading-6 text-slate-600 dark:text-slate-300">
            “Não disponível” indica valor não publicado ou não numérico na fonte (símbolos do SIDRA como “...”, “..” ou “X”) e nunca é
            convertido em zero. Zero só aparece quando o IBGE publica zero (símbolo “-”). Nesta extração: {data.flags.length} valor(es) sinalizado(s).
          </dd>
        </div>
      </dl>
    </section>
  );
}

function Sources({ data }: { data: DemographicsDataset }) {
  const passed = data.checks.filter((check) => check.ok).length;
  return (
    <section aria-labelledby="fontes-titulo" className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800 sm:p-7">
      <h2 id="fontes-titulo" className="flex items-center gap-2 text-xl font-bold"><Database className="h-5 w-5 text-tech-600" aria-hidden="true" /> Fontes, versão e uso</h2>
      <ul className="mt-4 space-y-4 text-sm leading-6">
        {data.tables.map((table) => (
          <li key={table.id} className="rounded-xl border border-slate-200 p-4 dark:border-slate-700">
            <p className="font-semibold">
              <a href={table.sidraUrl} target="_blank" rel="noreferrer" className="inline-flex items-center gap-1 text-tech-600 hover:underline">
                IBGE, {table.survey} 2022 — Tabela {table.id}: {table.name} <ExternalLink className="h-3.5 w-3.5" aria-hidden="true" />
              </a>
            </p>
            <p className="mt-1 text-slate-600 dark:text-slate-300">
              Variáveis: {table.variables.map((variable) => `${variable.name} (${variable.unit})`).join("; ")}.{" "}
              <a href={table.apiUrl} target="_blank" rel="noreferrer" className="text-tech-600 hover:underline">Consulta exata na API</a>.
            </p>
            {table.notes.length > 0 && (
              <details className="mt-2">
                <summary className="cursor-pointer text-xs font-semibold text-slate-600 dark:text-slate-300">Notas do IBGE para esta tabela</summary>
                <ul className="mt-2 list-disc space-y-1 pl-5 text-xs text-slate-600 dark:text-slate-300">{table.notes.map((note) => <li key={note}>{note}</li>)}</ul>
              </details>
            )}
          </li>
        ))}
        <li className="rounded-xl border border-slate-200 p-4 dark:border-slate-700">
          <p className="font-semibold">Data de referência e conceito de população</p>
          <p className="mt-1 text-slate-600 dark:text-slate-300">
            {data.source.referenceDateLabel}; coleta iniciada em {data.source.collectionStart}. {data.source.populationConcept}{" "}
            <a href={data.source.referenceDateSourceUrl} target="_blank" rel="noreferrer" className="text-tech-600 hover:underline">IBGE — Censo 2022, conceitos e métodos</a>.
          </p>
        </li>
        <li className="rounded-xl border border-slate-200 p-4 dark:border-slate-700">
          <p className="font-semibold">Siglas e regiões das UFs</p>
          <p className="mt-1 text-slate-600 dark:text-slate-300">
            <a href={data.source.localitiesApiUrl} target="_blank" rel="noreferrer" className="text-tech-600 hover:underline">API de localidades do IBGE</a> (usada apenas para nomes, siglas e região de cada UF).
          </p>
        </li>
        <li className="rounded-xl border border-slate-200 p-4 dark:border-slate-700">
          <p className="font-semibold">Versão e reprodutibilidade</p>
          <p className="mt-1 text-slate-600 dark:text-slate-300">
            Dados extraídos em {formatDate(data.generatedAt)} pelo script <code className="rounded bg-slate-100 px-1 dark:bg-navy-900">{data.generatedBy}</code>{" "}
            (comando <code className="rounded bg-slate-100 px-1 dark:bg-navy-900">npm run data:demografia</code>), via{" "}
            <a href={data.source.apiDocsUrl} target="_blank" rel="noreferrer" className="text-tech-600 hover:underline">API de agregados v3 do IBGE</a>.{" "}
            Verificações de consistência aprovadas: {passed} de {data.checks.length} (por exemplo, soma das UFs = Brasil e soma dos grupos de idade = população total).
          </p>
          <a href={DEMOGRAPHICS_DATA_URL} download className="mt-2 inline-flex items-center gap-2 rounded-lg border border-slate-300 px-3 py-2 text-xs font-semibold hover:bg-slate-50 dark:border-slate-700 dark:hover:bg-navy-900">
            <Download className="h-3.5 w-3.5" aria-hidden="true" /> Baixar o conjunto de dados (JSON)
          </a>
        </li>
        <li className="rounded-xl border border-slate-200 p-4 dark:border-slate-700">
          <p className="font-semibold">Condições de uso</p>
          <p className="mt-1 text-slate-600 dark:text-slate-300">
            {data.source.termsOfUse}{" "}
            <a href={data.source.termsUrl} target="_blank" rel="noreferrer" className="text-tech-600 hover:underline">Biblioteca do IBGE — autorização de uso de dados</a>.
            Os indicadores marcados como cálculo da plataforma são de responsabilidade da equipe PLN-COVID; fórmulas na seção Definições.
          </p>
        </li>
      </ul>
    </section>
  );
}

function Limitations({ data }: { data: DemographicsDataset }) {
  return (
    <section aria-labelledby="limitacoes-titulo" className="grid gap-6 lg:grid-cols-2">
      <div className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800 sm:p-7">
        <h2 id="limitacoes-titulo" className="flex items-center gap-2 text-xl font-bold"><AlertTriangle className="h-5 w-5 text-tech-600" aria-hidden="true" /> Limitações, cobertura e comparabilidade</h2>
        <ul className="mt-4 list-disc space-y-2 pl-5 text-sm leading-6 text-slate-600 dark:text-slate-300">
          <li><strong className="text-slate-800 dark:text-slate-100">Um único momento.</strong> Tudo se refere à data de referência do Censo 2022 ({data.source.referenceDateLabel.toLowerCase()}). Não há série para 2020, 2021 ou 2023 nesta página.</li>
          <li><strong className="text-slate-800 dark:text-slate-100">Coleta e revisões.</strong> Segundo a nota da Tabela 4714, os dados incluem o que foi coletado até 28/05/2023, com revisões até 07/07/2023; correções de 22/12/2023 alteraram totais do Pará, do Maranhão e das Regiões Norte e Nordeste.</li>
          <li><strong className="text-slate-800 dark:text-slate-100">Recorte territorial.</strong> Brasil, Grandes Regiões e UFs. Valores estaduais são agregados e escondem diferenças entre municípios e entre áreas urbanas e rurais.</li>
          <li><strong className="text-slate-800 dark:text-slate-100">Comparar com indicadores relativos.</strong> UFs têm tamanhos muito diferentes: use percentuais, razões e idade mediana para comparar estruturas; totais absolutos refletem sobretudo o tamanho da população. A densidade é uma média sobre toda a área.</li>
          <li><strong className="text-slate-800 dark:text-slate-100">Arredondamento.</strong> Percentuais publicados com duas casas decimais: um grupo pequeno pode aparecer como 0,00% sem ser vazio (confira a contagem na tabela), e a soma dos percentuais pode diferir de 100%.</li>
          <li><strong className="text-slate-800 dark:text-slate-100">Idade declarada.</strong> A idade inclui as duas formas de declaração registradas pelo IBGE (data de nascimento e idade presumida).</li>
          <li><strong className="text-slate-800 dark:text-slate-100">Sem relação causal.</strong> Ordenações e destaques não indicam que uma UF foi mais ou menos afetada pela COVID-19.</li>
        </ul>
      </div>
      <div className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800 sm:p-7">
        <h2 className="flex items-center gap-2 text-xl font-bold"><Info className="h-5 w-5 text-tech-600" aria-hidden="true" /> Dados ainda não disponíveis nesta página</h2>
        <ul className="mt-4 list-disc space-y-2 pl-5 text-sm leading-6 text-slate-600 dark:text-slate-300">
          <li>Casos, óbitos, internações e vacinação contra a COVID-19 por idade, sexo ou UF (sistemas do Ministério da Saúde, não integrados).</li>
          <li>População de 2020, 2021 e 2023 (estimativas e projeções do IBGE, não integradas): por isso não há taxas por habitante para esses anos.</li>
          <li>Municípios, cor ou raça e outras características do Censo 2022, publicadas pelo IBGE em outras tabelas.</li>
        </ul>
        <p className="mt-4 text-sm text-slate-600 dark:text-slate-300">
          Para o contexto histórico e textual da pandemia, consulte o{" "}
          <Link href="/covid-19" className="font-semibold text-tech-600 hover:underline">Painel COVID-19</Link>.
        </p>
      </div>
    </section>
  );
}
