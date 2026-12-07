import type { Metadata } from "next";
import { Inter } from "next/font/google";
import "./globals.css";
import { Navbar } from "@/components/Navbar";

const inter = Inter({ subsets: ["latin"] });

export const metadata: Metadata = {
  title: "Mineração de Texto e PLN | Unilins",
  description:
    "Plataforma educacional da Unilins para Mineração de Texto e Processamento de Linguagem Natural aplicada à COVID-19.",
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="pt-BR">
      <body className={`${inter.className} flex min-h-screen flex-col antialiased`}>
        <Navbar />
        <main className="flex-1">{children}</main>
        <footer className="border-t border-slate-200 bg-white py-7 text-sm text-slate-600 dark:border-slate-800 dark:bg-navy-900 dark:text-slate-300">
          <div className="mx-auto flex max-w-7xl flex-col items-center justify-between gap-4 px-4 sm:flex-row sm:px-6 lg:px-8">
            <p>Unilins · Mineração de Texto e Processamento de Linguagem Natural</p>
            <nav aria-label="Links institucionais" className="flex flex-wrap justify-center gap-x-5 gap-y-2">
              <a href="/sobre" className="transition hover:text-tech-600">Sobre o projeto</a>
              <a href="/equipe" className="transition hover:text-tech-600">Equipe</a>
              <a href="/desenvolvedores" className="transition hover:text-tech-600">Desenvolvedores</a>
              <a href="/privacidade" className="transition hover:text-tech-600">Privacidade</a>
            </nav>
          </div>
        </footer>
      </body>
    </html>
  );
}
