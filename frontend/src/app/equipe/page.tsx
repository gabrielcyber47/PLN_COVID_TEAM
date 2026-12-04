import Link from "next/link";
import { UsersRound } from "lucide-react";

type Integrante = {
  nome: string;
  funcao: string;
  fotoUrl?: string;
};

// Cadastre aqui somente integrantes e informações confirmados pela equipe.
const integrantes: Integrante[] = [
  {
    nome: "Gabriel Rocha Martins",
    funcao: "Desenvolvedor da plataforma e líder da equipe",
    fotoUrl: "/equipe/gabriel.jpg",
  },
];

export default function EquipePage() {
  return (
    <div className="mx-auto max-w-6xl px-4 py-12 sm:px-6 sm:py-16 lg:px-8">
      <header className="max-w-3xl">
        <span className="inline-flex items-center gap-2 rounded-full bg-orange-50 px-3 py-1 text-xs font-semibold text-tech-700 dark:bg-tech-500/10 dark:text-tech-300">
          <UsersRound className="h-4 w-4" aria-hidden="true" />
          Projeto acadêmico
        </span>
        <h1 className="mt-4 text-3xl font-bold tracking-tight text-navy-900 dark:text-white">
          Integrantes da equipe
        </h1>
        <p className="mt-3 text-base leading-relaxed text-slate-600 dark:text-slate-300">
          Conheça as pessoas que participaram do desenvolvimento da plataforma de Mineração de
          Texto e Processamento de Linguagem Natural.
        </p>
      </header>

      {integrantes.length > 0 ? (
        <ul className="mt-10 grid gap-5 sm:grid-cols-2 lg:grid-cols-3">
          {integrantes.map((integrante) => (
            <li
              key={integrante.nome}
              className="flex items-center gap-4 rounded-2xl border border-slate-200 bg-white p-5 shadow-sm dark:border-slate-800 dark:bg-navy-800"
            >
              {integrante.fotoUrl ? (
                <img
                  src={integrante.fotoUrl}
                  alt={`Foto de ${integrante.nome}`}
                  className="h-16 w-16 shrink-0 rounded-full object-cover"
                />
              ) : (
                <span className="flex h-16 w-16 shrink-0 items-center justify-center rounded-full bg-orange-50 text-tech-700 dark:bg-tech-500/10 dark:text-tech-300">
                  <UsersRound className="h-7 w-7" aria-hidden="true" />
                </span>
              )}
              <span className="min-w-0">
                <span className="block font-semibold text-navy-900 dark:text-white">{integrante.nome}</span>
                <span className="mt-1 block text-sm text-slate-600 dark:text-slate-300">{integrante.funcao}</span>
              </span>
            </li>
          ))}
        </ul>
      ) : (
        <section
          aria-label="Informações dos integrantes"
          className="mt-10 rounded-2xl border border-dashed border-slate-300 bg-white/70 px-6 py-12 text-center dark:border-slate-700 dark:bg-navy-800/60"
        >
          <span className="mx-auto flex h-14 w-14 items-center justify-center rounded-full bg-orange-50 text-tech-700 dark:bg-tech-500/10 dark:text-tech-300">
            <UsersRound className="h-7 w-7" aria-hidden="true" />
          </span>
          <h2 className="mt-4 text-lg font-semibold text-navy-900 dark:text-white">
            Informações da equipe em atualização
          </h2>
          <p className="mx-auto mt-2 max-w-xl text-sm leading-relaxed text-slate-600 dark:text-slate-300">
            Os nomes, funções e fotos dos integrantes ainda não estão cadastrados no projeto. Esta
            página será preenchida quando essas informações estiverem disponíveis.
          </p>
        </section>
      )}

      <p className="mt-8 text-sm text-slate-600 dark:text-slate-300">
        Saiba mais sobre a proposta na página{" "}
        <Link href="/sobre" className="font-semibold text-tech-700 underline-offset-4 hover:underline dark:text-tech-300">
          Sobre o projeto
        </Link>
        .
      </p>
    </div>
  );
}
