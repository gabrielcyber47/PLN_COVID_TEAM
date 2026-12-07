# Revisão de integração — PLN-COVID

Responsável pela revisão: Vitor Fongaro (integração e revisão final).
Data da rodada: 07/12/2026. Branch revisada: `modulos`, já com a `main` integrada (merge `6212dd0`) e com os módulos 3 e 4 do Matheus (`177c65e`, migração V12).

Esta matriz registra apenas o que foi executado nesta rodada. Itens não testados aparecem como "Não testado", sem resultado presumido.

## Como a verificação foi feita

| Verificação | Comando / procedimento | Resultado |
| --- | --- | --- |
| Merge `main` → `modulos` | `git merge origin/main` | 1 conflito em `Navbar.tsx`, resolvido mantendo as duas mudanças |
| Build do frontend | `npm ci && npm run build` (Next.js 15.5) | Passou: 13 rotas geradas, lint e tipos sem erro |
| Build do backend | `mvn -DskipTests package` (Java 21) | Passou |
| Migrações | Backend iniciado contra PostgreSQL 16 vazio | 14 migrações aplicadas (V1 a V12), sem erro |
| Fluxo de avaliação | Script contra a API real: usuário de teste, sessão JWT de desenvolvimento, 8 quizzes | Ver matriz abaixo |
| Exemplos Python das aulas | Os trechos `python_code` do banco executados em Python 3.11 com as versões de `nlp-service/requirements.txt` | 27 de 27 (módulos 1, 2, 5–8) e 6 de 6 (módulos 3 e 4, V12) sem erro |
| Serviço de PLN | `pytest` em `nlp-service/` | 6 passaram |

Não foi testado nesta rodada: login real com Google, telas no navegador (desktop/celular), painel admin, deploy na Vercel.

## Situação do merge entre `main` e `modulos`

- O merge já feito na `main` (`78a9826`) está correto: nenhum arquivo dos módulos 1, 2, 5, 6, 7 e 8 foi perdido.
- A `main` trouxe: preparação para deploy na Vercel, Next atualizado, laboratório e página do aluno atualizados, proxy de PLN com tratamento de erro.
- A `modulos` trouxe: página dos desenvolvedores, fotos e redirecionamento de `/equipe` para `/desenvolvedores`.
- A `main` ainda não tem a página dos desenvolvedores. Para ela chegar à `main`, é preciso fazer o merge de `modulos` na `main`.

## Matriz de revisão

Severidade: **Alta** bloqueia a entrega; **Média** gera divergência visível ou risco; **Baixa** é ajuste.

| # | Item | Passos | Esperado | Observado | Severidade | Responsável |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Módulo 3: conteúdo e quiz | Contar seções e questões do módulo 3 no banco | Conteúdo completo, ≥ 3 atividades, 40 questões | Resolvido na V12: 1 aula, 3 seções com código e exercício, 40 questões (gabarito 11/11/9/9) | — Passou | Matheus |
| 2 | Módulo 4: conteúdo e quiz | Idem para o módulo 4 | Conteúdo completo e 40 questões | Resolvido na V12: 1 aula, 3 seções com código e exercício, 40 questões (gabarito 10/10/10/10) | — Passou | Matheus |
| 3 | Banco lista 10 módulos | `SELECT * FROM modules WHERE published` | Mesmos 8 módulos em todo o sistema | Módulos 9 (Desinformação) e 10 (Projeto Final) publicados e vazios; aparecem na Área do Aluno | Média | Integração (Vitor), após combinar com o grupo |
| 4 | Home lista 10 módulos fixos | Abrir `frontend/src/app/page.tsx` | 8 módulos, títulos iguais aos do banco, links para a trilha | Lista fixa com 10 itens, título "(10 Módulos)", cartões sem link | Média | Marcelo |
| 5 | Títulos divergentes home × banco | Comparar títulos | Mesmos títulos | Ex.: módulo 3 "Preparação e Limpeza de Dados" (home) × "...Dados Textuais" (banco); separador "—" nos módulos 1–5 e "-" nos 6–10 | Baixa | Marcelo (home) / donos dos módulos (banco) |
| 6 | Página de dados demográficos | Procurar rota/página | Página com fontes, período e unidade | Entregue na `main` (`6c3630c`, Censo 2022/IBGE), rota `/dados-demograficos` no menu, build passa. Conteúdo, fontes e responsividade ainda não revisados | Média (revisão pendente) | Vitor (revisão) / Vinícius Esteves |
| 7 | Laboratório de PLN público | Ver `SecurityConfig` (vindo da `main`) | Definido pelo grupo | `/api/nlp/**` passou a aceitar chamadas sem login, sem limite de requisições (a doc de arquitetura cita "Validação + Rate Limit") | Média | Gabriel |
| 8 | Sem sessão | `GET /student/modules` e envio de avaliação sem cookie | 401 | 401 nos dois | — Passou | Lucas |
| 9 | Gabarito protegido | Inspecionar resposta de `GET /student/modules` | Sem `correct_option`/explicação antes do envio | Nenhuma questão com gabarito exposto | — Passou | Lucas |
| 10 | Sorteio estável | Carregar módulos duas vezes | Mesmas questões | Mesmas questões | — Passou | Lucas |
| 11 | Questões por tentativa | Cada quiz | 20 de 40 (ou todas, se < 20) | 20 de 40 nos 8 módulos | — Passou | Lucas |
| 12 | Envio incompleto | Enviar 19 de 20 respostas | 400 | 400 em todos os quizzes | — Passou | Lucas |
| 13 | Reprovação | Enviar todas erradas | Nota 0, sem XP, feedback por questão, novo sorteio | Assim em todos os quizzes | — Passou | Lucas |
| 14 | Aprovação | Enviar todas certas | Aprovado, +50 XP, aula concluída | Assim em todos os quizzes | — Passou | Lucas |
| 15 | Nova aprovação | Aprovar de novo | Sem XP adicional | `xpAwarded = 0`, `alreadyCompleted = true` | — Passou | Lucas |
| 16 | Sorteio antigo | Reenviar respostas do sorteio anterior | 409 | 409 nos 8 quizzes | — Passou | Lucas |
| 17 | Persistência | Recarregar após aprovar os 8 quizzes | 8 aulas concluídas, XP = 8 × 50 | 8 aulas concluídas, XP 0 → 400; 24 tentativas gravadas | — Passou | Lucas |
| 18 | Qualidade do banco de questões | Consultas SQL por quiz | 40 questões, 4 alternativas, gabarito válido, feedback, sem enunciado repetido | 8 módulos × 40 = 320 questões, todas OK | — Passou | Donos dos módulos |
| 19 | Exemplos Python | Executar os 33 trechos do banco | Executam com as dependências do projeto | 33/33 OK | — Passou | Donos dos módulos |
| 20 | Migrações | Banco vazio → V12 | Sem erro e sem editar migração já aplicada | OK; nenhuma migração existente foi alterada no histórico | — Passou | Todos |
| 21 | Links internos | Conferir `href` de páginas e menu | Toda rota existe | Todas existem; `/equipe` redireciona para `/desenvolvedores` | — Passou | Valter |
| 23 | Link "Módulos" do menu | Comparar `Navbar.tsx` após o merge `edbd78a` | Logado vai para `/modulos` (mudança da `main`) | O merge `edbd78a` voltou o link para `/#modulos` sempre; restaurado no merge seguinte da `modulos` | — Corrigido | Vitor |
| 22 | Página dos desenvolvedores | Conferir `data/desenvolvedores.ts` e fotos | Cada pessoa uma vez, foto existente | 10 pessoas, todas as fotos existem com o nome exato do arquivo | — Passou | Valter |

## Pendências bloqueantes

1. Revisar o conteúdo da página de dados demográficos (Vitor, com o Vinícius).
2. Decidir com o grupo o destino dos módulos 9 e 10 (despublicar por migração nova ou manter).
3. Home com os 8 módulos reais e links (Marcelo).

## Combinado para as próximas migrações

A última migração é a **V12**. Novas migrações precisam de número **maior que 12** (V13, V14...). Um número menor, como `V8_x` ou `V3_x`, é recusado pelo Flyway em bancos que já estão na V12. Para evitar duas pessoas usarem o mesmo número, avisem no grupo antes de criar a migração.
