import { z } from "zod";

/** Arquivo gerado por `npm run data:demografia` (scripts/fetch-ibge-demografia.mjs). */
export const DEMOGRAPHICS_DATA_URL = "/data/demografia/ibge-censo-2022.json";

// `null` = dado ausente no SIDRA (ver `flags`); 0 = zero publicado. Nunca são confundidos.
const nullableNumber = z.number().nullable();

const ageGroupSchema = z.object({
  id: z.number(),
  label: z.string(),
  men: nullableNumber,
  women: nullableNumber,
  total: nullableNumber,
  menPct: nullableNumber,
  womenPct: nullableNumber,
  totalPct: nullableNumber,
});

const localitySchema = z.object({
  id: z.string(),
  ibgeCode: z.string(),
  level: z.enum(["N1", "N2", "N3"]),
  name: z.string(),
  abbreviation: z.string().nullable(),
  regionId: z.string().nullable(),
  indicators: z.object({
    population: nullableNumber,
    areaKm2: nullableNumber,
    density: nullableNumber,
    agingIndex: nullableNumber,
    medianAge: nullableNumber,
    sexRatio: nullableNumber,
    populationBySexTotal: nullableNumber,
    men: nullableNumber,
    women: nullableNumber,
    menPct: nullableNumber,
    womenPct: nullableNumber,
  }),
  ageGroups: z.array(ageGroupSchema),
  derived: z.object({
    population60Plus: nullableNumber,
    share60Plus: nullableNumber,
  }),
});

const tableSchema = z.object({
  id: z.number(),
  name: z.string(),
  survey: z.string(),
  notes: z.array(z.string()),
  sidraUrl: z.string().url(),
  apiUrl: z.string(),
  variables: z.array(z.object({ id: z.number(), name: z.string(), unit: z.string() }).passthrough()),
});

export const demographicsSchema = z.object({
  schemaVersion: z.literal(1),
  title: z.string(),
  generatedAt: z.string(),
  generatedBy: z.string(),
  source: z.object({
    publisher: z.string(),
    survey: z.string(),
    dataScope: z.string(),
    period: z.string(),
    referenceDateLabel: z.string(),
    referenceDateSourceUrl: z.string().url(),
    collectionStart: z.string(),
    populationConcept: z.string(),
    termsOfUse: z.string(),
    termsUrl: z.string().url(),
    apiDocsUrl: z.string().url(),
    localitiesApiUrl: z.string().url(),
  }),
  tables: z.array(tableSchema),
  derivedIndicators: z.array(z.object({ field: z.string(), name: z.string(), unit: z.string(), formula: z.string(), responsible: z.string() })),
  symbols: z.record(z.string()),
  flags: z.array(z.object({ localityId: z.string(), tableId: z.number(), field: z.string(), symbol: z.string(), meaning: z.string() })),
  checks: z.array(z.object({ localityId: z.string(), description: z.string(), ok: z.boolean() })),
  localities: z.array(localitySchema),
});

export type DemographicsDataset = z.infer<typeof demographicsSchema>;
export type Locality = DemographicsDataset["localities"][number];
export type AgeGroup = Locality["ageGroups"][number];

export type IndicatorKey = "share60Plus" | "medianAge" | "agingIndex" | "sexRatio" | "density" | "population";

export type IndicatorDefinition = {
  key: IndicatorKey;
  label: string;
  unit: string;
  shortUnit: string;
  decimals: number;
  tableId: number;
  /** true quando o número é calculado pela plataforma a partir de dados do IBGE. */
  derived: boolean;
  definition: string;
  read: (locality: Locality) => number | null;
};

export const INDICATORS: IndicatorDefinition[] = [
  {
    key: "population",
    label: "População residente",
    unit: "pessoas",
    shortUnit: "pessoas",
    decimals: 0,
    tableId: 4714,
    derived: false,
    definition: "Pessoas que tinham o domicílio como local de residência habitual na data de referência do Censo (população \"de direito\").",
    read: (l) => l.indicators.population,
  },
  {
    key: "density",
    label: "Densidade demográfica",
    unit: "habitantes por km²",
    shortUnit: "hab/km²",
    decimals: 2,
    tableId: 4714,
    derived: false,
    definition: "População residente dividida pela área da unidade territorial, publicada pelo IBGE. A média esconde a concentração da população em parte do território.",
    read: (l) => l.indicators.density,
  },
  {
    key: "medianAge",
    label: "Idade mediana",
    unit: "anos",
    shortUnit: "anos",
    decimals: 0,
    tableId: 9515,
    derived: false,
    definition: "Idade que separa a metade mais jovem da metade mais velha da população (nota da Tabela 9515).",
    read: (l) => l.indicators.medianAge,
  },
  {
    key: "agingIndex",
    label: "Índice de envelhecimento",
    unit: "pessoas de 65 anos ou mais por 100 pessoas de 0 a 14 anos",
    shortUnit: "por 100 de 0–14 anos",
    decimals: 2,
    tableId: 9515,
    derived: false,
    definition: "IE = (população de 65 anos ou mais ÷ população de 0 a 14 anos) × 100 (nota da Tabela 9515).",
    read: (l) => l.indicators.agingIndex,
  },
  {
    key: "sexRatio",
    label: "Razão de sexo",
    unit: "homens por 100 mulheres",
    shortUnit: "homens por 100 mulheres",
    decimals: 2,
    tableId: 9515,
    derived: false,
    definition: "RS = (população de homens ÷ população de mulheres) × 100 (nota da Tabela 9515).",
    read: (l) => l.indicators.sexRatio,
  },
  {
    key: "share60Plus",
    label: "Pessoas com 60 anos ou mais",
    unit: "% da população residente",
    shortUnit: "% da população",
    decimals: 2,
    tableId: 9514,
    derived: true,
    definition: "Soma dos grupos de 60 a 64 anos até 100 anos ou mais, dividida pela população residente total e multiplicada por 100. Cálculo da plataforma sobre a Tabela 9514.",
    read: (l) => l.derived.share60Plus,
  },
];

export function getIndicator(key: IndicatorKey): IndicatorDefinition {
  return INDICATORS.find((indicator) => indicator.key === key)!;
}

export function formatNumber(value: number | null | undefined, decimals = 0): string | null {
  if (value === null || value === undefined || Number.isNaN(value)) return null;
  return value.toLocaleString("pt-BR", { minimumFractionDigits: decimals, maximumFractionDigits: decimals });
}

export function formatDate(iso: string): string {
  const date = new Date(iso);
  return Number.isNaN(date.getTime())
    ? iso
    : date.toLocaleDateString("pt-BR", { day: "2-digit", month: "2-digit", year: "numeric", timeZone: "America/Sao_Paulo" });
}

/** "0 a 4 anos" → "0–4"; "100 anos ou mais" → "100+" (rótulo curto para eixos). */
export function shortAgeLabel(label: string): string {
  const range = label.match(/^(\d+) a (\d+) anos$/);
  if (range) return `${range[1]}–${range[2]}`;
  const open = label.match(/^(\d+) anos ou mais$/);
  return open ? `${open[1]}+` : label;
}

export function localityLabel(locality: Locality): string {
  return locality.abbreviation ? `${locality.name} (${locality.abbreviation})` : locality.name;
}
