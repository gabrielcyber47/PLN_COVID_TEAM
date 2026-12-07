-- Módulo 5: Análise de Sentimentos
-- Migração aditiva: cria a aula, as etapas, a avaliação final (sorteio de 20 questões por tentativa)
-- e o banco de 40 questões randômicas do módulo.
-- Usa ON CONFLICT para poder ser reaplicada sem duplicar registros.

INSERT INTO lessons (module_id, order_index, slug, title, objectives, concept_md, algorithm_md, covid_example_md, interpretation_md, references_md, published)
SELECT m.id, 1, $t$analise-sentimentos-covid$t$, $t$Análise de sentimentos em textos sobre COVID-19$t$,
       $t$Diferenciar abordagens baseadas em léxicos e modelos supervisionados na análise de sentimentos; identificar polaridade com base em evidências textuais explícitas; analisar os efeitos de contexto, negação, ironia e especificidade de domínio em textos sobre COVID-19; treinar e avaliar um classificador supervisionado com separação correta entre treino e teste usando matriz de confusão, precisão, recall e F1; e reconhecer limites de inferência, ambiguidade e responsabilidade no relato dos resultados.$t$,
       $t$A análise de sentimentos (ou mineração de opinião) busca identificar a orientação avaliativa expressa em um texto — como polaridade positiva, negativa ou neutra — em relação a um assunto, serviço ou medida. Diferentemente de extrair um fato objetivo, inferir sentimento exige evidência linguística explícita de avaliação ou postura no próprio texto. Em textos sobre COVID-19, termos clínicos como “teste positivo” ou “alta de casos” descrevem fatos epidemiológicos ou diagnósticos, e não emoções positivas; atribuir polaridade sem ler o contexto produz classificações distorcidas.$t$,
       $t$Duas abordagens principais são usadas em PLN. (1) Abordagem por léxicos: consulta dicionários de palavras associadas a polaridades ou pesos (como +1 e -1) e calcula uma pontuação agregada, podendo incluir regras explícitas para negação e intensificadores. É transparente e não exige treino, mas sofre com cobertura limitada, domínio específico e ironia. (2) Abordagem supervisionada: aprende padrões a partir de textos previamente rotulados por pessoas, convertendo o texto em vetores (como TF-IDF com unigramas e bigramas, preservando negações) e ajustando um classificador (como Regressão Logística) exclusivamente no conjunto de treino, com avaliação no conjunto de teste por matriz de confusão, precisão, recall e F1 por classe. Fluxo recomendado: definir o alvo e o guia de anotação -> inspecionar textos reais -> testar baseline léxico -> rotular amostra com evidência -> separar treino e teste sem vazamento -> avaliar por classe -> auditar erros em negação, ironia e domínio.$t$,
       $t$Considere três enunciados sobre a pandemia: (a) “O atendimento no posto de vacinação foi rápido e acolhedor”; (b) “O resultado do exame de COVID-19 deu positivo ontem”; (c) “Que maravilha esperar quatro horas na fila sem previsão de dose”. Em (a), há evidência textual clara de avaliação positiva sobre o atendimento. Em (b), “positivo” é um termo clínico de diagnóstico, sem expressão de opinião ou sentimento — rotulá-lo como positivo seria erro de domínio. Em (c), “maravilha” tem carga léxica positiva isoladamente, mas o contraste com quatro horas de espera sem dose revela ironia de polaridade negativa.$t$,
       $t$A saída de um léxico ou classificador é uma estimativa condicionada ao vocabulário, ao guia de anotação e ao corpus analisado, nunca leitura direta da mente do autor. Não afirme que um texto expressa sentimento sem evidência explícita no enunciado, nem extrapole a proporção de polaridades de uma rede social ou de um conjunto de comentários para toda a população. Sempre relate o guia de rotulagem, a concordância entre anotadores quando houver, as métricas por classe (precisão, recall e F1, não apenas acurácia) e os exemplos onde negação, ironia ou jargão clínico causaram erro.$t$,
       $t$Liu, B. (2012). Sentiment Analysis and Opinion Mining. Morgan & Claypool.
Pang, B.; Lee, L. (2008). Opinion Mining and Sentiment Analysis. Foundations and Trends in Information Retrieval, 2(1–2), 1–135.
Jurafsky, D.; Martin, J. H. Speech and Language Processing, 3ª ed. (rascunho), capítulos sobre classificação de texto e léxicos afetivos.
Silva, M. J.; Carvalho, P.; Sarmento, L. (2012). Building a Sentiment Lexicon for Social Judgement Mining (SentiLex-PT).
Documentação do scikit-learn: TfidfVectorizer, LogisticRegression, Pipeline e métricas de classificação.$t$, TRUE
FROM modules m WHERE m.slug = $t$analise-sentimentos$t$
ON CONFLICT (module_id, slug) DO UPDATE SET
    title = EXCLUDED.title,
    objectives = EXCLUDED.objectives,
    concept_md = EXCLUDED.concept_md,
    algorithm_md = EXCLUDED.algorithm_md,
    covid_example_md = EXCLUDED.covid_example_md,
    interpretation_md = EXCLUDED.interpretation_md,
    references_md = EXCLUDED.references_md,
    published = EXCLUDED.published;

WITH section_seed(order_index, title, content_md, python_code, exercise_md) AS (
    VALUES
    (1, $t$Etapa 1 — Polaridade, alvo e evidência textual$t$,
     $t$Antes de executar qualquer código, é preciso definir o que conta como sentimento no seu estudo. A polaridade costuma ser organizada em três categorias básicas: positiva (avaliação favorável), negativa (avaliação desfavorável) e neutra (enunciado informativo ou sem avaliação explícita). Em textos reais, também ocorre polaridade mista, quando o autor elogia um aspecto e critica outro na mesma frase.

Três regras evitam interpretações sem fundamento:
1. Identifique o alvo (aspecto): uma frase pode criticar a fila do posto e elogiar a equipe de enfermagem.
2. Exija evidência textual: um comunicado como “Boletim confirma 40 novos casos hoje” relata um dado epidemiológico, não um sentimento do redator; na ausência de marca avaliativa explícita, trate como neutro ou informativo.
3. Separe gravidade do evento e sentimento expresso: um tema preocupante em tom estritamente jornalístico não deve receber rótulo negativo apenas porque o assunto é a pandemia.$t$,
     $py$$py$,
     $t$Atividade 1 (anotação com evidência). Leia os cinco textos: (1) “Equipe do posto aplicou a vacina com muita atenção e respeito.”; (2) “O boletim municipal registrou 18 casos confirmados nesta segunda-feira.”; (3) “Faltaram doses no posto central e ninguém deu informação clara.”; (4) “A organização da fila foi ótima, mas o estacionamento estava lotado.”; (5) “Meu exame RT-PCR deu positivo hoje cedo.”. Atribua a cada texto um rótulo (positivo, negativo, neutro ou misto) e sublinhe a expressão exata que serve de evidência. Resultado esperado: (1) positivo; (2) neutro/informativo; (3) negativo; (4) misto (dois alvos distintos); (5) neutro/clínico (sem evidência de opinião, apesar da palavra “positivo”).$t$),
    (2, $t$Etapa 2 — Abordagem baseada em léxicos$t$,
     $t$Na abordagem por léxicos, cada palavra presente em um dicionário de sentimentos recebe um peso (por exemplo, +1 para termos favoráveis e -1 para termos desfavoráveis). A pontuação do documento é a soma dos pesos encontrados nos tokens.

Pontos fortes:
• Transparência: é fácil auditar exatamente quais palavras geraram a pontuação.
• Dispensa base rotulada de treino para um primeiro protótipo.

Limitações imediatas:
• Cobertura: palavras fora do dicionário (gírias, flexões verbais, erros de digitação) contribuem com zero.
• Ausência de contexto: somar palavras isoladas ignora a relação entre termos, tratando “positivo” em exame clínico da mesma forma que “positivo” em uma avaliação de atendimento.
• Polaridade neutra vs desconhecimento: saldo 0 pode significar tanto um texto verdadeiramente neutro quanto um texto cujas palavras avaliativas não estavam no léxico.$t$,
     $py$import re

lexico = {
    "ótimo": 1, "ótima": 1, "rápido": 1, "acolhedor": 1, "eficaz": 1,
    "seguro": 1, "segura": 1, "melhora": 1, "positivo": 1, "maravilha": 1,
    "péssimo": -1, "demorado": -1, "lotado": -1, "falta": -1, "atraso": -1,
    "medo": -1, "ruim": -1, "confuso": -1, "caos": -1, "piora": -1,
}

textos = [
    "O atendimento no posto foi rápido e acolhedor.",
    "Houve atraso, posto lotado e atendimento confuso.",
    "O boletim informa o horário da campanha de vacinação.",
    "O exame de COVID-19 deu positivo ontem.",
    "O atendimento não foi rápido nem seguro.",
]

def pontuar_lexico(texto):
    tokens = re.findall(r"[^\W\d_]+", texto.lower())
    evidencias = [(t, lexico[t]) for t in tokens if t in lexico]
    saldo = sum(peso for _, peso in evidencias)
    if saldo > 0:
        rotulo = "positivo"
    elif saldo < 0:
        rotulo = "negativo"
    else:
        rotulo = "neutro/sem evidência"
    return rotulo, saldo, evidencias

for texto in textos:
    rotulo, saldo, evidencias = pontuar_lexico(texto)
    print(f"[{rotulo:20} | saldo={saldo:+d}] {texto}")
    print(f"   evidências léxicas: {evidencias}")$py$,
     $t$Atividade 2 (auditoria de léxico). Execute o código e inspecione a saída das 5 frases. Em seguida: (1) identifique quais frases foram classificadas incorretamente pelo léxico simples e explique a causa de cada erro; (2) adicione duas frases novas sobre vacinação com palavras fora do dicionário (por exemplo, “excelente” e “decepcionante”) e observe o saldo retornado. Resultado esperado: as frases 4 e 5 falham por domínio clínico (“positivo”) e negação (“não foi rápido”), e as frases com palavras fora do léxico recebem saldo 0, mostrando a diferença entre neutralidade real e falta de cobertura.$t$),
    (3, $t$Etapa 3 — Negação, intensificadores e escopo no contexto$t$,
     $t$Uma das falhas mais comuns em pipelines de texto é remover palavras de negação (“não”, “nem”, “nunca”, “jamais”, “sem”) como se fossem stopwords irrelevantes. Em análise de sentimentos, a negação altera ou inverte a polaridade do trecho seguinte.

Uma melhoria baseada em regras consiste em abrir uma janela de escopo após um marcador de negação (por exemplo, invertendo o sinal das palavras avaliativas até encontrar pontuação ou conjunção adversativa como “mas” ou “porém”). Também é possível aplicar multiplicadores para intensificadores (“muito”, “extremamente”) e atenuadores (“pouco”).

Atenção aos limites: regras de escopo simples ainda erram em negações longas, duplas negações ou construções como “não só foi rápido, mas também acolhedor”, onde “não” não nega o elogio.$t$,
     $py$import re

lexico = {
    "rápido": 1.0, "seguro": 1.0, "acolhedor": 1.0, "acolhedora": 1.0,
    "organizado": 1.0, "organizada": 1.0, "eficaz": 1.0,
    "demorado": -1.0, "confuso": -1.0, "atraso": -1.0, "ruim": -1.0, "falta": -1.0,
}
negacoes = {"não", "nao", "nem", "nunca", "jamais", "sem"}
intensificadores = {"muito": 1.5, "extremamente": 1.8, "pouco": 0.5}
quebras_escopo = {",", ".", ";", "!", "?", "mas", "porém", "contudo"}

def analisar_com_negacao(texto, janela=3):
    tokens = re.findall(r"[^\W\d_]+|[.,;!?]", texto.lower())
    saldo = 0.0
    escopo_restante = 0
    fator = 1.0
    detalhes = []

    for tok in tokens:
        if tok in quebras_escopo:
            escopo_restante = 0
            fator = 1.0
            continue
        if tok in negacoes:
            escopo_restante = janela
            continue
        if tok in intensificadores:
            fator = intensificadores[tok]
            continue
        if tok in lexico:
            peso = lexico[tok] * fator
            if escopo_restante > 0:
                peso = -peso
            saldo += peso
            detalhes.append((tok, round(peso, 2)))
            fator = 1.0
        if escopo_restante > 0:
            escopo_restante -= 1

    rotulo = "positivo" if saldo > 0 else ("negativo" if saldo < 0 else "neutro/sem evidência")
    return rotulo, round(saldo, 2), detalhes

frases = [
    "O atendimento não foi rápido nem seguro.",
    "O posto não estava demorado, mas o cadastro foi confuso.",
    "A equipe foi muito acolhedora e organizada.",
    "O atendimento não só foi rápido, mas também acolhedor.",
]

for f in frases:
    rotulo, saldo, detalhes = analisar_com_negacao(f)
    print(f"[{rotulo:20} | saldo={saldo:+.2f}] {f}")
    print(f"   detalhes: {detalhes}")$py$,
     $t$Atividade 3 (escopo de negação). Execute o código e compare a classificação das 4 frases. Depois: (1) altere janela=1 e janela=5 e observe o efeito na primeira e na segunda frase; (2) explique por que a quarta frase (“não só foi rápido, mas também acolhedor”) confunde uma regra simples de negação. Resultado esperado: com janela=3, a primeira frase vira negativa (-2.0), a segunda separa as duas cláusulas (demorado invertido para +1 e confuso mantido em -1), a terceira reforça “acolhedora” com o intensificador (+2.5) e a quarta mostra o erro da regra simples ao inverter “rápido” em “não só”.$t$),
    (4, $t$Etapa 4 — Ironia, sarcasmo e especificidade de domínio$t$,
     $t$Dois fenômenos derrubam rapidamente abordagens ingênuas em textos sobre COVID-19:

1. Especificidade de domínio: palavras com polaridade forte no uso cotidiano mudam de função em textos de saúde. “Teste positivo” indica detecção viral, não elogio; “alta hospitalar” é um desfecho clínico favorável, enquanto “alta nas internações” descreve agravamento epidemiológico; “redução de óbitos” combina uma palavra associada à queda com um termo grave para expressar melhora sanitária.
2. Ironia e sarcasmo: o autor usa palavras literalmente elogiosas para expressar crítica, apoiando-se em contraste factual ou conhecimento de mundo (por exemplo, “Que maravilha esperar cinco horas sob chuva para ouvir que acabou a dose”). Sem reconhecer o contraste situacional, um léxico soma “maravilha” (+1) e erra a polaridade.

Por isso, regras de domínio ajudam a neutralizar expressões clínicas fixas (como “teste positivo”), mas detectar ironia continua sendo um limite real tanto para léxicos quanto para modelos estatísticos simples.$t$,
     $py$import re

lexico_geral = {
    "positivo": 1, "alta": 1, "maravilha": 1, "parabéns": 1, "excelente": 1,
    "redução": -1, "queda": -1, "fila": -1,
}

expressoes_dominio = {
    "teste positivo": 0,
    "exame positivo": 0,
    "alta hospitalar": 1,
    "alta nas internações": -1,
    "redução de casos": 1,
    "redução de óbitos": 1,
}

casos = [
    ("neutro", "O paciente recebeu resultado de teste positivo para COVID-19."),
    ("positivo", "Boletim registra redução de óbitos e alta hospitalar na rede."),
    ("negativo", "Boletim alerta para alta nas internações na última semana."),
    ("negativo", "Que maravilha esperar cinco horas sob chuva para ouvir que acabou a dose."),
]

def avaliar_com_dominio(texto):
    t = texto.lower()
    saldo = 0
    evidencias = []
    for expr, peso in expressoes_dominio.items():
        if expr in t:
            saldo += peso
            evidencias.append((expr, peso))
            t = t.replace(expr, " ")
    for tok in re.findall(r"[^\W\d_]+", t):
        if tok in lexico_geral:
            saldo += lexico_geral[tok]
            evidencias.append((tok, lexico_geral[tok]))
    prev = "positivo" if saldo > 0 else ("negativo" if saldo < 0 else "neutro")
    return prev, saldo, evidencias

for esperado, frase in casos:
    prev, saldo, ev = avaliar_com_dominio(frase)
    status = "OK" if prev == esperado else "ERRO"
    print(f"[{status:4}] esperado={esperado:8} | previsto={prev:8} (saldo={saldo:+d}) | {frase}")
    print(f"       evidências: {ev}")$py$,
     $t$Atividade 4 (domínio e ironia). Execute o código e observe em quais casos o ajuste de expressões do domínio resolve o erro e em qual caso o sistema falha. Em seguida, crie duas frases irônicas novas sobre atendimento ou comunicação na pandemia usando palavras literalmente positivas (como “parabéns” ou “excelente”) e teste no script. Resultado esperado: o ajuste de domínio corrige “teste positivo”, “alta hospitalar”, “alta nas internações” e “redução de óbitos”, mas a frase irônica com “maravilha” (e as novas frases irônicas) continua classificada como positiva, evidenciando o limite da abordagem léxica.$t$),
    (5, $t$Etapa 5 — Abordagem supervisionada com scikit-learn$t$,
     $t$Na abordagem supervisionada, o modelo aprende pesos diretamente de um conjunto rotulado do próprio domínio. Usando TfidfVectorizer com ngram_range=(1, 2) e mantendo a palavra “não”, bigramas como “não gostei” ou “teste positivo” passam a ser representados como atributos próprios, reduzindo parte das limitações de palavras isoladas.

Boas práticas obrigatórias:
• Separar treino e teste antes de ajustar o vetorizador (use Pipeline para evitar vazamento de dados).
• Usar divisão estratificada (stratify=rotulos) para manter a proporção das classes em treino e teste.
• Nunca apresentar acurácia como única métrica: avalie matriz de confusão, precisão, recall e F1 por classe.
• Reconhecer o tamanho do corpus: o conjunto abaixo (30 frases) é didático para execução rápida e inspeção manual; em aplicação real, são necessárias centenas ou milhares de instâncias anotadas com validação cruzada.$t$,
     $py$from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import classification_report, confusion_matrix
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline

dados = [
    # positivos (avaliação favorável explícita)
    ("Atendimento rápido e equipe muito acolhedora no posto de vacinação.", "positivo"),
    ("A campanha de vacinação foi bem organizada e eficiente no bairro.", "positivo"),
    ("Fiquei aliviado com o cuidado e a clareza dos enfermeiros hoje.", "positivo"),
    ("Ótima iniciativa ampliar o horário de vacinação para trabalhadores.", "positivo"),
    ("O agendamento online funcionou perfeitamente e evitou filas longas.", "positivo"),
    ("Excelente trabalho da equipe de saúde na orientação sobre reforço.", "positivo"),
    ("Posto limpo, atendimento ágil e profissionais muito atenciosos.", "positivo"),
    ("Gostei muito da transparência do boletim com explicações claras.", "positivo"),
    ("A vacinação em domicílio para idosos foi um grande acerto.", "positivo"),
    ("Serviço de triagem muito organizado, atendimento tranquilo e seguro.", "positivo"),
    # negativos (avaliação desfavorável explícita)
    ("Fila enorme, atendimento muito lento e falta de informação no posto.", "negativo"),
    ("O atendimento não foi rápido e a desorganização gerou tumulto.", "negativo"),
    ("Sistema de agendamento caiu várias vezes, experiência frustrante.", "negativo"),
    ("Péssima comunicação sobre a falta de doses na unidade básica.", "negativo"),
    ("Esperei três horas sem explicação e o posto fechou antes do horário.", "negativo"),
    ("Falta de organização preocupante e nenhuma orientação para idosos.", "negativo"),
    ("O aplicativo não funcionou bem e dificultou a consulta do comprovante.", "negativo"),
    ("Atendimento confuso, demorado e muito desconfortável sob o sol.", "negativo"),
    ("Não gostei da mudança de local sem aviso prévio à população.", "negativo"),
    ("Atraso constante na entrega das doses deixou todos indignados.", "negativo"),
    # neutros (enunciados informativos / clínicos sem opinião explícita)
    ("O boletim estadual registrou 420 casos confirmados nas últimas 24 horas.", "neutro"),
    ("O exame RT-PCR realizado ontem apresentou resultado positivo para COVID-19.", "neutro"),
    ("A Secretaria de Saúde divulgou o calendário de doses para esta semana.", "neutro"),
    ("Postos municipais funcionam das 8h às 17h para aplicação da vacina.", "neutro"),
    ("A nota técnica atualizou o intervalo recomendado entre as doses.", "neutro"),
    ("Hospital municipal informou a taxa atual de ocupação de leitos de UTI.", "neutro"),
    ("O paciente realizou teste rápido na unidade de pronto atendimento.", "neutro"),
    ("O Ministério da Saúde publicou o relatório semanal de vigilância.", "neutro"),
    ("Foram distribuídas 12 mil doses para os municípios da região.", "neutro"),
    ("A resolução estabelece os documentos necessários para o cadastro.", "neutro"),
]

textos = [t for t, _ in dados]
rotulos = [r for _, r in dados]
classes = ["negativo", "neutro", "positivo"]

X_treino, X_teste, y_treino, y_teste = train_test_split(
    textos, rotulos, test_size=0.30, stratify=rotulos, random_state=42
)

modelo = Pipeline([
    ("tfidf", TfidfVectorizer(ngram_range=(1, 2), lowercase=True)),
    ("clf", LogisticRegression(max_iter=1000, random_state=42)),
])
modelo.fit(X_treino, y_treino)
y_pred = modelo.predict(X_teste)

print("Matriz de confusão (linhas=real, colunas=previsto):", classes)
print(confusion_matrix(y_teste, y_pred, labels=classes))
print()
print(classification_report(y_teste, y_pred, labels=classes, zero_division=0))

novos = [
    "O exame deu positivo hoje no laboratório.",
    "O atendimento não foi organizado e gerou fila longa.",
    "Que maravilha esperar quatro horas e voltar sem vacina.",
]
for frase, pred in zip(novos, modelo.predict(novos)):
    print(f"Novo texto -> {pred:8} | {frase}")$py$,
     $t$Atividade 5 (supervisionado vs léxico). Execute o código e anote precisão, recall e F1 de cada classe, além da predição nas três frases novas. Em seguida: (1) troque ngram_range=(1, 2) para ngram_range=(1, 1) e compare as métricas e o comportamento na frase com negação; (2) inspecione como o modelo classifica a frase irônica (“Que maravilha...”). Resultado esperado: o pipeline supervisionado aprende a tratar “exame ... positivo” como neutro a partir do domínio, mas em um conjunto pequeno ainda erra ironia ou combinações raras, mostrando por que métricas por classe e análise de erros são indispensáveis.$t$),
    (6, $t$Etapa 6 — Limites de inferência e relato responsável$t$,
     $t$Mesmo quando um modelo atinge F1 elevado em um conjunto de teste, existem limites metodológicos e éticos que não podem ser ignorados ao relatar análises de sentimentos sobre saúde pública:

• Evidência textual, não diagnóstico emocional: um classificador estima a polaridade de um enunciado segundo critérios de anotação; ele não mede ansiedade, medo real ou intenção de vacinar-se.
• Viés de seleção e representatividade: comentários em redes sociais refletem apenas usuários ativos naquela plataforma e naquele período, não a opinião da população brasileira ou de um município.
• Subjetividade na rotulagem: duas pessoas podem discordar se uma frase é neutra ou negativa. Em projetos reais, documente o guia de anotação e meça a concordância entre anotadores (como o índice Kappa de Cohen).
• Mudança temporal (concept drift): o vocabulário da pandemia mudou entre 2020 (isolamento, falta de insumos) e 2021–2023 (vacinas, reforço, variantes); um modelo treinado em um período pode perder desempenho em outro.
• Privacidade: ao coletar relatos públicos de saúde, remova identificadores pessoais e apresente apenas estatísticas agregadas ou trechos anonimizados.$t$,
     $py$$py$,
     $t$Atividade 6 (protocolo crítico). Imagine que um grupo coletou 500 comentários públicos sobre a campanha de vacinação em uma rede social e obteve 62% de textos classificados como “negativos” por um léxico genérico. Escreva um parecer crítico (8 a 12 linhas) explicando: (1) três motivos pelos quais não se pode concluir que “62% da população rejeita a vacina”; (2) quais verificações manuais e métricas (além da acurácia) seriam necessárias antes de divulgar o resultado; e (3) um cuidado de privacidade ao publicar exemplos. Resultado esperado: parecer fundamentado que diferencie evidência no corpus de opinião populacional, cite erro de domínio/negação/ironia, exija avaliação por classe (precisão, recall e F1 em amostra rotulada) e proteja dados pessoais.$t$)
)
INSERT INTO lesson_sections (lesson_id, order_index, title, content_md, python_code, exercise_md)
SELECT l.id, s.order_index, s.title, s.content_md, s.python_code, s.exercise_md
FROM section_seed s
JOIN lessons l ON l.slug = $t$analise-sentimentos-covid$t$
JOIN modules m ON m.id = l.module_id AND m.slug = $t$analise-sentimentos$t$
ON CONFLICT (lesson_id, order_index) DO UPDATE SET
    title = EXCLUDED.title,
    content_md = EXCLUDED.content_md,
    python_code = EXCLUDED.python_code,
    exercise_md = EXCLUDED.exercise_md;

INSERT INTO quizzes (module_id, lesson_id, slug, title, min_score, xp_reward, questions_per_attempt)
SELECT l.module_id, l.id, $t$analise-sentimentos-final$t$, $t$Quiz final: análise de sentimentos$t$, 70, 50, 20
FROM lessons l JOIN modules m ON m.id = l.module_id
WHERE l.slug = $t$analise-sentimentos-covid$t$ AND m.slug = $t$analise-sentimentos$t$
ON CONFLICT (slug) DO UPDATE SET lesson_id = EXCLUDED.lesson_id, title = EXCLUDED.title,
    min_score = EXCLUDED.min_score, xp_reward = EXCLUDED.xp_reward,
    questions_per_attempt = EXCLUDED.questions_per_attempt;

WITH question_seed(order_index, question_slug, statement, options_json, correct_option, explanation, feedback_correct, feedback_incorrect) AS (
    VALUES
    (1, $t$sentimento-definicao$t$, $t$Qual é o objetivo central da análise de sentimentos em textos sobre COVID-19?$t$,
     $o$["Identificar a orientação avaliativa expressa no texto com base em evidências linguísticas.", "Comprovar cientificamente se uma notícia sobre vacinas é verdadeira ou falsa.", "Medir o estado clínico real de saúde de cada autor das postagens.", "Substituir pesquisas populacionais por contagens automáticas de palavras."]$o$, 0,
     $t$A análise de sentimentos estima polaridade ou avaliação expressa no enunciado; não verifica fatos nem substitui inquéritos populacionais.$t$,
     $t$Correto! A análise de sentimentos estima polaridade ou avaliação expressa no enunciado; não verifica fatos nem substitui inquéritos populacionais.$t$,
     $t$Resposta correta: Identificar a orientação avaliativa expressa no texto com base em evidências linguísticas. A análise de sentimentos estima polaridade ou avaliação expressa no enunciado; não verifica fatos nem substitui inquéritos populacionais.$t$),
    (2, $t$polaridade-evidencia$t$, $t$Na frase “A secretaria divulgou que 350 doses foram aplicadas nesta terça-feira”, qual rótulo de sentimento é mais adequado?$t$,
     $o$["Positivo, porque vacinação é um tema importante para a saúde pública.", "Neutro/informativo, pois o texto relata um fato sem marca avaliativa explícita.", "Negativo, porque 350 doses podem ser consideradas poucas.", "Irônico, porque não cita o nome dos profissionais de saúde."]$o$, 1,
     $t$Não se deve afirmar sentimento sem evidência textual explícita; enunciados puramente informativos são neutros.$t$,
     $t$Correto! Não se deve afirmar sentimento sem evidência textual explícita; enunciados puramente informativos são neutros.$t$,
     $t$Resposta correta: Neutro/informativo, pois o texto relata um fato sem marca avaliativa explícita. Não se deve afirmar sentimento sem evidência textual explícita; enunciados puramente informativos são neutros.$t$),
    (3, $t$alvo-aspecto$t$, $t$Em “A enfermeira foi muito atenciosa, mas a fila para o cadastro estava mal organizada”, o que ocorre com a polaridade?$t$,
     $o$["O texto é estritamente neutro, pois não contém adjetivos.", "O texto tem polaridade única positiva, pois o elogio vem primeiro.", "O texto apresenta polaridade mista direcionada a dois alvos diferentes (equipe e fila).", "O texto deve ser descartado por conter uma conjunção adversativa."]$o$, 2,
     $t$Um mesmo enunciado pode expressar avaliações opostas sobre alvos distintos; identificar o aspecto evita simplificações errôneas.$t$,
     $t$Correto! Um mesmo enunciado pode expressar avaliações opostas sobre alvos distintos; identificar o aspecto evita simplificações errôneas.$t$,
     $t$Resposta correta: O texto apresenta polaridade mista direcionada a dois alvos diferentes (equipe e fila). Um mesmo enunciado pode expressar avaliações opostas sobre alvos distintos; identificar o aspecto evita simplificações errôneas.$t$),
    (4, $t$fato-vs-opiniao$t$, $t$Qual frase contém evidência textual explícita de sentimento ou opinião?$t$,
     $o$["O posto de saúde abre às 8h para aplicação da dose de reforço.", "O Ministério da Saúde publicou nota técnica sobre o intervalo vacinal.", "Foram registrados 12 novos casos no boletim epidemiológico semanal.", "Fiquei muito satisfeito com o atendimento rápido e respeitoso da equipe."]$o$, 3,
     $t$A expressão “muito satisfeito” e os adjetivos avaliativos “rápido e respeitoso” fornecem evidência explícita de polaridade positiva.$t$,
     $t$Correto! A expressão “muito satisfeito” e os adjetivos avaliativos “rápido e respeitoso” fornecem evidência explícita de polaridade positiva.$t$,
     $t$Resposta correta: Fiquei muito satisfeito com o atendimento rápido e respeitoso da equipe. A expressão “muito satisfeito” e os adjetivos avaliativos “rápido e respeitoso” fornecem evidência explícita de polaridade positiva.$t$),
    (5, $t$gravidade-tema$t$, $t$Um jornal publica: “Boletim epidemiológico informa ocupação de 85% dos leitos de UTI”. Por que classificar isso automaticamente como sentimento negativo do autor exige cautela?$t$,
     $o$["Porque descrever um dado sanitário preocupante em tom informativo não equivale a expressar uma opinião emocional do redator.", "Porque números nunca podem aparecer em textos com sentimento.", "Porque 85% é um valor sempre considerado positivo em PLN.", "Porque notícias jornalísticas nunca podem ser processadas por algoritmos."]$o$, 0,
     $t$É preciso distinguir a gravidade factual do evento relatado da postura avaliativa expressa no texto.$t$,
     $t$Correto! É preciso distinguir a gravidade factual do evento relatado da postura avaliativa expressa no texto.$t$,
     $t$Resposta correta: Porque descrever um dado sanitário preocupante em tom informativo não equivale a expressar uma opinião emocional do redator. É preciso distinguir a gravidade factual do evento relatado da postura avaliativa expressa no texto.$t$),
    (6, $t$lexico-funcionamento$t$, $t$Como funciona uma abordagem básica de análise de sentimentos baseada em léxicos?$t$,
     $o$["Treina uma rede neural profunda com milhões de textos rotulados antes de pontuar.", "Consulta um dicionário de palavras com pesos de polaridade e agrega a pontuação dos termos encontrados.", "Agrupa documentos sem rótulo usando distribuições de tópicos latentes.", "Extrai apenas nomes de organizações e datas usando expressões regulares."]$o$, 1,
     $t$Métodos léxicos atribuem pesos predefinidos a palavras conhecidas e somam ou combinam essas pontuações.$t$,
     $t$Correto! Métodos léxicos atribuem pesos predefinidos a palavras conhecidas e somam ou combinam essas pontuações.$t$,
     $t$Resposta correta: Consulta um dicionário de palavras com pesos de polaridade e agrega a pontuação dos termos encontrados. Métodos léxicos atribuem pesos predefinidos a palavras conhecidas e somam ou combinam essas pontuações.$t$),
    (7, $t$lexico-vantagem$t$, $t$Qual é uma vantagem prática de iniciar um estudo de análise de sentimentos com uma abordagem baseada em léxicos?$t$,
     $o$["Resolve automaticamente sarcasmo, ironia e ambiguidade de domínio.", "Dispensa qualquer verificação manual dos erros produzidos.", "É transparente para auditoria e permite um protótipo inicial sem base rotulada de treino.", "Garante F1 igual a 1,00 em qualquer corpus em português."]$o$, 2,
     $t$Léxicos permitem inspecionar exatamente quais palavras determinaram o saldo e servem como baseline interpretável.$t$,
     $t$Correto! Léxicos permitem inspecionar exatamente quais palavras determinaram o saldo e servem como baseline interpretável.$t$,
     $t$Resposta correta: É transparente para auditoria e permite um protótipo inicial sem base rotulada de treino. Léxicos permitem inspecionar exatamente quais palavras determinaram o saldo e servem como baseline interpretável.$t$),
    (8, $t$lexico-cobertura$t$, $t$Em um léxico simples, a frase “O atendimento foi excepcional e impecável” recebe saldo 0 porque nenhuma dessas palavras está no dicionário. O que isso ilustra?$t$,
     $o$["Que a frase expressa sentimento verdadeiramente neutro.", "Que o texto contém erro de codificação UTF-8.", "Que a frase é irônica.", "Que saldo zero no léxico pode refletir falta de cobertura vocabular, e não neutralidade real."]$o$, 3,
     $t$Palavras fora do vocabulário do léxico recebem peso zero, podendo mascarar opiniões claras como se fossem neutras.$t$,
     $t$Correto! Palavras fora do vocabulário do léxico recebem peso zero, podendo mascarar opiniões claras como se fossem neutras.$t$,
     $t$Resposta correta: Que saldo zero no léxico pode refletir falta de cobertura vocabular, e não neutralidade real. Palavras fora do vocabulário do léxico recebem peso zero, podendo mascarar opiniões claras como se fossem neutras.$t$),
    (9, $t$lexico-saldo-aplicacao$t$, $t$Com o léxico {'rápido': +1, 'acolhedor': +1, 'fila': -1, 'atraso': -1}, qual será o saldo da frase “Houve fila e atraso, mas a equipe foi acolhedora” em um somador simples sem regras?$t$,
     $o$["-1 (negativo), pois soma -1 de “fila”, -1 de “atraso” e +1 de “acolhedora”.", "+1 (positivo), porque “acolhedora” vem por último.", "0 (neutro), porque “mas” anula as palavras anteriores.", "+2 (positivo), pois ignora substantivos negativos."]$o$, 0,
     $t$Sem regras sintáticas, o somador léxico apenas adiciona os pesos encontrados: (-1) + (-1) + (+1) = -1.$t$,
     $t$Correto! Sem regras sintáticas, o somador léxico apenas adiciona os pesos encontrados: (-1) + (-1) + (+1) = -1.$t$,
     $t$Resposta correta: -1 (negativo), pois soma -1 de “fila”, -1 de “atraso” e +1 de “acolhedora”. Sem regras sintáticas, o somador léxico apenas adiciona os pesos encontrados: (-1) + (-1) + (+1) = -1.$t$),
    (10, $t$lexico-flexoes$t$, $t$Um léxico contém apenas “organizado” (+1), mas o corpus traz “organizada” e “organizados”. Qual problema ocorre sem tratamento adequado?$t$,
     $o$["O algoritmo inverte a polaridade das formas no feminino e plural.", "As variantes morfológicas não são reconhecidas e deixam de contribuir para a pontuação.", "O código gera erro de divisão por zero.", "O dicionário passa a exigir aprendizado supervisionado."]$o$, 1,
     $t$Léxicos de formas literais sofrem com flexões de gênero, número e tempo verbal em português se não incluírem variantes ou lematização cuidada.$t$,
     $t$Correto! Léxicos de formas literais sofrem com flexões de gênero, número e tempo verbal em português se não incluírem variantes ou lematização cuidada.$t$,
     $t$Resposta correta: As variantes morfológicas não são reconhecidas e deixam de contribuir para a pontuação. Léxicos de formas literais sofrem com flexões de gênero, número e tempo verbal em português se não incluírem variantes ou lematização cuidada.$t$),
    (11, $t$negacao-stopword$t$, $t$Por que remover “não”, “nem” e “nunca” na etapa de stopwords é um erro grave em análise de sentimentos?$t$,
     $o$["Porque o Python não permite remover palavras com acento.", "Porque essas palavras aumentam o tamanho dos vetores TF-IDF de forma ilegal.", "Porque marcadores de negação podem inverter ou alterar completamente a polaridade da frase.", "Porque stopwords só existem em textos em inglês."]$o$, 2,
     $t$Remover a negação transforma “não foi seguro” em “foi seguro”, invertendo o sentido avaliativo do enunciado.$t$,
     $t$Correto! Remover a negação transforma “não foi seguro” em “foi seguro”, invertendo o sentido avaliativo do enunciado.$t$,
     $t$Resposta correta: Porque marcadores de negação podem inverter ou alterar completamente a polaridade da frase. Remover a negação transforma “não foi seguro” em “foi seguro”, invertendo o sentido avaliativo do enunciado.$t$),
    (12, $t$negacao-escopo$t$, $t$Em uma regra de escopo de negação com quebra em vírgula e conjunções adversativas (“mas”), como deve ser tratada “O atendimento não foi demorado, mas o cadastro foi confuso”?$t$,
     $o$["A negação inverte tanto “demorado” quanto “confuso”.", "A negação é ignorada completamente por haver uma vírgula.", "Apenas “confuso” é invertido para positivo.", "A negação inverte “demorado” (aliviando a crítica) e se encerra na vírgula/“mas”, mantendo “confuso” como negativo."]$o$, 3,
     $t$Delimitadores de cláusula evitam que a negação da primeira oração vaze indevidamente para a segunda oração.$t$,
     $t$Correto! Delimitadores de cláusula evitam que a negação da primeira oração vaze indevidamente para a segunda oração.$t$,
     $t$Resposta correta: A negação inverte “demorado” (aliviando a crítica) e se encerra na vírgula/“mas”, mantendo “confuso” como negativo. Delimitadores de cláusula evitam que a negação da primeira oração vaze indevidamente para a segunda oração.$t$),
    (13, $t$negacao-nao-so$t$, $t$Por que a frase “O posto não só foi rápido, mas também acolhedor” costuma enganar uma regra simples de inversão por negação?$t$,
     $o$["Porque a construção “não só” funciona como recurso de ênfase, e não como negação do adjetivo “rápido”.", "Porque “rápido” não possui polaridade definida em português.", "Porque conjunções aditivas sempre têm polaridade negativa.", "Porque a frase não possui sujeito explícito."]$o$, 0,
     $t$Nem toda ocorrência da palavra “não” inverte o sentimento; expressões correlativas como “não só ... mas também” reforçam a avaliação.$t$,
     $t$Correto! Nem toda ocorrência da palavra “não” inverte o sentimento; expressões correlativas como “não só ... mas também” reforçam a avaliação.$t$,
     $t$Resposta correta: Porque a construção “não só” funciona como recurso de ênfase, e não como negação do adjetivo “rápido”. Nem toda ocorrência da palavra “não” inverte o sentimento; expressões correlativas como “não só ... mas também” reforçam a avaliação.$t$),
    (14, $t$intensificador$t$, $t$Qual é o papel de palavras como “muito” e “extremamente” em uma regra de análise de sentimentos baseada em léxico?$t$,
     $o$["Inverter o sinal de qualquer palavra positiva para negativa.", "Aumentar a intensidade (magnitude) do peso da palavra avaliativa associada.", "Substituir a necessidade de separar treino e teste.", "Marcar automaticamente o texto como neutro."]$o$, 1,
     $t$Intensificadores modulam a força da avaliação (por exemplo, multiplicando o peso), sem inverter a polaridade por si sós.$t$,
     $t$Correto! Intensificadores modulam a força da avaliação (por exemplo, multiplicando o peso), sem inverter a polaridade por si sós.$t$,
     $t$Resposta correta: Aumentar a intensidade (magnitude) do peso da palavra avaliativa associada. Intensificadores modulam a força da avaliação (por exemplo, multiplicando o peso), sem inverter a polaridade por si sós.$t$),
    (15, $t$atenuador$t$, $t$Na frase “O atendimento foi pouco organizado”, como um atenuador (“pouco”) afeta a leitura da polaridade?$t$,
     $o$["Mantém exatamente a mesma força positiva de “muito organizado”.", "Torna a frase obrigatoriamente um comunicado clínico neutro.", "Reduz ou até inverte a avaliação favorável de “organizado”, indicando insuficiência.", "Impede a tokenização do enunciado."]$o$, 2,
     $t$Em português, “pouco + adjetivo positivo” enfraquece fortemente o elogio e frequentemente expressa avaliação negativa.$t$,
     $t$Correto! Em português, “pouco + adjetivo positivo” enfraquece fortemente o elogio e frequentemente expressa avaliação negativa.$t$,
     $t$Resposta correta: Reduz ou até inverte a avaliação favorável de “organizado”, indicando insuficiência. Em português, “pouco + adjetivo positivo” enfraquece fortemente o elogio e frequentemente expressa avaliação negativa.$t$),
    (16, $t$bigramas-negacao$t$, $t$Ao usar TfidfVectorizer em um modelo supervisionado de sentimentos, por que configurar ngram_range=(1, 2) mantendo “não” costuma ajudar?$t$,
     $o$["Porque elimina completamente a necessidade de conjunto de teste.", "Porque transforma todos os textos em neutros.", "Porque reduz o vocabulário para metade das palavras originais.", "Porque permite representar pares como “não gostei” ou “não ajudou” como atributos distintos de “gostei” e “ajudou”."]$o$, 3,
     $t$Bigramas preservam combinações locais de negação e adjetivo/verbo que se perdem em unigramas isolados.$t$,
     $t$Correto! Bigramas preservam combinações locais de negação e adjetivo/verbo que se perdem em unigramas isolados.$t$,
     $t$Resposta correta: Porque permite representar pares como “não gostei” ou “não ajudou” como atributos distintos de “gostei” e “ajudou”. Bigramas preservam combinações locais de negação e adjetivo/verbo que se perdem em unigramas isolados.$t$),
    (17, $t$dominio-teste-positivo$t$, $t$Um léxico genérico classificou “Meu exame RT-PCR deu positivo para COVID-19” como sentimento positivo. Qual é o diagnóstico correto desse erro?$t$,
     $o$["Erro de especificidade de domínio: “positivo” aqui é um termo clínico de detecção viral, não uma avaliação favorável.", "Acerto do léxico, pois “positivo” sempre expressa alegria.", "Erro de tokenização causada pelo hífen em “RT-PCR”.", "Erro de vazamento de dados no conjunto de teste."]$o$, 0,
     $t$No domínio médico, “positivo” indica presença do patógeno ou resultado reagente, sem implicar polaridade afetiva positiva.$t$,
     $t$Correto! No domínio médico, “positivo” indica presença do patógeno ou resultado reagente, sem implicar polaridade afetiva positiva.$t$,
     $t$Resposta correta: Erro de especificidade de domínio: “positivo” aqui é um termo clínico de detecção viral, não uma avaliação favorável. No domínio médico, “positivo” indica presença do patógeno ou resultado reagente, sem implicar polaridade afetiva positiva.$t$),
    (18, $t$dominio-alta$t$, $t$Compare “alta hospitalar de pacientes recuperados” e “alta nas internações em UTI”. O que esse par demonstra para análise de sentimentos?$t$,
     $o$["Que a palavra “alta” deve sempre receber peso +1 em textos de saúde.", "Que o sentido avaliativo de uma palavra depende do contexto e da expressão composta no domínio.", "Que ambos os trechos expressam necessariamente o mesmo sentimento.", "Que palavras com menos de cinco letras não carregam informação."]$o$, 1,
     $t$A mesma palavra (“alta”) participa de expressões com orientações opostas conforme o contexto epidemiológico ou hospitalar.$t$,
     $t$Correto! A mesma palavra (“alta”) participa de expressões com orientações opostas conforme o contexto epidemiológico ou hospitalar.$t$,
     $t$Resposta correta: Que o sentido avaliativo de uma palavra depende do contexto e da expressão composta no domínio. A mesma palavra (“alta”) participa de expressões com orientações opostas conforme o contexto epidemiológico ou hospitalar.$t$),
    (19, $t$dominio-reducao$t$, $t$Em “Boletim aponta redução de óbitos após ampliação da vacinação”, por que um léxico genérico que marca “redução” como -1 erra a orientação do desfecho?$t$,
     $o$["Porque “vacinação” é uma stopword obrigatória.", "Porque a frase não tem pontuação final.", "Porque reduzir um evento adverso (“óbitos”) representa um resultado favorável no domínio da saúde.", "Porque léxicos não conseguem ler palavras com cedilha."]$o$, 2,
     $t$A polaridade de verbos e substantivos de mudança (“redução”, “queda”, “aumento”) depende do objeto que está aumentando ou diminuindo.$t$,
     $t$Correto! A polaridade de verbos e substantivos de mudança (“redução”, “queda”, “aumento”) depende do objeto que está aumentando ou diminuindo.$t$,
     $t$Resposta correta: Porque reduzir um evento adverso (“óbitos”) representa um resultado favorável no domínio da saúde. A polaridade de verbos e substantivos de mudança (“redução”, “queda”, “aumento”) depende do objeto que está aumentando ou diminuindo.$t$),
    (20, $t$ironia-definicao$t$, $t$Por que a ironia e o sarcasmo representam um grande desafio para classificadores de sentimento?$t$,
     $o$["Porque textos irônicos nunca contêm adjetivos ou pontuação.", "Porque o scikit-learn bloqueia frases com mais de dez palavras.", "Porque a ironia só ocorre em textos científicos revisados por pares.", "Porque utilizam palavras literalmente positivas ou neutras cujo sentido real é invertido pelo contraste contextual."]$o$, 3,
     $t$Na ironia, a superfície lexical contradiz a intenção avaliativa; reconhecer o contraste exige contexto situacional ou pragmático.$t$,
     $t$Correto! Na ironia, a superfície lexical contradiz a intenção avaliativa; reconhecer o contraste exige contexto situacional ou pragmático.$t$,
     $t$Resposta correta: Porque utilizam palavras literalmente positivas ou neutras cujo sentido real é invertido pelo contraste contextual. Na ironia, a superfície lexical contradiz a intenção avaliativa; reconhecer o contraste exige contexto situacional ou pragmático.$t$),
    (21, $t$ironia-exemplo-covid$t$, $t$Um léxico somou +1 para “Que maravilha ficar 4 horas na fila e voltar sem vacina” devido à palavra “maravilha”. Qual análise está correta?$t$,
     $o$["Trata-se de ironia com polaridade real negativa; o léxico falhou por avaliar a palavra isolada sem o contraste da situação.", "O léxico acertou, pois o autor escolheu explicitamente a palavra “maravilha”.", "A frase deve ser rotulada como positiva até que o léxico inclua o número “4”.", "Basta remover acentos da frase para que o léxico detecte ironia automaticamente."]$o$, 0,
     $t$O contraste entre o elogio superficial (“maravilha”) e a situação adversa (4 horas de espera sem dose) caracteriza ironia negativa.$t$,
     $t$Correto! O contraste entre o elogio superficial (“maravilha”) e a situação adversa (4 horas de espera sem dose) caracteriza ironia negativa.$t$,
     $t$Resposta correta: Trata-se de ironia com polaridade real negativa; o léxico falhou por avaliar a palavra isolada sem o contraste da situação. O contraste entre o elogio superficial (“maravilha”) e a situação adversa (4 horas de espera sem dose) caracteriza ironia negativa.$t$),
    (22, $t$dominio-adaptacao$t$, $t$Qual medida melhora a precisão de um analisador léxico aplicado especificamente a textos sobre COVID-19?$t$,
     $o$["Usar um dicionário traduzido literalmente de resenhas de filmes sem qualquer revisão.", "Revisar e adaptar o léxico e regras de expressões compostas ao domínio da saúde, validando em amostra anotada.", "Remover todas as palavras ligadas a saúde, como “teste”, “vacina” e “hospital”.", "Trocar todos os rótulos neutros por positivos."]$o$, 1,
     $t$A adaptação ao domínio (como tratar “teste positivo” e “alta hospitalar”) reduz erros sistemáticos recorrentes.$t$,
     $t$Correto! A adaptação ao domínio (como tratar “teste positivo” e “alta hospitalar”) reduz erros sistemáticos recorrentes.$t$,
     $t$Resposta correta: Revisar e adaptar o léxico e regras de expressões compostas ao domínio da saúde, validando em amostra anotada. A adaptação ao domínio (como tratar “teste positivo” e “alta hospitalar”) reduz erros sistemáticos recorrentes.$t$),
    (23, $t$ironia-modelo-supervisionado$t$, $t$Um modelo supervisionado simples (TF-IDF + Regressão Logística) treinado em poucas frases resolve completamente o problema da ironia?$t$,
     $o$["Sim, porque a Regressão Logística entende contexto pragmático independentemente dos dados.", "Sim, desde que o parâmetro random_state seja fixado em 42.", "Não; sem exemplos variados e sinais contextuais suficientes, modelos lineares de saco de palavras também erram ironia.", "Não, porque a Regressão Logística só classifica textos em inglês."]$o$, 2,
     $t$Modelos baseados em frequência de termos ainda têm dificuldade com sarcasmo sutil e dependência de conhecimento de mundo.$t$,
     $t$Correto! Modelos baseados em frequência de termos ainda têm dificuldade com sarcasmo sutil e dependência de conhecimento de mundo.$t$,
     $t$Resposta correta: Não; sem exemplos variados e sinais contextuais suficientes, modelos lineares de saco de palavras também erram ironia. Modelos baseados em frequência de termos ainda têm dificuldade com sarcasmo sutil e dependência de conhecimento de mundo.$t$),
    (24, $t$lexico-vs-supervisionado$t$, $t$Qual comparação entre abordagem léxica e abordagem supervisionada é mais precisa?$t$,
     $o$["A abordagem léxica sempre supera a supervisionada quando há milhares de exemplos rotulados.", "A abordagem supervisionada não precisa de textos rotulados para aprender.", "Nenhuma das duas abordagens precisa ser avaliada com dados de teste.", "Léxicos são transparentes e dispensam treino, mas generalizam pouco fora do dicionário; modelos supervisionados aprendem padrões do domínio, mas exigem dados rotulados e avaliação rigorosa."]$o$, 3,
     $t$Cada abordagem tem compromissos claros entre custo de anotação, interpretabilidade e adaptação ao domínio.$t$,
     $t$Correto! Cada abordagem tem compromissos claros entre custo de anotação, interpretabilidade e adaptação ao domínio.$t$,
     $t$Resposta correta: Léxicos são transparentes e dispensam treino, mas generalizam pouco fora do dicionário; modelos supervisionados aprendem padrões do domínio, mas exigem dados rotulados e avaliação rigorosa. Cada abordagem tem compromissos claros entre custo de anotação, interpretabilidade e adaptação ao domínio.$t$),
    (25, $t$supervisionado-pipeline$t$, $t$Ao treinar um classificador de sentimentos com TfidfVectorizer e LogisticRegression, por que usar um Pipeline e ajustar somente no treino?$t$,
     $o$["Para impedir vazamento de dados (data leakage), garantindo que vocabulário e pesos IDF não usem informações do teste.", "Para permitir que o conjunto de teste participe da escolha dos coeficientes do modelo.", "Porque o TfidfVectorizer não funciona fora de um Pipeline.", "Para duplicar o número de textos disponíveis no treino."]$o$, 0,
     $t$Ajustar o vetorizador no corpus inteiro antes da divisão vaza estatísticas do teste para o treino e infla artificialmente a avaliação.$t$,
     $t$Correto! Ajustar o vetorizador no corpus inteiro antes da divisão vaza estatísticas do teste para o treino e infla artificialmente a avaliação.$t$,
     $t$Resposta correta: Para impedir vazamento de dados (data leakage), garantindo que vocabulário e pesos IDF não usem informações do teste. Ajustar o vetorizador no corpus inteiro antes da divisão vaza estatísticas do teste para o treino e infla artificialmente a avaliação.$t$),
    (26, $t$divisao-estratificada$t$, $t$Em um conjunto de 300 comentários (60% neutros, 30% negativos e 10% positivos), por que usar stratify=rotulos no train_test_split?$t$,
     $o$["Para descartar a classe minoritária (10%) antes do treino.", "Para preservar aproximadamente as mesmas proporções das classes no conjunto de treino e no de teste.", "Para garantir que todas as frases fiquem com o mesmo número de palavras.", "Para transformar o problema em classificação binária."]$o$, 1,
     $t$A estratificação evita que classes menos frequentes fiquem sub-representadas ou ausentes na partição de teste.$t$,
     $t$Correto! A estratificação evita que classes menos frequentes fiquem sub-representadas ou ausentes na partição de teste.$t$,
     $t$Resposta correta: Para preservar aproximadamente as mesmas proporções das classes no conjunto de treino e no de teste. A estratificação evita que classes menos frequentes fiquem sub-representadas ou ausentes na partição de teste.$t$),
    (27, $t$acuracia-insuficiente$t$, $t$Um classificador de sentimentos em um corpus com 85% de notícias neutras prevê “neutro” para todos os textos e obtém 85% de acurácia. Por que essa métrica isolada engana?$t$,
     $o$["Porque 85% é matematicamente impossível em classificação multiclasse.", "Porque a acurácia só pode ser calculada em modelos baseados em léxicos.", "Porque o modelo erra 100% dos textos positivos e negativos (recall e F1 iguais a 0 nessas classes), o que a acurácia esconde.", "Porque a acurácia não considera o número total de previsões corretas."]$o$, 2,
     $t$Em dados desbalanceados, a acurácia global pode parecer alta mesmo quando o modelo falha totalmente nas classes minoritárias.$t$,
     $t$Correto! Em dados desbalanceados, a acurácia global pode parecer alta mesmo quando o modelo falha totalmente nas classes minoritárias.$t$,
     $t$Resposta correta: Porque o modelo erra 100% dos textos positivos e negativos (recall e F1 iguais a 0 nessas classes), o que a acurácia esconde. Em dados desbalanceados, a acurácia global pode parecer alta mesmo quando o modelo falha totalmente nas classes minoritárias.$t$),
    (28, $t$precisao-negativo$t$, $t$Na avaliação da classe “negativo”, o modelo previu 20 textos como negativos e 15 realmente eram negativos segundo a referência. Qual é a precisão dessa classe?$t$,
     $o$["0,20", "0,50", "1,00", "0,75"]$o$, 3,
     $t$Precisão = VP / (VP + FP) = 15 / 20 = 0,75: 75% das previsões feitas como “negativo” estavam corretas.$t$,
     $t$Correto! Precisão = VP / (VP + FP) = 15 / 20 = 0,75: 75% das previsões feitas como “negativo” estavam corretas.$t$,
     $t$Resposta correta: 0,75. Precisão = VP / (VP + FP) = 15 / 20 = 0,75: 75% das previsões feitas como “negativo” estavam corretas.$t$),
    (29, $t$recall-negativo$t$, $t$No teste, havia 25 textos realmente negativos, e o classificador identificou corretamente 15 deles. Qual é o recall (revocação) da classe “negativo”?$t$,
     $o$["0,60", "0,75", "0,40", "0,85"]$o$, 0,
     $t$Recall = VP / (VP + FN) = 15 / 25 = 0,60: o modelo recuperou 60% de todos os textos negativos reais.$t$,
     $t$Correto! Recall = VP / (VP + FN) = 15 / 25 = 0,60: o modelo recuperou 60% de todos os textos negativos reais.$t$,
     $t$Resposta correta: 0,60. Recall = VP / (VP + FN) = 15 / 25 = 0,60: o modelo recuperou 60% de todos os textos negativos reais.$t$),
    (30, $t$f1-por-classe$t$, $t$Para a classe “negativo”, um modelo obteve precisão = 0,75 e recall = 0,60. Qual é aproximadamente o F1 dessa classe?$t$,
     $o$["0,68 (média aritmética)", "0,67 (média harmônica: 2 · 0,75 · 0,60 / (0,75 + 0,60))", "0,45 (produto das duas métricas)", "1,35 (soma das duas métricas)"]$o$, 1,
     $t$F1 = 2 · 0,75 · 0,60 / (0,75 + 0,60) = 0,90 / 1,35 ≈ 0,67.$t$,
     $t$Correto! F1 = 2 · 0,75 · 0,60 / (0,75 + 0,60) = 0,90 / 1,35 ≈ 0,67.$t$,
     $t$Resposta correta: 0,67 (média harmônica: 2 · 0,75 · 0,60 / (0,75 + 0,60)). F1 = 2 · 0,75 · 0,60 / (0,75 + 0,60) = 0,90 / 1,35 ≈ 0,67.$t$),
    (31, $t$matriz-confusao-leitura$t$, $t$Na matriz de confusão de sentimentos, 8 textos realmente neutros (“teste positivo”) foram previstos como positivos. O que esse padrão indica?$t$,
     $o$["Que os 8 textos devem ser apagados da base de teste.", "Que o modelo teve desempenho perfeito na classe neutra.", "Um erro sistemático de confusão entre a classe neutra e a positiva, sugerindo revisão de atributos ou exemplos clínicos.", "Que a classe negativa está com excesso de exemplos."]$o$, 2,
     $t$A matriz de confusão revela exatamente quais classes estão sendo trocadas, orientando correções específicas no pipeline.$t$,
     $t$Correto! A matriz de confusão revela exatamente quais classes estão sendo trocadas, orientando correções específicas no pipeline.$t$,
     $t$Resposta correta: Um erro sistemático de confusão entre a classe neutra e a positiva, sugerindo revisão de atributos ou exemplos clínicos. A matriz de confusão revela exatamente quais classes estão sendo trocadas, orientando correções específicas no pipeline.$t$),
    (32, $t$tamanho-amostra-didatica$t$, $t$Um aluno treinou um modelo de sentimentos com 21 frases de treino e 9 de teste e obteve F1 = 0,89. Como deve interpretar esse número?$t$,
     $o$["Como garantia de que o modelo atingirá 0,89 em milhões de postagens reais da internet.", "Como prova de que o modelo detecta qualquer tipo de sarcasmo.", "Como evidência de que não precisa mais coletar novos dados.", "Com cautela: em uma amostra muito pequena, as métricas têm alta variância e servem apenas como exercício didático."]$o$, 3,
     $t$Com poucas instâncias no teste, um ou dois acertos alteram drasticamente as métricas; resultados reais exigem amostras maiores e validação cruzada.$t$,
     $t$Correto! Com poucas instâncias no teste, um ou dois acertos alteram drasticamente as métricas; resultados reais exigem amostras maiores e validação cruzada.$t$,
     $t$Resposta correta: Com cautela: em uma amostra muito pequena, as métricas têm alta variância e servem apenas como exercício didático. Com poucas instâncias no teste, um ou dois acertos alteram drasticamente as métricas; resultados reais exigem amostras maiores e validação cruzada.$t$),
    (33, $t$limite-populacao$t$, $t$Em 1.000 comentários coletados em uma rede social sobre a campanha de vacinação, 58% foram classificados como negativos. Qual conclusão é defensável?$t$,
     $o$["Na amostra coletada nessa rede e segundo o método adotado, 58% das classificações foram negativas — isso não mede a opinião da população geral.", "58% dos habitantes do país rejeitam a vacinação contra COVID-19.", "A campanha de vacinação falhou em todos os municípios.", "A maioria da população sente medo de procurar postos de saúde."]$o$, 0,
     $t$Usuários de redes sociais formam uma amostra não probabilística e autoselecionada; extrapolar para a população geral é inválido.$t$,
     $t$Correto! Usuários de redes sociais formam uma amostra não probabilística e autoselecionada; extrapolar para a população geral é inválido.$t$,
     $t$Resposta correta: Na amostra coletada nessa rede e segundo o método adotado, 58% das classificações foram negativas — isso não mede a opinião da população geral. Usuários de redes sociais formam uma amostra não probabilística e autoselecionada; extrapolar para a população geral é inválido.$t$),
    (34, $t$limite-emocao-interna$t$, $t$Por que um pesquisador não deve afirmar que um usuário “estava deprimido ou em pânico” apenas porque o classificador atribuiu polaridade negativa ao texto?$t$,
     $o$["Porque classificadores de sentimento só funcionam com textos positivos.", "Porque polaridade textual indica orientação avaliativa no enunciado, não diagnóstico psicológico ou estado emocional interno comprovado.", "Porque palavras negativas não podem ser usadas em saúde pública.", "Porque o scikit-learn não calcula probabilidades para classes negativas."]$o$, 1,
     $t$Inferir estados psicológicos ou clínicos a partir de polaridade lexical extrapola o que o texto e o modelo conseguem sustentar.$t$,
     $t$Correto! Inferir estados psicológicos ou clínicos a partir de polaridade lexical extrapola o que o texto e o modelo conseguem sustentar.$t$,
     $t$Resposta correta: Porque polaridade textual indica orientação avaliativa no enunciado, não diagnóstico psicológico ou estado emocional interno comprovado. Inferir estados psicológicos ou clínicos a partir de polaridade lexical extrapola o que o texto e o modelo conseguem sustentar.$t$),
    (35, $t$concordancia-anotadores$t$, $t$Dois anotadores humanos rotularam as mesmas 100 postagens sobre COVID-19 e discordaram em 35% delas, principalmente entre “neutro” e “negativo”. O que fazer?$t$,
     $o$["Manter os rótulos divergentes sem explicação e treinar o modelo mesmo assim.", "Descartar todas as postagens neutras do estudo.", "Refinar o guia de anotação com critérios objetivos de evidência, resolver divergências e medir a concordância (ex.: Kappa).", "Substituir os dois anotadores por um léxico sem validação."]$o$, 2,
     $t$A qualidade de um classificador supervisionado é limitada pela consistência da rotulagem; um guia claro reduz ambiguidade.$t$,
     $t$Correto! A qualidade de um classificador supervisionado é limitada pela consistência da rotulagem; um guia claro reduz ambiguidade.$t$,
     $t$Resposta correta: Refinar o guia de anotação com critérios objetivos de evidência, resolver divergências e medir a concordância (ex.: Kappa). A qualidade de um classificador supervisionado é limitada pela consistência da rotulagem; um guia claro reduz ambiguidade.$t$),
    (36, $t$concept-drift$t$, $t$Um modelo de sentimentos treinado com comentários de março de 2020 (foco em lockdown e falta de máscaras) é aplicado em 2022 (doses de reforço e variantes). O que pode ocorrer?$t$,
     $o$["O desempenho melhora automaticamente porque o texto ficou mais recente.", "O modelo atualiza seus pesos sozinho durante o predict.", "Não há impacto algum, pois ambos os períodos mencionam COVID-19.", "Queda de desempenho por mudança de vocabulário e contexto temporal (deslocamento de domínio/tempo), exigindo reavaliação."]$o$, 3,
     $t$Quando a distribuição de palavras e assuntos muda ao longo do tempo, as associações aprendidas antes perdem validade.$t$,
     $t$Correto! Quando a distribuição de palavras e assuntos muda ao longo do tempo, as associações aprendidas antes perdem validade.$t$,
     $t$Resposta correta: Queda de desempenho por mudança de vocabulário e contexto temporal (deslocamento de domínio/tempo), exigindo reavaliação. Quando a distribuição de palavras e assuntos muda ao longo do tempo, as associações aprendidas antes perdem validade.$t$),
    (37, $t$privacidade-relatos$t$, $t$Ao apresentar exemplos de postagens classificadas em um relatório sobre sentimentos na pandemia, qual conduta respeita a ética e a privacidade?$t$,
     $o$["Anonimizar ou parafrasear trechos que possam identificar autores e apresentar preferencialmente resultados agregados.", "Publicar nome completo, perfil e localização exata de cada autor para comprovar os dados.", "Armazenar dados sensíveis de saúde sem controle de acesso.", "Ignorar a LGPD sempre que a postagem tiver sido feita em perfil aberto."]$o$, 0,
     $t$Relatos sobre saúde envolvem dados pessoais e potencialmente sensíveis; minimizar e anonimizar protege os indivíduos.$t$,
     $t$Correto! Relatos sobre saúde envolvem dados pessoais e potencialmente sensíveis; minimizar e anonimizar protege os indivíduos.$t$,
     $t$Resposta correta: Anonimizar ou parafrasear trechos que possam identificar autores e apresentar preferencialmente resultados agregados. Relatos sobre saúde envolvem dados pessoais e potencialmente sensíveis; minimizar e anonimizar protege os indivíduos.$t$),
    (38, $t$decisao-erro-auditoria$t$, $t$Após rodar o classificador no conjunto de teste, qual etapa traz mais ganho para entender as falhas do modelo de sentimentos?$t$,
     $o$["Aumentar o número de casas decimais da acurácia global.", "Inspecionar manualmente os falsos positivos e falsos negativos, agrupando erros por negação, ironia e termos de domínio.", "Treinar o modelo novamente usando também os dados de teste.", "Remover da avaliação todos os textos em que o modelo errou."]$o$, 1,
     $t$A análise qualitativa dos erros mostra se as falhas vêm de negação, jargão clínico, ironia ou rotulagem inconsistente.$t$,
     $t$Correto! A análise qualitativa dos erros mostra se as falhas vêm de negação, jargão clínico, ironia ou rotulagem inconsistente.$t$,
     $t$Resposta correta: Inspecionar manualmente os falsos positivos e falsos negativos, agrupando erros por negação, ironia e termos de domínio. A análise qualitativa dos erros mostra se as falhas vêm de negação, jargão clínico, ironia ou rotulagem inconsistente.$t$),
    (39, $t$cenario-bot-duplicata$t$, $t$Em um corpus de comentários sobre a pandemia, a mesma mensagem negativa foi replicada 150 vezes por contas automatizadas. Qual é o impacto se não houver deduplicação?$t$,
     $o$["A proporção de sentimento negativo fica mais fiel à opinião média da cidade.", "O classificador aprende a detectar ironia automaticamente.", "A mensagem repetida infla artificialmente a contagem negativa e pode vazar entre treino e teste se duplicatas caírem em ambos.", "As duplicatas são eliminadas automaticamente pela Regressão Logística."]$o$, 2,
     $t$Mensagens replicadas distorcem tanto estatísticas descritivas quanto a separação honesta entre treino e teste.$t$,
     $t$Correto! Mensagens replicadas distorcem tanto estatísticas descritivas quanto a separação honesta entre treino e teste.$t$,
     $t$Resposta correta: A mensagem repetida infla artificialmente a contagem negativa e pode vazar entre treino e teste se duplicatas caírem em ambos. Mensagens replicadas distorcem tanto estatísticas descritivas quanto a separação honesta entre treino e teste.$t$),
    (40, $t$relato-completo$t$, $t$Qual relato de um experimento de análise de sentimentos segue boas práticas científicas?$t$,
     $o$["“Nosso algoritmo provou com 88% de acurácia que a população reprovou a campanha.”", "“Usamos um léxico pronto da internet; como deu saldo negativo, não precisamos conferir exemplos.”", "“Treinamos e testamos nos mesmos 50 textos e obtivemos 100% de acerto.”", "“Avaliamos um léxico adaptado e uma Regressão Logística com TF-IDF (1–2 gramas) em split estratificado; relatamos matriz de confusão, precisão, recall e F1 por classe, além das limitações em ironia e representatividade do corpus.”"]$o$, 3,
     $t$Um relato responsável declara metodologia, separação correta dos dados, métricas por classe e limitações de inferência.$t$,
     $t$Correto! Um relato responsável declara metodologia, separação correta dos dados, métricas por classe e limitações de inferência.$t$,
     $t$Resposta correta: “Avaliamos um léxico adaptado e uma Regressão Logística com TF-IDF (1–2 gramas) em split estratificado; relatamos matriz de confusão, precisão, recall e F1 por classe, além das limitações em ironia e representatividade do corpus.”. Um relato responsável declara metodologia, separação correta dos dados, métricas por classe e limitações de inferência.$t$)
)
INSERT INTO questions (quiz_id, question_slug, order_index, statement, options_json, correct_option, explanation, feedback_correct, feedback_incorrect)
SELECT qz.id, s.question_slug, s.order_index, s.statement, s.options_json, s.correct_option,
       s.explanation, s.feedback_correct, s.feedback_incorrect
FROM question_seed s
JOIN quizzes qz ON qz.slug = $t$analise-sentimentos-final$t$
ON CONFLICT (quiz_id, question_slug) DO UPDATE SET
    statement = EXCLUDED.statement,
    options_json = EXCLUDED.options_json,
    correct_option = EXCLUDED.correct_option,
    explanation = EXCLUDED.explanation,
    feedback_correct = EXCLUDED.feedback_correct,
    feedback_incorrect = EXCLUDED.feedback_incorrect;
