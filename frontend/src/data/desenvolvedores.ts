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
 * - `fotoAjuste` (opcional): enquadramento da foto no círculo, sem editar o arquivo original.
 *   `posicao` é o ponto do rosto na foto ("x% y%", a partir do canto superior esquerdo) e
 *   `zoom` amplia a imagem em torno desse ponto (ex.: 2 = duas vezes). Sem o campo, a foto
 *   é centralizada na horizontal e priorizando a parte superior.
 *
 * Não cadastre e-mails, telefones, matrículas ou outros dados pessoais.
 */
export type Desenvolvedor = {
  nome: string;
  responsabilidade: string;
  fotoUrl?: string;
  fotoAjuste?: {
    posicao: string;
    zoom?: number;
  };
};

export const desenvolvedores: Desenvolvedor[] = [
  {
    nome: "Gabriel Rocha Martins",
    responsabilidade: "Desenvolvimento da plataforma e do MVP",
    fotoUrl: "/desenvolvedores/gabriel.jpeg",
  },
  { nome: "Beatriz Helena", responsabilidade: "Módulos 1 e 2", fotoUrl: "/desenvolvedores/beatriz-helena.png" },
  {
    nome: "Matheus",
    responsabilidade: "Módulos 3 e 4",
    fotoUrl: "/desenvolvedores/Matheus.jpeg",
    fotoAjuste: { posicao: "30% 50%", zoom: 1.4 },
  },
  { nome: "Patricia", responsabilidade: "Módulos 5 e 6", fotoUrl: "/desenvolvedores/patricia.jpg" },
  { nome: "Ryan Ramos", responsabilidade: "Módulos 7 e 8", fotoUrl: "/desenvolvedores/Ryan.jpeg" },
  { nome: "Marcelo", responsabilidade: "Página inicial", fotoUrl: "/desenvolvedores/Marcelo.jpeg" },
  { nome: "Valter", responsabilidade: "Página dos desenvolvedores", fotoUrl: "/desenvolvedores/Valter.jpeg" },
  {
    nome: "Vinícius Esteves",
    responsabilidade: "Dados demográficos",
    fotoUrl: "/desenvolvedores/Vinicius.jpeg",
    fotoAjuste: { posicao: "45% 21%", zoom: 3 },
  },
  { nome: "Vitor Fongaro", responsabilidade: "Integração e revisão final", fotoUrl: "/desenvolvedores/Vitor.jpeg" },
  { nome: "Lucas Heitor", responsabilidade: "Quiz Kahoot", fotoUrl: "/desenvolvedores/Lucas.png" },
];
