import type { Metadata } from "next";
import Link from "next/link";
import { Code2 } from "lucide-react";
import { DesenvolvedoresLista } from "@/components/DesenvolvedoresLista";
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

      <DesenvolvedoresLista desenvolvedores={desenvolvedores} />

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
