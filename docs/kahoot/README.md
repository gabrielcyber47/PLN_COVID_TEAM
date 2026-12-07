# Kahoot integrado — entrega de Lucas Heitor

Base inspecionada: ZIP do commit `9a2e00148b0ab032684d5146696c7ea8c18dad12`.

## Funcionamento e decisões

O quiz é interno à plataforma, não uma integração com o serviço comercial Kahoot. O frontend usa Next.js/React/TS e a API Spring Boot/Java 21 autentica cada chamada com o JWT assinado no cookie HttpOnly `pln_session`. O serviço de PLN FastAPI não participa da correção. A estrutura existente é um quiz por aula, ligado ao módulo. O banco PostgreSQL mantém `quiz_attempts`, `quiz_question_draws`, `user_progress` e `users.xp/level`.

- Padrão proposto: 20 questões de conteúdo por módulo (160 para módulos 1–8), 10 sorteadas por tentativa; o painel admin configura `questions_per_attempt`. Se o banco de uma aula for menor, usa todas as disponíveis. A migração V12 muda o padrão de 20 para 10 nos quizzes de aula que tinham 20; outras quantidades configuradas, notas, XP e perguntas permanecem.
- O sorteio é persistido por usuário/quiz. Recarregar não altera uma tentativa ativa. Não há duplicatas em um sorteio. Quando há questões excedentes, a tentativa seguinte não tem exatamente o mesmo conjunto, mas pode compartilhar perguntas. Se todas forem utilizadas, muda-se a ordem quando possível.
- O servidor valida sessão, publicação de aula/módulo, token da tentativa, conjunto exato de IDs e alternativas inteiras no intervalo correto. O gabarito, feedback e ordem original da questão não são enviados no GET. O frontend envia todas as respostas juntas; o feedback aparece após a correção (não antes), com destaque de alternativa correta, erro e acertos faltantes.
- A pontuação mantém a regra de arredondamento já existente, e `min_score` é a fonte de verdade. Ex.: 7/10 com 70% de mínimo aprova. O XP usa `xp_reward` do quiz. A transação registra tentativa, atualiza progresso e concede XP só se a conclusão for nova; a constraint única de progresso e o `ON CONFLICT` evitam XP duplicado. Token rotacionado e índice único impedem reenvio da tentativa. Reprovar depois de já aprovar não desfaz progresso anterior.
- Salvar o currículo pelo admin invalida os sorteios ativos dos quizzes salvos (o editor atual salva o currículo inteiro); o aluno precisa recarregar. Tentativas históricas não são apagadas por esta invalidação. O comportamento preexistente de exclusão explícita de conteúdo no admin não foi alterado.
- Sem sessão retorna 401; a administração continua limitada ao papel ADMIN. Usuários autenticados que podem acessar a área do aluno podem realizar o quiz, inclusive admins em modo de aluno, como no projeto original.

## Conteúdo dos colegas

Não substituímos perguntas já existentes nem criamos conteúdo em nome dos colegas. O ZIP traz 40 questões em vários quizzes já populados, quatro questões de limpeza no seed V7 e o módulo 4 cadastrado sem aula/quiz. Existem também módulos 9 e 10 cadastrados. Confirmar com a equipe se o escopo de 160 perguntas será dos módulos 1–8 e se devem complementar ou substituir os bancos existentes. A integração permanece por aula, preservando a regra de XP por aula.

Cada responsável deve entregar um JSON seguindo `modelo-questoes.json` (uma entrada por questão, 20 por módulo, separadas por aula/quiz quando necessário). O exemplo não é importado automaticamente. Combinar slugs com os responsáveis antes de cadastrar. Campos: `question_slug` único dentro do quiz, `statement`, `options` com exatamente quatro textos diferentes, `correct_option` inteiro de 0 a 3 (A=0, B=1, C=2, D=3), `explanation`, `feedback_correct` e `feedback_incorrect`. Não enviar dados pessoais. O editor admin permite cadastrar questões manualmente; o formato também pode ser usado para preparar uma migração aditiva futura. Não alterar migrações antigas. O admin legado aceita 2–6 alternativas para não invalidar conteúdos antigos; o padrão combinado para os novos bancos é quatro.

## Arquivos e migração

- `backend/src/main/java/br/edu/plncovid/controller/StudentController.java`: validação, correção, token, sorteio e feedback.
- `backend/src/main/java/br/edu/plncovid/service/QuizRules.java`: regras puras de sorteio/nota.
- `backend/src/main/java/br/edu/plncovid/controller/AdminController.java`: configuração da quantidade e invalidação de sorteios após edição.
- `backend/src/main/resources/db/migration/V12__kahoot_attempt_tokens.sql`: colunas de token, índice único e padrão de quantidade. Nenhuma migração V1–V11 foi modificada.
- `frontend/src/app/modulos/page.tsx` e `frontend/src/app/admin/page.tsx`: interface, envio, resultado e configuração.
- `backend/src/test/java/br/edu/plncovid/`: testes unitários e integração opcional com PostgreSQL.

## Executar e verificar

Na raiz, com Docker Desktop instalado e `.env` configurado conforme README original:

```powershell
Copy-Item .env.example .env # somente se não existir .env
 docker compose up --build
```

Acesse `http://localhost:3000`, faça login Google (credenciais OAuth locais necessárias), abra Módulos e selecione uma aula com quiz. O Flyway aplica V12 na inicialização do backend. Frontend e backend novos precisam ser publicados juntos, pois a API de envio agora exige `drawToken`. Não execute `docker compose down -v` se quiser manter o banco.

Testes unitários, com Java 21 e Maven:

```powershell
cd backend
mvn test
```

Integração opcional **somente em banco local de teste** com PostgreSQL iniciado e variáveis SPRING_DATASOURCE_* adequadas (a configuração padrão aponta para localhost). O teste cria registros de teste e reverte a transação:

```powershell
# na raiz do projeto
 docker compose up -d postgres
cd backend
$env:KAHOOT_DB_TEST = 'true'
mvn -Dtest=KahootIntegrationTest test
Remove-Item Env:KAHOOT_DB_TEST
```

Frontend: `cd frontend`, `npm ci`, `npm run build`.

Teste independente sem Maven (na raiz, JDK 21):

```powershell
javac -d .quiz-test backend/src/main/java/br/edu/plncovid/service/QuizRules.java docs/kahoot/QuizSmoke.java
java -cp .quiz-test QuizSmoke
Remove-Item -Recurse -Force .quiz-test
```

## Verificação executada no ambiente de entrega

- `javac` e `java`: compilação isolada de QuizRules e 1.000 sorteios sem duplicatas, mudança do conjunto, banco pequeno, notas/limites e rejeição de alternativas inválidas: PASS.
- Parser TypeScript (TSX) para `modulos/page.tsx` e `admin/page.tsx`: sem erros de sintaxe.
- `git diff --check`: sem erros de whitespace.
- Não foi possível executar `mvn test`, integração com PostgreSQL, OAuth, build Next.js completo nem testes concorrentes reais: Maven, Docker, PostgreSQL e dependências locais do frontend não estavam disponíveis no ambiente. Os testes de integração estão preparados para o computador da equipe; ainda não há confirmação ponta a ponta. A prova de integração verifica sessão, sorteio persistido, gabarito oculto, token de outro aluno, envio incompleto, reprovação, aprovação, repetição, XP, persistência, publicação e reenvio.
- As questões e gabaritos das migrações já estão no repositório público original. A API não os expõe antes da correção, mas não há sigilo absoluto enquanto os seeds permanecerem públicos. Não inserir novos gabaritos que precisem ser confidenciais em repositório público.
- O armazenamento de tentativas concluídas e progresso permanece no banco; respostas ainda não enviadas ficam no estado React e são descartadas se recarregar. Isso não troca o sorteio ativo.
