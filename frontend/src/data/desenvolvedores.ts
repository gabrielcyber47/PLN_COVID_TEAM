/**
 * Desenvolvedores da plataforma PLN-COVID e suas responsabilidades nesta entrega.
 *
 * Como atualizar:
 * - `nome`: use somente o nome confirmado pela própria pessoa (não acrescente sobrenomes sem confirmação).
 * - `responsabilidade`: parte do projeto sob responsabilidade da pessoa nesta entrega (não é cargo profissional).
 * - `fotoUrl` (opcional): caminho da foto a partir da pasta `frontend/public`.
 *   Ex.: salve o arquivo em `frontend/public/desenvolvedores/valter.jpg` e informe
 *   `fotoUrl: "/desenvolvedores/valter.jpg"`. Enquanto o campo estiver ausente,
 *   a página exibe um avatar neutro.
 *   Atenção: o caminho diferencia maiúsculas de minúsculas no servidor (Linux/Docker).
 *
 * Não cadastre e-mails, telefones, matrículas ou outros dados pessoais.
 */
export type Desenvolvedor = {
  nome: string;
  responsabilidade: string;
  fotoUrl?: string;
};

export const desenvolvedores: Desenvolvedor[] = [
  {
    nome: "Gabriel Rocha Martins",
    responsabilidade: "Desenvolvimento da plataforma e liderança da equipe",
    fotoUrl: "/desenvolvedores/gabriel.jpeg",
  },
  { nome: "Beatriz Helena", responsabilidade: "Módulos 1 e 2", fotoUrl: "/desenvolvedores/beatriz-helena.png" },
  { nome: "Matheus", responsabilidade: "Módulos 3 e 4" },
  { nome: "Patricia", responsabilidade: "Módulos 5 e 6" },
  { nome: "Ryan Ramos", responsabilidade: "Módulos 7 e 8", fotoUrl: "/desenvolvedores/Ryan.jpeg" },
  { nome: "Marcelo", responsabilidade: "Página inicial" },
  { nome: "Valter", responsabilidade: "Página dos desenvolvedores", fotoUrl: "/desenvolvedores/Valter.jpeg" },
  { nome: "Vinícius Esteves", responsabilidade: "Dados demográficos" },
  { nome: "Vitor Fongaro", responsabilidade: "Integração e revisão final", fotoUrl: "/desenvolvedores/vitor.png" },
  { nome: "Lucas Heitor", responsabilidade: "Quiz Kahoot", fotoUrl: "/desenvolvedores/Lucas.png" },
];
