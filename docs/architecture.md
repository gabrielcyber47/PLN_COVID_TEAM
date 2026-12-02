# Arquitetura da Plataforma — PLN_COVID

## Visão Geral

A plataforma é composta por três serviços desacoplados:

1. **Frontend (`frontend/`)**: Interface web responsiva em Next.js (App Router) com suporte a tema claro/escuro e acessibilidade WCAG 2.2 AA.
2. **Backend (`backend/`)**: API REST em Spring Boot responsável por autenticação, controle de acesso (RBAC), persistência no PostgreSQL e orquestração das chamadas ao serviço de PLN.
3. **Serviço de PLN (`nlp-service/`)**: Microsserviço FastAPI em Python que executa algoritmos reais de processamento de linguagem natural (spaCy, scikit-learn, pandas).

## Fluxo de Dados

- **Autenticação e Conteúdo**: `Frontend -> Backend (Spring Security / JPA) -> PostgreSQL`
- **Laboratório de PLN**: `Frontend -> Backend (Validação + Rate Limit) -> Serviço de PLN (FastAPI)`

## Perfis de Acesso

- **Visitante**: Acesso à página inicial, informações institucionais, painel público da COVID-19 e demonstração simplificada.
- **Estudante**: Acesso aos 10 módulos, aulas, questionários, dashboard de progresso e Laboratório de Texto completo.
- **Professor / Administrador**: Gestão de módulos, aulas, questionários, corpus documentados e métricas da turma.
