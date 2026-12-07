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
 * - `linkedinUrl` / `githubUrl` (opcionais): links públicos de perfil, com `https://`.
 *   Ícones e links só aparecem quando o campo está preenchido.
 * - `sobre` (opcional): texto de apresentação exibido no pop-up "Sobre". Use somente o texto
 *   que a própria pessoa publicou (ex.: seção "Sobre" do LinkedIn) ou enviou. Sem o campo,
 *   o botão "Sobre" não aparece no card.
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
  linkedinUrl?: string;
  githubUrl?: string;
  sobre?: string;
};

export const desenvolvedores: Desenvolvedor[] = [
  {
    nome: "Gabriel Rocha Martins",
    responsabilidade: "Desenvolvimento da plataforma e do MVP",
    fotoUrl: "/desenvolvedores/gabriel.jpeg",
    linkedinUrl: "https://www.linkedin.com/in/gabrielrochacyber/",
    githubUrl: "https://github.com/Coyoss",
    sobre: "Sou estudante de Engenharia de Software, apaixonado por tecnologia e especialmente interessado em Cibersegurança, Segurança da Informação e desenvolvimento de soluções seguras.\n\nTenho interesse tanto em Segurança Ofensiva (Red Team), com foco em Pentest e identificação de vulnerabilidades, quanto em Segurança Defensiva (Blue Team), envolvendo monitoramento, análise de ameaças e resposta a incidentes.\n\nMinha trajetória é pautada pelo aprendizado contínuo e pela aplicação prática dos conhecimentos. Desenvolvo projetos em Python, exploro APIs e ferramentas de segurança e busco aprimorar minhas habilidades por meio de laboratórios práticos e desafios CTF em plataformas como TryHackMe. Também tenho interesse em aprofundar meus conhecimentos em redes, análise de vulnerabilidades e desenvolvimento seguro.\n\nMeu objetivo é conquistar uma oportunidade profissional em Cibersegurança, na qual eu possa aplicar meus conhecimentos, aprender com profissionais experientes e contribuir para a identificação de riscos, a prevenção de ameaças e a proteção de sistemas e dados.\n\nÁreas de interesse profissional:\n- Cibersegurança e Segurança da Informação;\n- SOC (Security Operations Center) e operações de segurança;\n- Pentest, Ethical Hacking e análise de vulnerabilidades;\n- Segurança Defensiva (Blue Team) e resposta a incidentes;\n- Análise de riscos e desenvolvimento seguro.\n\nEstou em constante evolução, buscando novos desafios, aprimoramento técnico e oportunidades para transformar conhecimento em soluções práticas de segurança.",
  },
  {
    nome: "Beatriz Helena",
    responsabilidade: "Módulos 1 e 2",
    fotoUrl: "/desenvolvedores/beatriz-helena.png",
    linkedinUrl: "https://www.linkedin.com/in/beatriz-cabral-b1666a29a",
  },
  {
    nome: "Matheus",
    responsabilidade: "Módulos 3 e 4",
    fotoUrl: "/desenvolvedores/Matheus.jpeg",
    fotoAjuste: { posicao: "30% 50%", zoom: 1.4 },
    linkedinUrl: "https://www.linkedin.com/in/matheussilvabueno/",
    sobre: "Estudante de Engenharia de Software na UNILINS, com foco em desenvolvimento web Full Stack e experiência prática com React, Node.js, Express e PostgreSQL.\n\nAtualmente desenvolvo meu TCC, uma aplicação web que conecta dados do Strava a um LLM para gerar recomendações personalizadas de treino. Também desenvolvo uma pesquisa de iniciação científica sobre sistemas de recomendação de filmes e séries, utilizando Python e técnicas de aprendizado de máquina.\n\nBusco aplicar meus conhecimentos em desenvolvimento Full Stack na criação de aplicações web, unindo minha formação em Engenharia de Software à experiência prática adquirida em projetos acadêmicos e pessoais.",
  },
  {
    nome: "Patricia",
    responsabilidade: "Módulos 5 e 6",
    fotoUrl: "/desenvolvedores/Patricia.jpeg",
    fotoAjuste: { posicao: "50% 40%", zoom: 1.3 },
    linkedinUrl: "https://www.linkedin.com/in/patricia-campeiro",
    sobre: "Graduanda em Engenharia de Software no Centro Universitário de Lins (UNILINS).\n\nAtuo profissionalmente com o ERP SAP, na área de Gestão de Acessos, trabalhando com gerenciamento de perfis e permissões de usuários.\n\nTenho interesse em desenvolver minha carreira na área de Dados, com foco em análise de dados e Ciência de Dados. Busco aprimorar continuamente meus conhecimentos em tecnologias e ferramentas voltadas à análise, manipulação e interpretação de dados.\n\nPossuo conhecimentos em Python, SQL, Pandas e NumPy, além de interesse em análise estatística, visualização de dados e desenvolvimento de soluções orientadas por dados.\n\nMeu objetivo é unir minha experiência profissional em sistemas ERP à minha formação em Engenharia de Software e aos meus conhecimentos em dados, contribuindo para a construção de soluções eficientes e para a geração de insights que apoiem a tomada de decisões.",
  },
  {
    nome: "Ryan Ramos",
    responsabilidade: "Módulos 7 e 8",
    fotoUrl: "/desenvolvedores/Ryan.jpeg",
    linkedinUrl: "https://www.linkedin.com/in/ryan-ramos-da-silva-627b49298/",
    sobre: "Profissional em constante evolução, unindo adaptabilidade, autoconfiança e disciplina para entregar resultados consistentes.\n\nAo longo da minha trajetória, desenvolvi a capacidade de me adaptar rapidamente a diferentes contextos, equipes e desafios — encarando mudanças não como obstáculos, mas como oportunidades de crescimento. Essa flexibilidade, aliada à disciplina na organização das minhas atividades, me permite manter a qualidade e a produtividade mesmo em cenários de alta demanda.\n\nDurante meu estágio na Prefeitura de Uru, tive a oportunidade de atuar tanto na parte técnica quanto na gestão de documentos, o que ampliou minha visão sobre como processos bem estruturados sustentam a operação de uma equipe. Na área técnica, contribuí com suporte a sistemas, análise de dados, desenvolvendo raciocínio analítico e atenção aos detalhes. Já na gestão documental, fui responsável por organizar, revisar e manter o controle de notas fiscais e ofícios, garantindo rastreabilidade, conformidade e agilidade nos processos internos.\n\nEssa experiência reforçou minha autoconfiança para propor soluções, comunicar ideias com clareza e assumir responsabilidades sempre com a disciplina necessária para cumprir prazos e manter a excelência no que entrego.\n\nEstou em busca de novos desafios onde eu possa aplicar essa combinação de versatilidade técnica, organização e comprometimento para gerar valor real às equipes e projetos.",
  },
  {
    nome: "Marcelo",
    responsabilidade: "Página inicial",
    fotoUrl: "/desenvolvedores/Marcelo.jpeg",
    linkedinUrl: "https://www.linkedin.com/in/marcelo-caceraghi-99920252/",
  },
  {
    nome: "Valter",
    responsabilidade: "Página dos desenvolvedores",
    fotoUrl: "/desenvolvedores/Valter.jpeg",
    linkedinUrl: "https://www.linkedin.com/in/valter-silva-eng/",
    githubUrl: "https://github.com/ValterVS",
    sobre: "Sou bacharelando em Engenharia de Software pela Unilins com previsão de conclusão em 2026. Na minha experiência mais recente, atuei como Customer Support Analyst II na Solutis Tecnologias, oferecendo suporte especializado (L2) para diagnóstico e resolução de problemas técnicos complexos, com foco em manutenção de infraestrutura, gestão de SLAs e comunicação técnica humanizada.\n\nParalelamente, atuei como desenvolvedor freelancer, criando sistemas de gerenciamento e soluções ERP utilizando tecnologias como ReactJS e NodeJS, além de desenvolver e manter sites em WordPress com foco em UX/UI. Minhas principais competências incluem Java, gestão de ANS e expertise na plataforma ServiceNow. Estou motivado a contribuir para projetos que promovam inovação e excelência em tecnologia.",
  },
  {
    nome: "Vinícius Esteves",
    responsabilidade: "Dados demográficos",
    fotoUrl: "/desenvolvedores/Vinicius.jpeg",
    fotoAjuste: { posicao: "45% 21%", zoom: 3 },
    linkedinUrl: "https://www.linkedin.com/in/viniciusestevess",
    githubUrl: "https://github.com/ViniciusEstev3s",
  },
  {
    nome: "Vitor Fongaro",
    responsabilidade: "Integração e revisão final",
    fotoUrl: "/desenvolvedores/Vitor.jpeg",
    linkedinUrl: "https://www.linkedin.com/in/vitor-fongaro/",
    githubUrl: "https://github.com/VitorFongaro",
    sobre: "Estudante de Engenharia de Software com experiência prática no desenvolvimento de sistemas e suporte técnico em TI. Atualmente desenvolvo um Sistema de Georreferenciamento (SIG) utilizando Delphi e SQL Server, e tenho vivência em ambientes Windows e Linux.\n\nApaixonado por tecnologia e em constante aprendizado, busco crescer na área de desenvolvimento de software e contribuir com soluções que gerem impacto real.\n\n🛠️ Python | Delphi | SQL | HTML | CSS | Git",
  },
  { nome: "Lucas Heitor", responsabilidade: "Quiz Kahoot", fotoUrl: "/desenvolvedores/Lucas.png" },
];
