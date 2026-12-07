import type { Metadata } from "next";
import Link from "next/link";
import { Code2, UserRound } from "lucide-react";
import { desenvolvedores } from "@/data/desenvolvedores";

export const metadata: Metadata = {
  title: "Desenvolvedores | Mineração de Texto e PLN | Unilins",
  description: "Pessoas que desenvolveram a plataforma PLN-COVID e suas responsabilidades no projeto.",
};

export default function DesenvolvedoresPage() {
  return (
    <div className="mx-auto max-w-6xl px-4 py-12 sm:px-6 sm:py-16 lg:px-8">
      <header className="max-w-3xl">
        <span className="inline-flex items-center gap-2 rounded-full bg-orange-50 px-3 py-1 text-xs font-semibold text-navy-900 dark:bg-tech-500/10 dark:text-tech-400">
          <Code2 className="h-4 w-4" aria-hidden="true" />
          Projeto acadêmico
        </span>
        <h1 className="mt-4 text-3xl font-bold tracking-tight text-navy-900 dark:text-white">
          Desenvolvedores
        </h1>
        <p className="mt-3 text-base leading-relaxed text-slate-600 dark:text-slate-300">
          Conheça quem desenvolveu a plataforma de Mineração de Texto e Processamento de Linguagem
          Natural aplicada à COVID-19 e a responsabilidade de cada pessoa nesta entrega.
        </p>
      </header>

      <ul aria-label="Lista de desenvolvedores" className="mt-10 grid gap-5 sm:grid-cols-2 lg:grid-cols-3">
        {desenvolvedores.map((dev) => (
          <li
            key={dev.nome}
            className="flex items-center gap-4 rounded-2xl border border-slate-200 bg-white p-5 shadow-sm transition hover:border-tech-600 dark:border-slate-800 dark:bg-navy-800 dark:hover:border-tech-500"
          >
            {dev.fotoUrl ? (
              <span className="h-16 w-16 shrink-0 overflow-hidden rounded-full bg-slate-100 dark:bg-white/10">
                <img
                  src={dev.fotoUrl}
                  alt={`Foto de ${dev.nome}`}
                  className="h-full w-full object-cover"
                  style={{
                    objectPosition: dev.fotoAjuste?.posicao ?? "50% 25%",
                    transform: dev.fotoAjuste?.zoom ? `scale(${dev.fotoAjuste.zoom})` : undefined,
                    transformOrigin: dev.fotoAjuste?.posicao,
                  }}
                />
              </span>
            ) : (
              <span
                role="img"
                aria-label={`Foto de ${dev.nome} não disponível`}
                title="Foto ainda não informada"
                className="flex h-16 w-16 shrink-0 items-center justify-center rounded-full bg-slate-100 text-slate-400 dark:bg-white/10 dark:text-slate-400"
              >
                <UserRound className="h-8 w-8" aria-hidden="true" />
              </span>
            )}
            <span className="min-w-0">
              <span className="block break-words font-semibold text-navy-900 dark:text-white">{dev.nome}</span>
              <span className="mt-1 block text-xs font-medium uppercase tracking-wide text-slate-500 dark:text-slate-400">
                Responsabilidade
              </span>
              <span className="block text-sm text-slate-700 dark:text-slate-300">{dev.responsabilidade}</span>
            </span>
          </li>
        ))}
      </ul>

      <p className="mt-8 text-sm text-slate-600 dark:text-slate-300">
        Saiba mais sobre a proposta na página{" "}
        <Link href="/sobre" className="font-semibold text-tech-600 underline-offset-4 hover:underline dark:text-tech-400">
          Sobre o projeto
        </Link>
        .
      </p>
    </div>
  );
}
