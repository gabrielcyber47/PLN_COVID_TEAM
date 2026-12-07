#!/usr/bin/env node
/**
 * Gera o conjunto de dados da página /dados-demograficos a partir da API pública
 * de agregados do IBGE (SIDRA), Censo Demográfico 2022.
 *
 * Uso (na pasta frontend/):  npm run data:demografia
 * Saída: public/data/demografia/ibge-censo-2022.json
 *
 * Regras:
 *  - Nenhum número é inventado ou estimado. Valores não numéricos do SIDRA viram
 *    `null` (dado ausente) e são registrados em `flags` com o símbolo original.
 *  - O símbolo "-" do SIDRA (zero absoluto) vira 0 e também é registrado em `flags`.
 *  - Indicadores calculados pela plataforma ficam em `derived`, com a fórmula; se
 *    algum componente estiver ausente, o resultado é `null`.
 *  - O script falha (exit 1) se as verificações de consistência não passarem.
 *
 * Requer Node.js 18+ (fetch nativo). Não usa dependências externas.
 */
import { mkdir, writeFile } from "node:fs/promises";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const API = "https://servicodados.ibge.gov.br/api/v3/agregados";
const LOCALIDADES_API = "https://servicodados.ibge.gov.br/api/v1/localidades/estados";
const PERIODO = "2022";
const LOCALIDADES = "N1[all]|N2[all]|N3[all]";
const OUTPUT = resolve(dirname(fileURLToPath(import.meta.url)), "../public/data/demografia/ibge-censo-2022.json");

// Notas das tabelas transcritas das páginas do SIDRA (a API não expõe as notas).
// Conferidas em 07/12/2026 em https://sidra.ibge.gov.br/tabela/<id>.
const TABLE_NOTES = {
  4714: [
    "Dados do Universo.",
    "Os dados apresentados foram atualizados em 27/10/23 e se referem aos dados coletados até o dia 28/05/2023, com a incorporação das revisões realizadas entre 29/05/2023 e 07/07/2023.",
    "Os dados referentes aos municípios Abel Figueiredo (PA) e São Pedro da Água Branca (MA) foram corrigidos no dia 22/12/2023, impactando nos totais dos estados do Pará e do Maranhão e nos totais das Grandes Regiões do Norte e Nordeste.",
  ],
  9514: [
    "Dados do Universo.",
    "Os dados referentes aos municípios Abel Figueiredo (PA) e São Pedro da Água Branca (MA) foram corrigidos no dia 22/12/2023, impactando nos totais dos estados do Pará e do Maranhão e nos totais das Grandes Regiões do Norte e Nordeste.",
  ],
  9515: [
    "Dados do Universo.",
    "Idade mediana: é a idade que separa a metade mais jovem da metade mais velha da população.",
    "Índice de envelhecimento: número de pessoas com 65 anos e mais de idade em relação a um grupo de 100 crianças de zero a 14 anos. IE = (P65+ / P0-14) x 100.",
    "Razão de sexo: número de homens em relação a um grupo de 100 mulheres. RS = (PH / PM) x 100.",
    "Os dados referentes aos municípios Abel Figueiredo (PA) e São Pedro da Água Branca (MA) foram corrigidos no dia 22/12/2023, impactando nos totais dos estados do Pará e do Maranhão e nos totais das Grandes Regiões do Norte e Nordeste.",
  ],
};

// Sinais convencionais do SIDRA para valores não numéricos.
const SYMBOL_MEANINGS = {
  "-": "Zero absoluto, não resultante de cálculo ou arredondamento.",
  "..": "Não se aplica dado numérico.",
  "...": "Dado numérico não disponível.",
  X: "Dado numérico omitido a fim de evitar a individualização da informação.",
};

const SEXO = { classificacao: 2, total: 6794, homens: 4, mulheres: 5 };
const IDADE = { classificacao: 287, total: 100362 };
const FORMA_DECLARACAO = { classificacao: 286, total: 113635 };
const EXPECTED_AGE_GROUPS = [
  "0 a 4 anos", "5 a 9 anos", "10 a 14 anos", "15 a 19 anos", "20 a 24 anos", "25 a 29 anos",
  "30 a 34 anos", "35 a 39 anos", "40 a 44 anos", "45 a 49 anos", "50 a 54 anos", "55 a 59 anos",
  "60 a 64 anos", "65 a 69 anos", "70 a 74 anos", "75 a 79 anos", "80 a 84 anos", "85 a 89 anos",
  "90 a 94 anos", "95 a 99 anos", "100 anos ou mais",
];
const FIRST_60_PLUS_INDEX = EXPECTED_AGE_GROUPS.indexOf("60 a 64 anos");

async function getJson(url, attempts = 3) {
  let lastError;
  for (let attempt = 1; attempt <= attempts; attempt += 1) {
    try {
      const response = await fetch(url, { signal: AbortSignal.timeout(90_000), headers: { Accept: "application/json" } });
      if (!response.ok) throw new Error(`HTTP ${response.status} em ${url}`);
      return await response.json();
    } catch (error) {
      lastError = error;
      if (attempt < attempts) await new Promise((done) => setTimeout(done, 2_000 * attempt));
    }
  }
  throw lastError;
}

const flags = [];

/** Converte um valor do SIDRA. Retorna number (inclusive 0) ou null para dado ausente. */
function parseValue(raw, context) {
  const text = String(raw ?? "").trim();
  if (/^-?\d+(\.\d+)?$/.test(text)) return Number(text);
  const meaning = SYMBOL_MEANINGS[text] ?? "Valor não numérico sem significado documentado; tratado como ausente.";
  flags.push({ ...context, symbol: text, meaning });
  return text === "-" ? 0 : null;
}

function tableUrls(id, query) {
  return { sidraUrl: `https://sidra.ibge.gov.br/tabela/${id}`, apiUrl: `${API}/${id}/${query}` };
}

async function loadTableMeta(id) {
  const meta = await getJson(`${API}/${id}/metadados`);
  return { meta, info: { id, name: meta.nome, survey: meta.pesquisa, notes: TABLE_NOTES[id] ?? [] } };
}

/** Códigos IBGE se repetem entre níveis (Brasil = 1 e Região Norte = 1): a chave inclui o nível. */
function localityKey(localidade) {
  return `${localidade.nivel.id}-${localidade.id}`;
}

function seriesByLocality(variableBlock) {
  const map = new Map();
  for (const result of variableBlock.resultados) {
    for (const serie of result.series) {
      map.set(localityKey(serie.localidade), { localidade: serie.localidade, raw: serie.serie[PERIODO], classificacoes: result.classificacoes });
    }
  }
  return map;
}

async function main() {
  const localities = new Map();
  const tables = [];

  // UFs: sigla e região (IBGE, API de localidades).
  const estados = await getJson(LOCALIDADES_API);
  const ufInfo = new Map(estados.map((uf) => [String(uf.id), { abbreviation: uf.sigla, regionId: String(uf.regiao.id) }]));

  function ensureLocality(localidade) {
    const id = localityKey(localidade);
    const code = String(localidade.id);
    if (!localities.has(id)) {
      const level = localidade.nivel.id;
      const uf = level === "N3" ? ufInfo.get(code) : undefined;
      localities.set(id, {
        id,
        ibgeCode: code,
        level,
        name: localidade.nome,
        abbreviation: uf?.abbreviation ?? null,
        regionId: uf ? `N2-${uf.regionId}` : null,
        indicators: {},
        ageGroups: [],
        derived: {},
      });
    }
    return localities.get(id);
  }

  // Tabela 4714 — população, área e densidade.
  {
    const query = `periodos/${PERIODO}/variaveis/93|6318|614?localidades=${LOCALIDADES}`;
    const { info } = await loadTableMeta(4714);
    const data = await getJson(`${API}/4714/${query}`);
    const fields = { 93: "population", 6318: "areaKm2", 614: "density" };
    for (const variable of data) {
      for (const [, entry] of seriesByLocality(variable)) {
        const locality = ensureLocality(entry.localidade);
        locality.indicators[fields[variable.id]] = parseValue(entry.raw, { localityId: locality.id, tableId: 4714, field: fields[variable.id] });
      }
    }
    tables.push({ ...info, ...tableUrls(4714, query), variables: data.map((v) => ({ id: Number(v.id), name: v.variavel, unit: v.unidade, field: fields[v.id] })) });
  }

  // Tabela 9515 — índice de envelhecimento, idade mediana e razão de sexo.
  {
    const query = `periodos/${PERIODO}/variaveis/10612|10613|8845?localidades=${LOCALIDADES}`;
    const { info } = await loadTableMeta(9515);
    const data = await getJson(`${API}/9515/${query}`);
    const fields = { 10612: "agingIndex", 10613: "medianAge", 8845: "sexRatio" };
    for (const variable of data) {
      for (const [, entry] of seriesByLocality(variable)) {
        const locality = ensureLocality(entry.localidade);
        locality.indicators[fields[variable.id]] = parseValue(entry.raw, { localityId: locality.id, tableId: 9515, field: fields[variable.id] });
      }
    }
    tables.push({ ...info, ...tableUrls(9515, query), variables: data.map((v) => ({ id: Number(v.id), name: v.variavel, unit: v.unidade, field: fields[v.id] })) });
  }

  // Tabela 9514 — população por sexo e grupos de idade de 5 anos.
  {
    const { meta, info } = await loadTableMeta(9514);
    const ageClass = meta.classificacoes.find((c) => c.id === IDADE.classificacao);
    const ageGroups = ageClass.categorias.filter((c) => c.nivel === 1);
    const labels = ageGroups.map((c) => c.nome);
    if (JSON.stringify(labels) !== JSON.stringify(EXPECTED_AGE_GROUPS)) {
      throw new Error(`Os grupos de idade da tabela 9514 mudaram: ${labels.join(", ")}`);
    }
    const ageIds = [IDADE.total, ...ageGroups.map((c) => c.id)];
    const classificacao = `${SEXO.classificacao}[${SEXO.total},${SEXO.homens},${SEXO.mulheres}]|${IDADE.classificacao}[${ageIds.join(",")}]|${FORMA_DECLARACAO.classificacao}[${FORMA_DECLARACAO.total}]`;
    const query = `periodos/${PERIODO}/variaveis/93|1000093?localidades=${LOCALIDADES}&classificacao=${classificacao}`;
    const data = await getJson(`${API}/9514/${query}`);

    // cells[localityId][sexId][ageId] = { count, pct }
    const cells = new Map();
    for (const variable of data) {
      const key = variable.id === "93" ? "count" : "pct";
      for (const result of variable.resultados) {
        const sexId = Number(Object.keys(result.classificacoes.find((c) => c.id === String(SEXO.classificacao)).categoria)[0]);
        const ageId = Number(Object.keys(result.classificacoes.find((c) => c.id === String(IDADE.classificacao)).categoria)[0]);
        for (const serie of result.series) {
          const locality = ensureLocality(serie.localidade);
          const value = parseValue(serie.serie[PERIODO], { localityId: locality.id, tableId: 9514, field: `${key}:sexo=${sexId}:idade=${ageId}` });
          if (!cells.has(locality.id)) cells.set(locality.id, new Map());
          const bySex = cells.get(locality.id);
          if (!bySex.has(sexId)) bySex.set(sexId, new Map());
          const byAge = bySex.get(sexId);
          byAge.set(ageId, { ...(byAge.get(ageId) ?? {}), [key]: value });
        }
      }
    }

    for (const [localityId, bySex] of cells) {
      const locality = localities.get(localityId);
      const cell = (sexId, ageId) => bySex.get(sexId)?.get(ageId) ?? { count: null, pct: null };
      locality.indicators.populationBySexTotal = cell(SEXO.total, IDADE.total).count;
      locality.indicators.men = cell(SEXO.homens, IDADE.total).count;
      locality.indicators.women = cell(SEXO.mulheres, IDADE.total).count;
      locality.indicators.menPct = cell(SEXO.homens, IDADE.total).pct;
      locality.indicators.womenPct = cell(SEXO.mulheres, IDADE.total).pct;
      locality.ageGroups = ageGroups.map((group) => ({
        id: group.id,
        label: group.nome,
        men: cell(SEXO.homens, group.id).count,
        women: cell(SEXO.mulheres, group.id).count,
        total: cell(SEXO.total, group.id).count,
        menPct: cell(SEXO.homens, group.id).pct,
        womenPct: cell(SEXO.mulheres, group.id).pct,
        totalPct: cell(SEXO.total, group.id).pct,
      }));

      // Indicador derivado: pessoas de 60 anos ou mais (soma dos grupos publicados).
      const olderGroups = locality.ageGroups.slice(FIRST_60_PLUS_INDEX);
      const older = olderGroups.some((g) => g.total === null) ? null : olderGroups.reduce((sum, g) => sum + g.total, 0);
      const base = locality.indicators.populationBySexTotal;
      locality.derived.population60Plus = older;
      locality.derived.share60Plus = older === null || !base ? null : Math.round((older / base) * 10_000) / 100;
    }

    tables.push({
      ...info,
      ...tableUrls(9514, query),
      variables: data.map((v) => ({ id: Number(v.id), name: v.variavel, unit: v.unidade })),
      classifications: [
        { id: SEXO.classificacao, name: "Sexo", categories: ["Total", "Homens", "Mulheres"] },
        { id: IDADE.classificacao, name: "Idade", categories: ["Total", ...EXPECTED_AGE_GROUPS] },
        { id: FORMA_DECLARACAO.classificacao, name: "Forma de declaração da idade", categories: ["Total (data de nascimento + idade presumida)"] },
      ],
    });
  }

  // Verificações de consistência (somas exatas entre tabelas e categorias publicadas).
  const checks = [];
  const order = { N1: 0, N2: 1, N3: 2 };
  const list = [...localities.values()].sort((a, b) => order[a.level] - order[b.level] || Number(a.ibgeCode) - Number(b.ibgeCode));
  for (const locality of list) {
    const pop4714 = locality.indicators.population;
    const pop9514 = locality.indicators.populationBySexTotal;
    const sumAges = locality.ageGroups.every((g) => g.total !== null) ? locality.ageGroups.reduce((s, g) => s + g.total, 0) : null;
    const sumSexes = locality.indicators.men !== null && locality.indicators.women !== null ? locality.indicators.men + locality.indicators.women : null;
    const ok = pop4714 !== null && pop4714 === pop9514 && pop9514 === sumAges && pop9514 === sumSexes;
    checks.push({ localityId: locality.id, description: "População 4714 = total 9514 = soma dos grupos de idade = homens + mulheres", ok });
  }
  const ufs = list.filter((l) => l.level === "N3");
  const regions = list.filter((l) => l.level === "N2");
  const brasil = list.find((l) => l.level === "N1");
  const sumUfs = ufs.reduce((s, l) => s + (l.indicators.population ?? Number.NaN), 0);
  checks.push({ localityId: "N1-1", description: "Soma das 27 UFs = Brasil (tabela 4714)", ok: Boolean(brasil) && ufs.length === 27 && sumUfs === brasil.indicators.population });
  for (const region of regions) {
    const sumRegion = ufs.filter((u) => u.regionId === region.id).reduce((s, u) => s + (u.indicators.population ?? Number.NaN), 0);
    checks.push({ localityId: region.id, description: "Soma das UFs da região = população da região (tabela 4714)", ok: sumRegion === region.indicators.population });
  }
  checks.push({ localityId: "N1-1", description: "5 Grandes Regiões e 27 UFs presentes; todas as UFs com sigla e região", ok: regions.length === 5 && ufs.every((u) => u.abbreviation && regions.some((r) => r.id === u.regionId)) });

  const failed = checks.filter((c) => !c.ok);
  if (failed.length) {
    console.error("Falha nas verificações de consistência:", failed);
    process.exit(1);
  }

  const dataset = {
    schemaVersion: 1,
    title: "Indicadores demográficos — Censo Demográfico 2022 (IBGE)",
    generatedAt: new Date().toISOString(),
    generatedBy: "frontend/scripts/fetch-ibge-demografia.mjs",
    source: {
      publisher: "Instituto Brasileiro de Geografia e Estatística (IBGE)",
      survey: "Censo Demográfico 2022",
      dataScope: "Dados do Universo",
      period: PERIODO,
      referenceDateLabel: "Noite de 31/07/2022 para 01/08/2022",
      referenceDateSourceUrl: "https://www.ibge.gov.br/estatisticas/sociais/populacao/22827-censo-demografico-2022.html?t=conceitos-e-metodos",
      collectionStart: "01/08/2022",
      populationConcept: "População residente (\"de direito\"): pessoas enumeradas no local de residência habitual.",
      termsOfUse: "Dados selecionados de publicações do IBGE podem ser utilizados por terceiros, devendo ser citado como fonte o IBGE; tabelas e gráficos com dados transformados devem identificar em nota o responsável pela operação.",
      termsUrl: "https://biblioteca.ibge.gov.br/biblioteca-servicos.html",
      apiDocsUrl: "https://servicodados.ibge.gov.br/api/docs/agregados?versao=3",
      localitiesApiUrl: LOCALIDADES_API,
    },
    tables,
    derivedIndicators: [
      {
        field: "population60Plus",
        name: "Pessoas com 60 anos ou mais",
        unit: "Pessoas",
        formula: "Soma da população residente (Total por sexo) dos grupos de 60 a 64 anos até 100 anos ou mais — Tabela 9514.",
        responsible: "Equipe da plataforma PLN-COVID (cálculo automático em frontend/scripts/fetch-ibge-demografia.mjs)",
      },
      {
        field: "share60Plus",
        name: "Participação de pessoas com 60 anos ou mais",
        unit: "% da população residente",
        formula: "Pessoas com 60 anos ou mais ÷ população residente total (Tabela 9514) × 100, arredondado a 2 casas decimais.",
        responsible: "Equipe da plataforma PLN-COVID (cálculo automático em frontend/scripts/fetch-ibge-demografia.mjs)",
      },
    ],
    symbols: SYMBOL_MEANINGS,
    flags,
    checks,
    localities: list,
  };

  await mkdir(dirname(OUTPUT), { recursive: true });
  await writeFile(OUTPUT, `${JSON.stringify(dataset, null, 2)}\n`, "utf8");
  console.log(`OK: ${list.length} recortes, ${flags.length} valores sinalizados, ${checks.length} verificações aprovadas.`);
  console.log(`Arquivo gerado: ${OUTPUT}`);
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
