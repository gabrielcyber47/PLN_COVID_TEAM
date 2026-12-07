# Plataforma Educacional de Mineração de Texto e PLN — COVID-19

Plataforma web institucional desenvolvida para a disciplina de **Mineração de Texto e Linguagem Natural** (Engenharia de Software), utilizando textos, notícias, comunicados oficiais e publicações científicas relacionadas à pandemia de COVID-19 (2020–2023) como estudo de caso prático.

## Arquitetura

- **Frontend (`frontend/`)**: Next.js (App Router), React, TypeScript, Tailwind CSS, Recharts, React Hook Form + Zod.
- **Backend (`backend/`)**: Java 21, Spring Boot, Spring Security (JWT), Spring Data JPA, Flyway, OpenAPI/Swagger.
- **Serviço de PLN (`nlp-service/`)**: Python, FastAPI, spaCy, scikit-learn, pandas.
- **Banco de Dados**: PostgreSQL 16.

## Estrutura do Repositório

```text
PLN_COVID/
├── backend/                # API REST Spring Boot
├── frontend/               # Aplicação web Next.js
├── nlp-service/            # Microsserviço de PLN (FastAPI)
├── datasets/               # Corpus documentados e metadados
├── docs/                   # Documentação arquitetural e guias
├── infra/                  # Configurações auxiliares de infraestrutura
├── docker-compose.yml      # Orquestração dos serviços
├── .env.example            # Modelo de variáveis de ambiente
└── README.md
```

## Como executar localmente

1. Copie o arquivo de variáveis de ambiente:
   ```bash
   cp .env.example .env
   ```
2. Suba os serviços com Docker Compose:
   ```bash
   docker compose up --build
   ```
3. Acesse:
   - Frontend: `http://localhost:3000`
   - Backend API / Swagger: `http://localhost:8080/swagger-ui.html`
   - Serviço de PLN (Docs): `http://localhost:8000/docs`

## Licença e Créditos

Projeto acadêmico institucional. Consulte `docs/architecture.md` para detalhes técnicos.

## Deploy na Vercel

O frontend Next.js está em `frontend/` e pode ser publicado como um projeto Vercel definindo essa pasta como **Root Directory**. O backend Spring Boot, o serviço de PLN FastAPI e o PostgreSQL precisam de hospedagem externa. Consulte o guia completo em [`docs/deploy-vercel.md`](docs/deploy-vercel.md), incluindo variáveis de ambiente, CORS e autenticação Google.
