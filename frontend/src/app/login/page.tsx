"use client";

import { Suspense, useEffect, useState } from "react";
import { useRouter, useSearchParams } from "next/navigation";
import { getCurrentUser, getGoogleLoginUrl } from "@/lib/api";

const ERROR_MESSAGES: Record<string, string> = {
  access_denied: "Você cancelou o login com o Google.",
  invalid_state: "Falha de validação de segurança (CSRF). Tente novamente.",
  email_not_verified: "Seu e-mail do Google não está verificado.",
  oauth_not_configured: "OAuth do Google não configurado no servidor.",
  google_auth_failed: "Não foi possível autenticar com o Google. Tente novamente.",
};

function LoginContent() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const [checkingSession, setCheckingSession] = useState(true);
  const errorCode = searchParams.get("error");
  const errorMessage = errorCode ? ERROR_MESSAGES[errorCode] || "Erro ao autenticar." : null;

  useEffect(() => {
    let active = true;
    void getCurrentUser().then((user) => {
      if (!active) return;
      if (user) {
        router.replace("/dashboard");
      } else {
        setCheckingSession(false);
      }
    });
    return () => {
      active = false;
    };
  }, [router]);

  if (checkingSession) {
    return <div className="py-20 text-center text-sm text-slate-600 dark:text-slate-300" role="status">Verificando sua sessão…</div>;
  }

  return (
    <div className="mx-auto max-w-md px-4 py-20">
      <div className="rounded-2xl border border-slate-200 bg-white p-8 text-center shadow-sm dark:border-slate-800 dark:bg-navy-800">
        <h1 className="text-2xl font-bold">Entrar na Plataforma</h1>
        <p className="mt-2 text-sm text-slate-600 dark:text-slate-300">
          O acesso à plataforma é feito exclusivamente com sua conta Google.
        </p>

        {errorMessage && (
          <div className="mt-5 rounded-lg bg-red-50 p-3 text-sm text-red-700 dark:bg-red-900/30 dark:text-red-300">
            {errorMessage}
          </div>
        )}

        <a
          href={getGoogleLoginUrl()}
          className="mt-8 inline-flex w-full items-center justify-center gap-3 rounded-lg border border-slate-300 bg-white px-4 py-3 text-sm font-semibold text-slate-800 shadow-sm transition hover:bg-slate-50 dark:border-slate-700 dark:bg-navy-900 dark:text-white dark:hover:bg-navy-700"
        >
          <svg className="h-5 w-5" viewBox="0 0 24 24" aria-hidden="true">
            <path
              fill="#4285F4"
              d="M23.745 12.27c0-.7-.06-1.4-.19-2.07H12v4.51h6.6c-.29 1.52-1.14 2.82-2.4 3.68v3.05h3.88c2.27-2.09 3.665-5.17 3.665-9.17Z"
            />
            <path
              fill="#34A853"
              d="M12 24c3.24 0 5.95-1.08 7.93-2.91l-3.88-3.05c-1.08.72-2.45 1.16-4.05 1.16-3.12 0-5.77-2.11-6.72-4.96H1.29v3.14C3.26 21.3 7.31 24 12 24Z"
            />
            <path
              fill="#FBBC05"
              d="M5.28 14.24c-.24-.72-.38-1.49-.38-2.24s.14-1.52.38-2.24V6.62H1.29C.47 8.24 0 10.06 0 12s.47 3.76 1.29 5.38l3.99-3.14Z"
            />
            <path
              fill="#EA4335"
              d="M12 4.75c1.77 0 3.35.61 4.6 1.8l3.42-3.42C17.95 1.19 15.24 0 12 0 7.31 0 3.26 2.7 1.29 6.62l3.99 3.14c.95-2.85 3.6-4.96 6.72-4.96Z"
            />
          </svg>
          Continuar com Google
        </a>
      </div>
    </div>
  );
}

export default function LoginPage() {
  return (
    <Suspense fallback={<div className="py-20 text-center text-sm">Carregando...</div>}>
      <LoginContent />
    </Suspense>
  );
}
