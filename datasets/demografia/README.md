# Dados demográficos — Censo Demográfico 2022 (IBGE)

Base populacional oficial usada pela página `/dados-demograficos` do frontend. **Não faz parte do corpus
textual** descrito em `datasets/covid_corpus_metadata.json`: são estatísticas populacionais do IBGE, mantidas
separadas para que contagens de textos nunca sejam apresentadas como dados da população.

| Item | Valor |
|---|---|
| Fonte | Instituto Brasileiro de Geografia e Estatística (IBGE) — Censo Demográfico 2022, Dados do Universo |
| Data de referência | Noite de 31/07/2022 para 01/08/2022 ([conceitos e métodos do Censo 2022](https://www.ibge.gov.br/estatisticas/sociais/populacao/22827-censo-demografico-2022.html?t=conceitos-e-metodos)) |
| Recorte geográfico | Brasil (N1), 5 Grandes Regiões (N2) e 27 Unidades da Federação (N3) |
| Unidade | Pessoas residentes; cada indicador traz a própria unidade (ver abaixo) |
| Arquivo gerado | `frontend/public/data/demografia/ibge-censo-2022.json` (servido em `/data/demografia/ibge-censo-2022.json`) |
| Script | `frontend/scripts/fetch-ibge-demografia.mjs` |
| Versão | Campo `generatedAt` do JSON (data e hora da extração) |

## Tabelas do SIDRA utilizadas

| Tabela | Conteúdo | Variáveis |
|---|---|---|
| [4714](https://sidra.ibge.gov.br/tabela/4714) | População residente, área territorial e densidade demográfica | População residente (pessoas); Área (km²); Densidade demográfica (hab/km²) |
| [9514](https://sidra.ibge.gov.br/tabela/9514) | População residente por sexo, idade e forma de declaração da idade | População residente (pessoas); percentual do total geral (%) — 21 grupos de 5 anos, sexo, forma de declaração = Total |
| [9515](https://sidra.ibge.gov.br/tabela/9515) | Índice de envelhecimento, idade mediana e razão de sexo | Índice de envelhecimento (65+ por 100 de 0–14 anos); Idade mediana (anos); Razão de sexo (homens por 100 mulheres) |

Siglas e regiões das UFs vêm da [API de localidades do IBGE](https://servicodados.ibge.gov.br/api/v1/localidades/estados).
As URLs exatas de cada consulta ficam no campo `tables[].apiUrl` do JSON.

## Indicadores calculados pela plataforma

Somente soma e divisão de valores publicados; nada é estimado ou imputado. Se algum componente faltar, o resultado é `null`.

- `derived.population60Plus` — soma dos grupos de 60 a 64 anos até 100 anos ou mais (Total por sexo), Tabela 9514.
- `derived.share60Plus` — `population60Plus ÷ população total (9514) × 100`, duas casas decimais.

Conforme orientação do IBGE, tabelas e gráficos com dados transformados identificam o responsável pela operação
(equipe PLN-COVID) — a página marca esses valores como "cálculo da plataforma".

## Dado ausente × zero

Valores não numéricos do SIDRA ("...", "..", "X") viram `null` e são listados em `flags`, com o símbolo e o significado.
O símbolo "-" (zero absoluto) vira `0` e também é listado. A página mostra `null` como "Não disponível", nunca como zero.

## Como atualizar

```bash
cd frontend
npm run data:demografia
```

Requer Node.js 18+ e acesso a `servicodados.ibge.gov.br`. O script falha sem gravar o arquivo se as verificações de
consistência não passarem (população da 4714 = total da 9514 = soma dos grupos de idade = homens + mulheres, para cada
recorte; soma das UFs = Brasil; soma das UFs de cada região = região). O resultado fica em `checks`.

## Uso e licença

A Biblioteca do IBGE informa que dados selecionados de publicações do IBGE podem ser utilizados por terceiros,
devendo ser citado o IBGE como fonte ([autorização de uso de dados](https://biblioteca.ibge.gov.br/biblioteca-servicos.html)).

## Limitações

- Retrata um único momento (2022); não há série de 2020, 2021 ou 2023.
- Nota da Tabela 4714: dados coletados até 28/05/2023, com revisões até 07/07/2023; correções de 22/12/2023 em
  Abel Figueiredo (PA) e São Pedro da Água Branca (MA) alteraram totais de PA, MA, Norte e Nordeste.
- Percentuais publicados com duas casas decimais: grupos pequenos podem aparecer como 0,00% sem ser vazios.
- Municípios, cor ou raça e dados epidemiológicos de COVID-19 (casos, óbitos, vacinação) não foram integrados.
