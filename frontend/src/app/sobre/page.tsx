export default function SobrePage() {
  return (
    <div className="mx-auto max-w-4xl px-4 py-12 sm:px-6 lg:px-8">
      <h1 className="text-2xl font-bold">Sobre o Projeto Acadêmico</h1>
      <p className="mt-4 text-sm leading-relaxed text-slate-600 dark:text-slate-300">
        Esta plataforma foi desenvolvida como ferramenta complementar de aprendizagem para a
        disciplina de <strong>Mineração de Texto e Linguagem Natural</strong>, do curso de
        Engenharia de Software.
      </p>
      <div className="mt-8 rounded-xl border border-slate-200 bg-white p-6 dark:border-slate-800 dark:bg-navy-800">
        <h2 className="font-semibold">Estrutura Institucional</h2>
        <p className="mt-2 text-sm text-slate-600 dark:text-slate-300">
          Espaço reservado para inclusão posterior do nome da universidade, logotipo oficial,
          docentes responsáveis e integrantes do projeto.
        </p>
      </div>
    </div>
  );
}
