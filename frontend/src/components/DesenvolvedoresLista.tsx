"use client";

import { useEffect, useRef, useState } from "react";
import { Github, Info, Linkedin, UserRound, X } from "lucide-react";
import type { Desenvolvedor } from "@/data/desenvolvedores";

function Avatar({ dev, tamanho }: { dev: Desenvolvedor; tamanho: "sm" | "lg" }) {
  const medidas = tamanho === "lg" ? "h-24 w-24" : "h-16 w-16";

  if (!dev.fotoUrl) {
    return (
      <span
        role="img"
        aria-label={`Foto de ${dev.nome} não disponível`}
        title="Foto ainda não informada"
        className={`flex ${medidas} shrink-0 items-center justify-center rounded-full bg-slate-100 text-slate-400 dark:bg-white/10 dark:text-slate-400`}
      >
        <UserRound className={tamanho === "lg" ? "h-12 w-12" : "h-8 w-8"} aria-hidden="true" />
      </span>
    );
  }

  return (
    <span className={`${medidas} shrink-0 overflow-hidden rounded-full bg-slate-100 dark:bg-white/10`}>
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
  );
}

const iconeLink =
  "inline-flex h-9 w-9 items-center justify-center rounded-lg border border-slate-200 text-slate-600 transition hover:border-tech-600 hover:text-tech-600 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-tech-600 dark:border-slate-700 dark:text-slate-300 dark:hover:border-tech-500 dark:hover:text-tech-400";

function LinksPerfil({ dev, comTexto = false }: { dev: Desenvolvedor; comTexto?: boolean }) {
  const links = [
    dev.linkedinUrl && { href: dev.linkedinUrl, rotulo: "LinkedIn", Icone: Linkedin },
    dev.githubUrl && { href: dev.githubUrl, rotulo: "GitHub", Icone: Github },
  ].filter(Boolean) as { href: string; rotulo: string; Icone: typeof Linkedin }[];

  return links.map(({ href, rotulo, Icone }) => (
    <a
      key={rotulo}
      href={href}
      target="_blank"
      rel="noopener noreferrer"
      aria-label={`${rotulo} de ${dev.nome} (abre em nova aba)`}
      title={`${rotulo} de ${dev.nome}`}
      className={comTexto ? `${iconeLink} w-auto gap-2 px-3 text-sm font-medium` : iconeLink}
    >
      <Icone className="h-4 w-4" aria-hidden="true" />
      {comTexto && <span>{rotulo}</span>}
    </a>
  ));
}

export function DesenvolvedoresLista({ desenvolvedores }: { desenvolvedores: Desenvolvedor[] }) {
  const [selecionado, setSelecionado] = useState<Desenvolvedor | null>(null);
  const dialogRef = useRef<HTMLDialogElement>(null);

  useEffect(() => {
    const dialog = dialogRef.current;
    if (!dialog) return;
    if (selecionado && !dialog.open) dialog.showModal();
    if (!selecionado && dialog.open) dialog.close();
  }, [selecionado]);

  return (
    <>
      <ul aria-label="Lista de desenvolvedores" className="mt-10 grid gap-5 sm:grid-cols-2 lg:grid-cols-3">
        {desenvolvedores.map((dev) => (
          <li
            key={dev.nome}
            className="flex flex-col gap-4 rounded-2xl border border-slate-200 bg-white p-5 shadow-sm transition hover:border-tech-600 dark:border-slate-800 dark:bg-navy-800 dark:hover:border-tech-500"
          >
            <div className="flex items-center gap-4">
              <Avatar dev={dev} tamanho="sm" />
              <span className="min-w-0">
                <span className="block break-words font-semibold text-navy-900 dark:text-white">{dev.nome}</span>
                <span className="mt-1 block text-xs font-medium uppercase tracking-wide text-slate-500 dark:text-slate-400">
                  Responsabilidade
                </span>
                <span className="block text-sm text-slate-700 dark:text-slate-300">{dev.responsabilidade}</span>
              </span>
            </div>
            {(dev.sobre || dev.linkedinUrl || dev.githubUrl) && (
              <div className="mt-auto flex items-center gap-2 border-t border-slate-100 pt-4 dark:border-slate-700/60">
                {dev.sobre && (
                  <button
                    type="button"
                    onClick={() => setSelecionado(dev)}
                    aria-haspopup="dialog"
                    aria-label={`Sobre ${dev.nome}`}
                    className="inline-flex h-9 items-center gap-1.5 rounded-lg bg-orange-50 px-3 text-sm font-semibold text-navy-900 transition hover:bg-orange-100 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-tech-600 dark:bg-tech-500/10 dark:text-tech-400 dark:hover:bg-tech-500/20"
                  >
                    <Info className="h-4 w-4" aria-hidden="true" />
                    Sobre
                  </button>
                )}
                <span className="ml-auto flex items-center gap-2">
                  <LinksPerfil dev={dev} />
                </span>
              </div>
            )}
          </li>
        ))}
      </ul>

      <dialog
        ref={dialogRef}
        aria-labelledby="dev-dialog-titulo"
        onClose={() => setSelecionado(null)}
        onClick={(evento) => {
          if (evento.target === evento.currentTarget) setSelecionado(null);
        }}
        className="max-h-[85vh] w-[calc(100%-2rem)] max-w-lg overflow-y-auto overscroll-contain rounded-2xl border border-slate-200 bg-white p-0 text-left shadow-xl backdrop:bg-navy-900/60 backdrop:backdrop-blur-sm dark:border-slate-700 dark:bg-navy-800"
      >
        {selecionado && (
          <div className="relative px-6 pb-6">
            {/* Fica fixo no topo enquanto o texto rola, para o "Fechar" estar sempre visível */}
            <div className="sticky top-0 -mx-6 mb-2 flex justify-end bg-white/90 px-4 pb-1 pt-4 backdrop-blur dark:bg-navy-800/90">
              <button
                type="button"
                onClick={() => setSelecionado(null)}
                aria-label="Fechar"
                className="rounded-lg p-1.5 text-slate-500 transition hover:bg-slate-100 focus-visible:outline focus-visible:outline-2 focus-visible:outline-tech-600 dark:text-slate-300 dark:hover:bg-navy-700"
              >
                <X className="h-5 w-5" aria-hidden="true" />
              </button>
            </div>

            <div className="flex flex-col items-center text-center">
              <Avatar dev={selecionado} tamanho="lg" />
              <h2 id="dev-dialog-titulo" className="mt-4 text-xl font-bold text-navy-900 dark:text-white">
                {selecionado.nome}
              </h2>
              <p className="mt-1 text-sm text-slate-600 dark:text-slate-300">
                <span className="font-medium text-slate-500 dark:text-slate-400">Responsabilidade: </span>
                {selecionado.responsabilidade}
              </p>
            </div>

            {selecionado.sobre && (
              <div className="mt-5">
                <h3 className="text-xs font-semibold uppercase tracking-wide text-slate-500 dark:text-slate-400">Sobre</h3>
                <p className="mt-2 whitespace-pre-line text-sm leading-relaxed text-slate-700 dark:text-slate-300">
                  {selecionado.sobre}
                </p>
              </div>
            )}

            {(selecionado.linkedinUrl || selecionado.githubUrl) && (
              <div className="mt-6 flex flex-wrap justify-center gap-2">
                <LinksPerfil dev={selecionado} comTexto />
              </div>
            )}
          </div>
        )}
      </dialog>
    </>
  );
}
