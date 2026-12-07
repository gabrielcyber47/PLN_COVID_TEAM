"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { Menu, Moon, Sun, X } from "lucide-react";
import { getCurrentUser, UserProfile } from "@/lib/api";
import { GoogleIcon } from "@/components/GoogleIcon";

const LOGO_COLOR = "https://unilins.edu.br/wp-content/uploads/2026/07/Logo-unilins-cor-scaled-1.png";
const LOGO_DARK = "https://unilins.edu.br/wp-content/uploads/2026/07/Logo-unilins-Laranja-branco-scaled-1.png";

export function Navbar() {
  const [dark, setDark] = useState(false);
  const [menuOpen, setMenuOpen] = useState(false);
  const [user, setUser] = useState<UserProfile | null>(null);
  const [sessionChecked, setSessionChecked] = useState(false);

  useEffect(() => {
    document.documentElement.classList.toggle("dark", dark);
  }, [dark]);

  useEffect(() => {
    let active = true;
    const handleLogout = () => setUser(null);

    void getCurrentUser().then((currentUser) => {
      if (!active) return;
      setUser(currentUser);
      setSessionChecked(true);
    });

    window.addEventListener("pln:logout", handleLogout);
    return () => {
      active = false;
      window.removeEventListener("pln:logout", handleLogout);
    };
  }, []);

  const links = [
    { href: "/desenvolvedores", label: "Desenvolvedores" },
    { href: user ? "/modulos" : "/#modulos", label: "Módulos" },
    { href: "/#demo", label: "Demonstração" },
    { href: "/covid-19", label: "Painel COVID-19" },
    { href: "/dados-demograficos", label: "Dados demográficos" },
    { href: "/laboratorio", label: "Laboratório" },
  ];

  function StudentDashboardLink({ mobile = false }: { mobile?: boolean }) {
    if (!sessionChecked) {
      return <span className={mobile ? "mt-2 h-10 animate-pulse rounded-lg bg-slate-100 dark:bg-navy-800" : "h-9 w-32 animate-pulse rounded-lg bg-slate-100 dark:bg-navy-800"} aria-label="Verificando sessão" />;
    }

    if (!user) {
      return (
        <Link
          href="/login"
          onClick={mobile ? () => setMenuOpen(false) : undefined}
          className={mobile
            ? "mt-2 inline-flex items-center justify-center gap-2 whitespace-nowrap rounded-lg bg-navy-900 px-3 py-2.5 text-center font-semibold text-white dark:bg-tech-600"
            : "inline-flex items-center justify-center gap-2 whitespace-nowrap rounded-lg bg-navy-900 px-3 py-2 text-sm font-semibold text-white transition hover:bg-navy-700 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-tech-600 dark:bg-tech-600 dark:hover:bg-tech-500"}
        >
          <GoogleIcon className="h-4 w-4 shrink-0" />
          <span>Entrar com o Google</span>
        </Link>
      );
    }

    return (
      <Link
        href="/dashboard"
        onClick={mobile ? () => setMenuOpen(false) : undefined}
        aria-label={`Abrir dashboard do aluno, ${user.name}`}
        className={mobile
          ? "mt-2 flex items-center justify-center gap-2 rounded-lg bg-navy-900 px-3 py-2.5 font-semibold text-white dark:bg-tech-600"
          : "inline-flex items-center gap-2 rounded-lg border border-slate-200 px-3 py-1.5 text-sm font-semibold text-navy-900 transition hover:border-tech-600 hover:bg-orange-50 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-tech-600 dark:border-slate-700 dark:text-white dark:hover:bg-navy-800"}
      >
        {user.pictureUrl ? (
          <img src={user.pictureUrl} alt="" className="h-7 w-7 rounded-full object-cover" />
        ) : (
          <span aria-hidden="true" className="flex h-7 w-7 items-center justify-center rounded-full bg-orange-100 text-xs font-bold text-navy-900 dark:bg-white/15 dark:text-white">
            {user.name.slice(0, 1).toUpperCase()}
          </span>
        )}
        <span>{mobile ? "Acessar dashboard do aluno" : "Meu perfil · Dashboard"}</span>
      </Link>
    );
  }

  return (
    <header className="sticky top-0 z-40 border-b border-slate-200 bg-white/95 backdrop-blur dark:border-slate-800 dark:bg-navy-900/95">
      <div className="mx-auto flex max-w-7xl items-center justify-between gap-4 px-4 py-3 sm:px-6 lg:px-8">
        <Link href="/" aria-label="Página inicial da plataforma Unilins" className="flex min-w-0 items-center gap-3">
          <span className="flex h-10 w-28 shrink-0 items-center sm:w-32">
            <img src={LOGO_COLOR} alt="Unilins" className="h-9 w-full object-contain object-left dark:hidden" />
            <img src={LOGO_DARK} alt="Unilins" className="hidden h-9 w-full object-contain object-left dark:block" />
          </span>
          <span className="hidden min-w-0 leading-tight sm:block">
            <span className="block truncate text-sm font-bold tracking-tight text-navy-900 dark:text-white">
              PLN &amp; Mineração de Texto
            </span>
            <span className="block text-xs text-slate-500 dark:text-slate-400">Engenharia de Software</span>
          </span>
        </Link>

        <nav aria-label="Navegação principal" className="hidden items-center gap-3 text-sm font-medium text-slate-700 dark:text-slate-200 xl:flex">
          {links.map((link) => (
            <Link key={link.href} href={link.href} className="whitespace-nowrap transition hover:text-tech-600 dark:hover:text-tech-400">
              {link.label}
            </Link>
          ))}
        </nav>

        <div className="hidden items-center gap-3 xl:flex">
          <button
            type="button"
            aria-label="Alternar tema claro ou escuro"
            onClick={() => setDark((value) => !value)}
            className="rounded-lg border border-slate-200 p-2 text-slate-600 hover:bg-slate-100 focus-visible:outline focus-visible:outline-2 focus-visible:outline-tech-600 dark:border-slate-700 dark:text-slate-300 dark:hover:bg-navy-800"
          >
            {dark ? <Sun className="h-4 w-4" /> : <Moon className="h-4 w-4" />}
          </button>
          <StudentDashboardLink />
        </div>

        <button
          type="button"
          aria-label={menuOpen ? "Fechar menu" : "Abrir menu"}
          aria-expanded={menuOpen}
          onClick={() => setMenuOpen((open) => !open)}
          className="rounded-lg p-2 text-slate-700 focus-visible:outline focus-visible:outline-2 focus-visible:outline-tech-600 dark:text-slate-200 xl:hidden"
        >
          {menuOpen ? <X className="h-5 w-5" /> : <Menu className="h-5 w-5" />}
        </button>
      </div>

      {menuOpen && (
        <div className="border-t border-slate-200 bg-white px-4 py-4 dark:border-slate-800 dark:bg-navy-900 xl:hidden">
          <nav aria-label="Navegação móvel" className="mx-auto flex max-w-7xl flex-col gap-1 text-sm">
            {links.map((link) => (
              <Link key={link.href} href={link.href} onClick={() => setMenuOpen(false)} className="rounded-lg px-3 py-2 hover:bg-slate-100 dark:hover:bg-navy-800">
                {link.label}
              </Link>
            ))}
            <StudentDashboardLink mobile />
          </nav>
        </div>
      )}
    </header>
  );
}
