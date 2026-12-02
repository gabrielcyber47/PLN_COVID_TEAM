"use client";

import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { ShieldAlert, Users, BookOpen, Database } from "lucide-react";
import { getCurrentUser } from "@/lib/api";

export default function AdminPage() {
  const router = useRouter();
  const [authorized, setAuthorized] = useState(false);

  useEffect(() => {
    getCurrentUser().then((user) => {
      if (!user) {
        router.push("/login");
        return;
      }
      setAuthorized(user.role === "PROFESSOR" || user.role === "ADMIN");
    });
  }, [router]);

  if (!authorized) {
    return (
      <div className="mx-auto max-w-2xl px-4 py-16 text-center">
        <ShieldAlert className="mx-auto h-10 w-10 text-amber-500" />
        <h1 className="mt-4 text-xl font-bold">Acesso Restrito</h1>
        <p className="mt-2 text-sm text-slate-600 dark:text-slate-300">
          Esta área é exclusiva para professores e administradores da disciplina.
        </p>
      </div>
    );
  }

  return (
    <div className="mx-auto max-w-7xl px-4 py-10 sm:px-6 lg:px-8">
      <h1 className="text-2xl font-bold">Painel Administrativo (Docente)</h1>
      <p className="mt-1 text-sm text-slate-600 dark:text-slate-300">
        Gerencie módulos, questionários, corpus documentados e acompanhe o desempenho da turma.
      </p>

      <div className="mt-8 grid gap-6 md:grid-cols-3">
        <div className="rounded-xl border border-slate-200 bg-white p-6 dark:border-slate-800 dark:bg-navy-800">
          <BookOpen className="h-6 w-6 text-tech-600" />
          <h2 className="mt-3 font-semibold">Módulos e Aulas</h2>
          <p className="mt-1 text-sm text-slate-600 dark:text-slate-300">
            10 módulos cadastrados na estrutura curricular.
          </p>
        </div>
        <div className="rounded-xl border border-slate-200 bg-white p-6 dark:border-slate-800 dark:bg-navy-800">
          <Users className="h-6 w-6 text-tech-600" />
          <h2 className="mt-3 font-semibold">Estudantes</h2>
          <p className="mt-1 text-sm text-slate-600 dark:text-slate-300">
            Acompanhamento de progresso e tentativas de questionários.
          </p>
        </div>
        <div className="rounded-xl border border-slate-200 bg-white p-6 dark:border-slate-800 dark:bg-navy-800">
          <Database className="h-6 w-6 text-tech-600" />
          <h2 className="mt-3 font-semibold">Corpus COVID-19</h2>
          <p className="mt-1 text-sm text-slate-600 dark:text-slate-300">
            Fontes documentadas da OMS, Ministério da Saúde e Fiocruz.
          </p>
        </div>
      </div>
    </div>
  );
}
