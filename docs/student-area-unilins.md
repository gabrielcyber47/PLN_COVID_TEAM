# Área do Aluno e identidade Unilins

## Identidade visual

A interface usa a paleta publicada no [Kit de Mídia da Unilins](https://unilins.edu.br/midia-kit-unilins/):

| Uso | Cor |
| --- | --- |
| Azul-marinho | `#111147` |
| Azul-marinho de fundo | `#0E0E36` |
| Laranja | `#EF7F1A` |
| Laranja claro | `#FB7A2C` |
| Vermelho de destaque | `#CB3005` |
| Branco | `#FEFEFE` |

O cabeçalho usa os arquivos institucionais indicados no kit: [logo colorido](https://unilins.edu.br/wp-content/uploads/2026/07/Logo-unilins-cor-scaled-1.png) e [logo para fundo escuro](https://unilins.edu.br/wp-content/uploads/2026/07/Logo-unilins-Laranja-branco-scaled-1.png). A tipografia Inter já usada pela aplicação foi mantida; o kit consultado não especifica uma fonte de interface.

## Área do Aluno

- `GET /api/student/modules` retorna módulos publicados, conteúdo textual das aulas, referências, URLs de vídeo/material e aulas concluídas pelo aluno autenticado.
- `POST /api/student/lessons/{lessonId}/complete` conclui uma aula publicada e credita 50 XP uma única vez. A gravação do progresso e a atualização de XP são atômicas; o nível é recalculado a cada 100 XP.
- `GET /api/student/ranking` lista até 20 alunos que optaram por aparecer, ordenados por XP e com desempate estável pelo identificador.
- `PATCH /api/student/ranking-opt-out` recebe `{ "rankingOptOut": true|false }`. A preferência é persistida no perfil e validada no backend.

### Sorteio de questões da avaliação final

Cada quiz tem um banco de questões (40 por módulo) e mostra apenas `quizzes.questions_per_attempt` delas por tentativa (padrão 20). Quizzes com menos questões do que esse valor mostram todas.

- O sorteio é feito no servidor em `GET /api/student/modules` e guardado em `quiz_question_draws` (um por aluno e quiz). Recarregar a página mantém as mesmas questões.
- `POST /api/student/lessons/{lessonId}/assessment/submit` só aceita respostas exatamente para as questões sorteadas e calcula a nota sobre elas. Se o banco de questões mudou depois do sorteio, a API responde 409 e o aluno deve recarregar a página.
- Depois de cada envio, aprovado ou não, o servidor sorteia novas questões para a próxima tentativa e as devolve em `nextQuestions`, sem gabarito. A regra de XP não muda: só é creditado na primeira aprovação.
- Para mudar a quantidade de um quiz: `UPDATE quizzes SET questions_per_attempt = 20 WHERE slug = '<slug>';`

O banco já guarda texto, objetivos, algoritmo, exemplo, interpretação e referências das aulas. `video_url` e `materials_url` são campos opcionais; os botões aparecem na Área do Aluno quando URLs HTTP ou HTTPS forem cadastradas nesses campos. O pacote recebido não continha links de vídeo ou materiais externos, então nenhum foi inventado. Os módulos sem aulas cadastradas aparecem na trilha com esse estado indicado, sem conteúdo fictício.

## Sessão

O JWT e o cookie `pln_session` têm validade padrão de 30 dias e o cookie usa `HttpOnly` e `SameSite=Lax`. Em desenvolvimento HTTP, `SESSION_COOKIE_SECURE=false` permite o acesso local. Configure `SESSION_COOKIE_SECURE=true` no ambiente de produção HTTPS. `JWT_EXPIRATION_MS` e `SESSION_COOKIE_MAX_AGE_SECONDS` podem ajustar os prazos; mantenha-os alinhados.

O logout explícito limpa o cookie. Como qualquer credencial com prazo definido, a sessão também deixa de ser aceita após o vencimento do JWT.
