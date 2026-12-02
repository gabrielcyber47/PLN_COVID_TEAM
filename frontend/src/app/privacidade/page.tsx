export default function PrivacidadePage() {
  return (
    <div className="mx-auto max-w-4xl px-4 py-12 sm:px-6 lg:px-8">
      <h1 className="text-2xl font-bold">Política de Privacidade (LGPD)</h1>
      <div className="mt-4 space-y-4 text-sm leading-relaxed text-slate-600 dark:text-slate-300">
        <p>
          Em conformidade com a Lei Geral de Proteção de Dados (LGPD — Lei nº 13.709/2018), esta
          plataforma adota práticas de minimização de dados pessoais.
        </p>
        <p>
          <strong>Dados de Conta:</strong> Coletamos apenas nome, e-mail e senha (armazenada com
          hashing seguro BCrypt) para autenticação e registro de progresso acadêmico.
        </p>
        <p>
          <strong>Laboratório de Texto:</strong> Os textos enviados para análise no Laboratório de
          PLN não são armazenados em banco de dados por padrão.
        </p>
        <p>
          <strong>Datasets de Demonstração:</strong> Nenhum dado pessoal sensível ou identificável
          de pacientes é utilizado nos exemplos históricos da COVID-19.
        </p>
      </div>
    </div>
  );
}
