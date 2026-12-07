# Roteiro de uso e publicação do PLN-COVID

Este guia cobre o uso da plataforma e a publicação temporária gratuita. O frontend Next.js fica na Vercel; a API Spring Boot, o serviço FastAPI de PLN e o PostgreSQL ficam na Render.

## 1. Como usar a plataforma

### Aluno

1. Abra o domínio público da aplicação na Vercel e escolha **Entrar com o Google**.
2. Depois do login, acesse o dashboard para visualizar perfil, XP, nível, progresso das aulas e ranking.
3. Abra **Módulos** e selecione uma aula. Estude o conteúdo e suas etapas, consulte o exemplo Python e faça as atividades propostas.
4. Responda todas as questões do quiz final e envie a avaliação. A tela mostra o resultado e o feedback.
5. A aula é concluída e o XP é concedido somente quando a nota mínima é alcançada. Cada aula concede XP uma única vez; se não passar, estude novamente e tente outra vez.
6. O progresso é salvo na conta e pode ser acompanhado no dashboard e na página de módulos.

O menu também dá acesso às páginas **Equipe**, **Demonstração**, **Painel COVID-19** e **Laboratório**.

### Administrador

1. Entre com uma conta que já tenha a função `ADMIN` no banco.
2. Abra `/admin` (ou o acesso administrativo exibido na aplicação para essa conta).
3. Selecione um módulo ou aula para editar. O editor permite criar, alterar, ordenar e excluir módulos, aulas, etapas e questões; configurar exemplos e atividades; e ajustar alternativas, resposta correta, feedback, nota mínima e XP.
4. Salve o currículo para persistir as alterações no PostgreSQL. Use as opções de publicação para controlar o que fica visível para os alunos.

Excluir módulo ou aula também pode apagar avaliações, tentativas e progresso associados. A interface solicita confirmação antes dessa exclusão.

## 2. Componentes publicados

| Serviço | Hospedagem | Diretório raiz |
| --- | --- | --- |
| Frontend Next.js | Vercel | `frontend` |
| Backend Spring Boot | Render Web Service (Docker) | `backend` |
| Serviço de PLN FastAPI | Render Web Service (Docker) | `nlp-service` |
| PostgreSQL | Render PostgreSQL Free | criado pelo painel |

Como o repositório é um monorepositório, cada serviço Render precisa usar o diretório raiz correspondente e seu `Dockerfile`. A Vercel também precisa usar `frontend` como Root Directory. Consulte a documentação de [monorepositórios da Vercel](https://vercel.com/docs/monorepos) e [monorepositórios da Render](https://render.com/docs/monorepo-support).

## 3. Publicar ou atualizar os serviços Render

Conecte o repositório GitHub à Render. Para cada serviço web, selecione **Docker** e o plano gratuito.

### Banco PostgreSQL

1. Crie um PostgreSQL Free e mantenha a mesma região do backend.
2. No menu **Connect**, use os dados da conexão interna para o backend hospedado na Render.
3. O Spring espera uma URL JDBC e credenciais separadas. Configure `SPRING_DATASOURCE_URL` como `jdbc:postgresql://HOST_INTERNO:PORTA/NOME_DO_BANCO` e preencha também usuário e senha.
4. Não use um IP no lugar do hostname. Se precisar usar a conexão externa, use o hostname externo completo e `?sslmode=require` na URL JDBC.

O Render PostgreSQL gratuito expira após 30 dias. Exporte os dados se precisar mantê-los depois desse período.

### Serviço de PLN

Crie um Web Service conectado ao repositório:

- **Root Directory:** `nlp-service`
- **Runtime:** Docker
- **Dockerfile:** `Dockerfile`
- **Health Check Path:** `/health`
- **Plan:** Free

Após o primeiro deploy, copie o domínio HTTPS atribuído ao serviço. Coloque esse domínio em `NLP_SERVICE_URL` no serviço backend. Neste plano, use o domínio público do serviço de PLN, pois os serviços web gratuitos não recebem tráfego pela rede privada da Render.

### Backend Spring Boot

Crie outro Web Service a partir do mesmo repositório:

- **Root Directory:** `backend`
- **Runtime:** Docker
- **Dockerfile:** `Dockerfile`
- **Plan:** Free

Configure estas variáveis **no serviço backend**:

```env
SPRING_DATASOURCE_URL=jdbc:postgresql://HOST_INTERNO:PORTA/NOME_DO_BANCO
SPRING_DATASOURCE_USERNAME=USUARIO_DO_BANCO
SPRING_DATASOURCE_PASSWORD=SENHA_DO_BANCO
JWT_SECRET=CHAVE_ALEATORIA_COM_PELO_MENOS_32_CARACTERES
SESSION_COOKIE_SECURE=true
SESSION_COOKIE_MAX_AGE_SECONDS=2592000
NLP_SERVICE_URL=https://DOMINIO_DO_SERVICO_PLN.onrender.com
JAVA_TOOL_OPTIONS=-XX:MaxRAMPercentage=65
CORS_ALLOWED_ORIGINS=https://DOMINIO-DO-PROJETO.vercel.app
FRONTEND_URL=https://DOMINIO-DO-PROJETO.vercel.app
GOOGLE_CLIENT_ID=CLIENT_ID_DO_GOOGLE
GOOGLE_CLIENT_SECRET=SEGREDO_DO_GOOGLE
GOOGLE_REDIRECT_URI=https://DOMINIO-DO-PROJETO.vercel.app/api/auth/google/callback
```

Substitua os exemplos pelos valores reais dos painéis. Não coloque senhas, `JWT_SECRET` ou `GOOGLE_CLIENT_SECRET` no GitHub, na Vercel ou neste documento. O Spring Boot e o FastAPI já respeitam a variável `PORT` da Render. Ao iniciar, o backend aplica as migrações Flyway existentes.

## 4. Publicar ou atualizar o frontend na Vercel

1. Importe o mesmo repositório GitHub na Vercel.
2. Em **Settings > Build and Deployment > Root Directory**, selecione `frontend`.
3. Mantenha o framework Next.js e os comandos de instalação e build detectados automaticamente.
4. Em **Settings > Environment Variables**, crie estas variáveis para **Production**:

```env
NEXT_PUBLIC_API_URL=/api
BACKEND_URL=https://DOMINIO_DO_BACKEND.onrender.com
```

Defina ambas como **Config**. `/api` é um caminho público, não um segredo. `BACKEND_URL` é somente a origem do backend, sem `/api` no final. A regra de rewrite do Next.js acrescenta `/api` e encaminha as solicitações; assim, o login mantém o cookie no domínio da Vercel.

Depois de salvar ou alterar variáveis na Vercel, faça novo deploy para que o build as aplique. Em alterações de código, um push à branch de produção inicia o deploy se a integração Git estiver habilitada.

## 5. Configurar o login Google

Depois que a Vercel gerar o domínio estável de produção:

1. Atualize `FRONTEND_URL`, `CORS_ALLOWED_ORIGINS` e `GOOGLE_REDIRECT_URI` no backend da Render com esse domínio.
2. No Google Cloud Console, cadastre como URI autorizada exatamente:

   ```text
   https://DOMINIO-DO-PROJETO.vercel.app/api/auth/google/callback
   ```

3. Confirme que `GOOGLE_CLIENT_ID` e `GOOGLE_CLIENT_SECRET` pertencem ao cliente OAuth Web correto e estão preenchidos no backend da Render.
4. Salve e redeploye o backend. O endereço de callback no Google e a variável `GOOGLE_REDIRECT_URI` precisam coincidir exatamente, inclusive protocolo, domínio e caminho.

## 6. Atualizações após a publicação

- **Frontend:** altere os arquivos em `frontend/`, faça commit e push. A Vercel publica a nova versão.
- **Backend:** altere `backend/`, faça commit e push. A Render publica o serviço se o auto-deploy estiver ativo. Uma nova migração Flyway é aplicada pelo backend ao iniciar.
- **PLN:** altere `nlp-service/`, faça commit e push. A Render publica o serviço se o auto-deploy estiver ativo.
- **Variáveis:** salve as alterações no painel correspondente e gere um novo deploy/redeploy; os deploys antigos não recebem os novos valores.
- **PostgreSQL:** não exclua nem recrie o banco para atualizar o código. Exporte dados antes do vencimento do plano gratuito.

## 7. Verificação rápida depois de cada deploy

1. Acesse o domínio da Vercel e faça login com Google.
2. Abra o dashboard e confira se o usuário, XP e progresso carregam.
3. Abra uma aula, responda ao quiz e confira feedback, aprovação e XP.
4. Entre com uma conta administradora e confira se o currículo pode ser carregado e salvo.
5. Acesse a ferramenta de PLN para confirmar que o serviço FastAPI responde. A primeira solicitação pode demorar se o serviço gratuito estava suspenso.

## Antes de expor o site publicamente

O log de build enviado durante esta implantação mostrou Next.js `15.1.3`, uma versão com vulnerabilidade de segurança conhecida. Atualize o Next.js no repositório que está conectado à Vercel antes de manter o site público. Na linha Next 15, a versão corrigida indicada no aviso oficial consultado é `15.5.29`:

```bash
cd frontend
npm install next@15.5.29
```

Envie as alterações de `frontend/package.json` e `frontend/package-lock.json` para o GitHub e aguarde um novo deploy. Consulte o [aviso oficial de segurança do Next.js](https://github.com/vercel/next.js/security/advisories).

## Limitações do plano gratuito

Os serviços web gratuitos da Render entram em suspensão após 15 minutos sem tráfego e podem levar aproximadamente um minuto para voltar. Cada um dispõe de 512 MB de memória; o backend Java ou o serviço spaCy pode exceder esse limite. O PostgreSQL gratuito tem limite de 1 GB, não inclui backups e expira após 30 dias. Esse arranjo serve para demonstração temporária, não para disponibilidade contínua.

