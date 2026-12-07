-- Módulo 8: Reconhecimento de Entidades Nomeadas
-- Responsável pelo conteúdo: Ryan Ramos
-- Migração aditiva: cria a aula, as etapas, a avaliação final e o banco de 40 questões do módulo.
-- Usa ON CONFLICT para poder ser reaplicada sem duplicar registros.

INSERT INTO lessons (module_id, order_index, slug, title, objectives, concept_md, algorithm_md, covid_example_md, interpretation_md, references_md, published)
SELECT m.id, 1, $t$entidades-nomeadas$t$, $t$Reconhecimento de entidades nomeadas$t$,
       $t$Definir entidades nomeadas e suas categorias usuais; extrair pessoas, organizações, locais e datas de textos sobre COVID-19 com spaCy e regras; avaliar a extração com precisão, revocação e F1 em nível de entidade; e reconhecer limites de domínio, ambiguidade e privacidade.$t$,
       $t$O Reconhecimento de Entidades Nomeadas (REN, ou NER em inglês) identifica trechos de texto que nomeiam entidades do mundo e atribui a cada trecho uma categoria. As categorias mais comuns são pessoa, organização, local e expressões de tempo, como datas. O conjunto de rótulos depende do modelo e do corpus usado no treino: o modelo pt_core_news_sm do spaCy, usado no serviço de PLN desta plataforma, foi treinado com o WikiNER e reconhece apenas PER (pessoa), ORG (organização), LOC (local) e MISC (diversos). Ele não tem rótulo de data, que precisa ser obtido com regras ou com outro modelo.$t$,
       $t$Há três abordagens principais. (1) Regras e dicionários: expressões regulares e listas de nomes (gazetteers) são precisas em padrões fixos, mas frágeis a variações. (2) Modelos estatísticos ou neurais treinados em textos anotados, geralmente como rotulagem de sequência no esquema BIO (B = início da entidade, I = dentro, O = fora). (3) Abordagens híbridas, como o componente EntityRuler do spaCy combinado ao modelo. Fluxo de trabalho: definir as categorias e um guia de anotação → anotar uma amostra de referência → executar o extrator → comparar previsões e referência por (início, fim, rótulo) → calcular precisão, revocação e F1 por rótulo → analisar os erros e ajustar regras ou modelo.$t$,
       $t$Na frase “Em 17 de janeiro de 2021, a Anvisa aprovou o uso emergencial da CoronaVac no Brasil”, uma anotação de referência marcaria “17 de janeiro de 2021” como data, “Anvisa” como organização, “CoronaVac” como entidade diversa (produto) e “Brasil” como local. Com essas extrações em um corpus de comunicados, é possível contar quais instituições e locais são mais citados por período. Antes, porém, é preciso medir quanto o extrator acerta nesse tipo de texto.$t$,
       $t$A saída de um modelo é uma previsão, não um fato: ela depende da versão do modelo e do domínio de treino. Um modelo treinado com textos da Wikipédia pode errar organizações e produtos específicos da pandemia, trocar rótulos ou cortar entidades no lugar errado. Nomes ambíguos (“Pfizer” empresa ou vacina; “São Paulo” cidade ou governo) dependem do contexto. Por isso, avalie em uma amostra anotada do seu próprio corpus, relate métricas por rótulo e trate nomes de pessoas como dados pessoais, conforme a LGPD.$t$,
       $t$Jurafsky, D.; Martin, J. H. Speech and Language Processing, 3ª ed. (rascunho), capítulo sobre rotulagem de sequências e entidades nomeadas.
Tjong Kim Sang, E. F.; De Meulder, F. (2003). Introduction to the CoNLL-2003 Shared Task: Language-Independent Named Entity Recognition.
Nothman, J. et al. (2013). Learning multilingual named entity recognition from Wikipedia. Artificial Intelligence, 194, 151–175 (WikiNER).
Santos, D.; Cardoso, N. (orgs.) (2007). Reconhecimento de entidades mencionadas em português: documentação e actas do HAREM. Linguateca.
Documentação do spaCy: Linguistic Features — Named Entities; EntityRuler; modelo pt_core_news_sm.
Brasil. Lei nº 13.709/2018 — Lei Geral de Proteção de Dados Pessoais (LGPD).$t$, TRUE
FROM modules m WHERE m.slug = $t$reconhecimento-entidades$t$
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
    (1, $t$Etapa 1 — O que é uma entidade nomeada$t$,
     $t$Uma entidade nomeada é um trecho do texto (span) que se refere a algo específico e nomeável: uma pessoa, uma organização, um local, uma data. Cada extração tem três partes: o texto, a posição (início e fim) e o rótulo.

Exemplos em textos da pandemia:
• Pessoa (PER): Tedros Adhanom Ghebreyesus.
• Organização (ORG): Ministério da Saúde, Organização Mundial da Saúde, Fiocruz, Anvisa.
• Local (LOC): Manaus, Rio de Janeiro, Brasil.
• Data: 11 de março de 2020, 12/03/2021.
• Diversos (MISC): produtos, eventos e outras entidades, como a vacina CoronaVac.

Os limites importam: em “O Ministério da Saúde divulgou o boletim”, a organização é “Ministério da Saúde”, e não apenas “Saúde”. Substantivos comuns, como “vacina” ou “boletim”, não são entidades nomeadas no sentido usual.

Por que extrair entidades? Para responder perguntas como “quais instituições e locais são mais citados em comunicados sobre vacinação entre 2021 e 2022?” ou para indexar documentos por quem e onde.$t$,
     $py$$py$,
     $t$Atividade 1 (anotação manual). Copie as cinco frases do exemplo da Etapa 2 e marque, à mão, cada entidade com o trecho exato e um rótulo entre PER, ORG, LOC, DATA e MISC. Anote também as dúvidas (por exemplo: “janeiro de 2021”, sem o dia, é uma data?). Resultado esperado: uma tabela frase × trecho × rótulo com cerca de 15 entidades e uma lista de decisões que você precisou tomar. Ela será a sua referência (gold standard) nas próximas atividades.$t$),
    (2, $t$Etapa 2 — Extraindo entidades com spaCy$t$,
     $t$No spaCy, o texto passa por um pipeline (tokenização, análise morfológica, sintática e NER). As entidades ficam em doc.ents; para cada uma, ent.text é o trecho, ent.label_ é o rótulo e ent.start_char/ent.end_char são as posições no texto original, usadas para comparar com a referência. Em nível de token, token.ent_iob_ mostra a etiqueta BIO (B, I ou O) e token.ent_type_ o rótulo.

O modelo pt_core_news_sm é pequeno e foi treinado com a Wikipédia (WikiNER). Em textos de saúde ele pode errar organizações e produtos do domínio: na versão 3.8.0 do modelo, testada nesta aula, algumas instituições de saúde citadas nas frases não receberam o rótulo ORG. Execute o código e veja por você mesmo; a saída pode mudar em outras versões do modelo.

Você também pode colar as frases no Laboratório da plataforma, opção “Reconhecimento de Entidades Nomeadas (NER)”, que usa o mesmo modelo no serviço de PLN.$t$,
     $py$import spacy

# Instalação do modelo (uma vez): python -m spacy download pt_core_news_sm
nlp = spacy.load("pt_core_news_sm")
print("Rótulos do modelo:", nlp.get_pipe("ner").labels)

frases = [
    "Em 17 de janeiro de 2021, a Anvisa aprovou o uso emergencial da CoronaVac no Brasil.",
    "O Instituto Butantan, em São Paulo, entregou novas doses ao Ministério da Saúde.",
    "A Fiocruz, no Rio de Janeiro, divulgou um boletim em 12/03/2021.",
    "A Organização Mundial da Saúde declarou a pandemia em 11 de março de 2020.",
    "Manaus enfrentou falta de oxigênio em janeiro de 2021.",
]

for doc in nlp.pipe(frases):
    print(doc.text)
    for ent in doc.ents:
        print(f"   {ent.text!r:35} {ent.label_:5} [{ent.start_char}:{ent.end_char}]  {spacy.explain(ent.label_)}")

# Etiquetas BIO token a token da segunda frase
doc = nlp(frases[1])
print([(token.text, token.ent_iob_, token.ent_type_) for token in doc])$py$,
     $t$Atividade 2 (comparação). Execute o código e compare a saída com a sua anotação da Atividade 1. Classifique cada diferença em: entidade perdida (não encontrada), entidade a mais (marcada sem estar na referência), rótulo trocado ou limite errado. Resultado esperado: uma lista com os tipos de erro; repare em especial nas datas (o modelo não tem esse rótulo) e nas organizações de saúde.$t$),
    (3, $t$Etapa 3 — Regras e dicionários: datas e termos do domínio$t$,
     $t$Quando o modelo não cobre uma categoria (datas) ou erra termos do domínio (instituições de saúde), regras ajudam. O EntityRuler do spaCy aceita dois tipos de padrão:
• Padrões por token, com atributos como LOWER, IS_DIGIT, LENGTH e REGEX.
• Frases exatas, como um dicionário (gazetteer) de nomes.

Ao adicionar o EntityRuler com before="ner", as entidades das regras são definidas primeiro e o componente ner as respeita, preenchendo apenas o restante do texto.

Regras também erram: a expressão \d{1,2}/\d{1,2}/\d{4} aceita “45/19/2021”, que não é uma data válida, e um dicionário só reconhece os nomes que estão nele. Cada regra deve ser testada com exemplos positivos e negativos.$t$,
     $py$import spacy

nlp = spacy.load("pt_core_news_sm")

MESES = ["janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho",
         "agosto", "setembro", "outubro", "novembro", "dezembro"]

regras = nlp.add_pipe("entity_ruler", before="ner")
regras.add_patterns([
    # "17 de janeiro de 2021"
    {"label": "DATA", "pattern": [{"IS_DIGIT": True}, {"LOWER": "de"}, {"LOWER": {"IN": MESES}},
                                  {"LOWER": "de"}, {"IS_DIGIT": True, "LENGTH": 4}]},
    # "12/03/2021" (o tokenizador do spaCy mantém essa data como um único token)
    {"label": "DATA", "pattern": [{"TEXT": {"REGEX": r"^\d{1,2}/\d{1,2}/\d{4}$"}}]},
    # pequeno dicionário de organizações do domínio
    {"label": "ORG", "pattern": "Anvisa"},
    {"label": "ORG", "pattern": "Fiocruz"},
    {"label": "ORG", "pattern": "Instituto Butantan"},
])

print("Pipeline:", nlp.pipe_names)

frases = [
    "Em 17 de janeiro de 2021, a Anvisa aprovou o uso emergencial da CoronaVac no Brasil.",
    "O Instituto Butantan, em São Paulo, entregou novas doses ao Ministério da Saúde.",
    "A Fiocruz, no Rio de Janeiro, divulgou um boletim em 12/03/2021.",
    "A Organização Mundial da Saúde declarou a pandemia em 11 de março de 2020.",
    "Manaus enfrentou falta de oxigênio em janeiro de 2021.",
]
frases.append("O boletim de 45/19/2021 trazia um erro de digitação.")  # caso negativo

for doc in nlp.pipe(frases):
    print([(ent.text, ent.label_) for ent in doc.ents])$py$,
     $t$Atividade 3 (regras). (1) Crie um padrão para datas no formato mês e ano, como “janeiro de 2021” e “março de 2022”, sem quebrar o padrão de dia completo. (2) Corrija a regra de barras para não aceitar dia acima de 31 nem mês acima de 12. (3) Teste com pelo menos três frases positivas e duas negativas (por exemplo, “a dose de 2 ml”). Resultado esperado: a frase de Manaus passa a ter uma DATA, “45/19/2021” deixa de ser marcada e nenhuma frase negativa gera DATA. Dica: no padrão de dia completo, a ordem dos padrões e o tamanho do trecho importam; confira se “11 de março de 2020” continua inteiro.$t$),
    (4, $t$Etapa 4 — Avaliando: precisão, revocação e F1$t$,
     $t$Avaliar NER é comparar as previsões com uma anotação de referência (gold standard), feita à mão segundo um guia. Na avaliação estrita (como no CoNLL-2003), uma previsão só é acerto se início, fim e rótulo forem iguais aos da referência.
• Verdadeiro positivo (VP): previsão idêntica a uma entidade da referência.
• Falso positivo (FP): previsão que não está na referência — inclusive rótulo trocado ou limite errado.
• Falso negativo (FN): entidade da referência que não foi prevista exatamente.

Precisão = VP / (VP + FP): das entidades previstas, quantas estão certas.
Revocação (recall) = VP / (VP + FN): das entidades da referência, quantas foram encontradas.
F1 = 2 · P · R / (P + R): média harmônica, que cai quando uma das duas é baixa.

Atenção: um limite errado (prever “Organização Mundial” quando a referência é “Organização Mundial da Saúde”) conta como um FP e um FN. Rótulo trocado também. Relate as métricas por rótulo, pois a média geral pode esconder um rótulo com desempenho ruim.

O código abaixo define a referência pelo texto do trecho (as posições são calculadas por texto.index, para evitar erros de contagem manual) e compara com o modelo, com e sem as regras da Etapa 3.$t$,
     $py$import spacy
from collections import Counter

frases = [
    "Em 17 de janeiro de 2021, a Anvisa aprovou o uso emergencial da CoronaVac no Brasil.",
    "O Instituto Butantan, em São Paulo, entregou novas doses ao Ministério da Saúde.",
    "A Fiocruz, no Rio de Janeiro, divulgou um boletim em 12/03/2021.",
    "A Organização Mundial da Saúde declarou a pandemia em 11 de março de 2020.",
    "Manaus enfrentou falta de oxigênio em janeiro de 2021.",
]

# Referência (gold standard): (índice da frase, trecho, rótulo)
referencia_bruta = [
    (0, "17 de janeiro de 2021", "DATA"), (0, "Anvisa", "ORG"), (0, "CoronaVac", "MISC"), (0, "Brasil", "LOC"),
    (1, "Instituto Butantan", "ORG"), (1, "São Paulo", "LOC"), (1, "Ministério da Saúde", "ORG"),
    (2, "Fiocruz", "ORG"), (2, "Rio de Janeiro", "LOC"), (2, "12/03/2021", "DATA"),
    (3, "Organização Mundial da Saúde", "ORG"), (3, "11 de março de 2020", "DATA"),
    (4, "Manaus", "LOC"), (4, "janeiro de 2021", "DATA"),
]
referencia = set()
for i, trecho, rotulo in referencia_bruta:
    inicio = frases[i].index(trecho)
    referencia.add((i, inicio, inicio + len(trecho), rotulo))


def prever(nlp):
    return {(i, e.start_char, e.end_char, e.label_)
            for i, doc in enumerate(nlp.pipe(frases)) for e in doc.ents}


def avaliar(ref, prev):
    rotulos = sorted({r[3] for r in ref | prev})
    for rotulo in rotulos + ["TOTAL"]:
        r = {x for x in ref if rotulo in (x[3], "TOTAL")}
        p = {x for x in prev if rotulo in (x[3], "TOTAL")}
        vp, fp, fn = len(r & p), len(p - r), len(r - p)
        precisao = vp / (vp + fp) if vp + fp else 0.0
        revocacao = vp / (vp + fn) if vp + fn else 0.0
        f1 = 2 * precisao * revocacao / (precisao + revocacao) if precisao + revocacao else 0.0
        print(f"  {rotulo:6} VP={vp:2} FP={fp:2} FN={fn:2}  P={precisao:.2f} R={revocacao:.2f} F1={f1:.2f}")


nlp = spacy.load("pt_core_news_sm")
print("Somente o modelo:")
avaliar(referencia, prever(nlp))

MESES = ["janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho",
         "agosto", "setembro", "outubro", "novembro", "dezembro"]

regras = nlp.add_pipe("entity_ruler", before="ner")
regras.add_patterns([
    # "17 de janeiro de 2021"
    {"label": "DATA", "pattern": [{"IS_DIGIT": True}, {"LOWER": "de"}, {"LOWER": {"IN": MESES}},
                                  {"LOWER": "de"}, {"IS_DIGIT": True, "LENGTH": 4}]},
    # "12/03/2021" (o tokenizador do spaCy mantém essa data como um único token)
    {"label": "DATA", "pattern": [{"TEXT": {"REGEX": r"^\d{1,2}/\d{1,2}/\d{4}$"}}]},
    # pequeno dicionário de organizações do domínio
    {"label": "ORG", "pattern": "Anvisa"},
    {"label": "ORG", "pattern": "Fiocruz"},
    {"label": "ORG", "pattern": "Instituto Butantan"},
])

print("Modelo + regras da Etapa 3:")
avaliar(referencia, prever(nlp))
# Atenção: as regras foram escritas olhando estas mesmas frases, então essa melhora é otimista.
# Para medir de verdade, avalie em frases novas que não foram usadas para criar as regras.$py$,
     $t$Atividade 4 (avaliação). Execute o código e registre a tabela de VP, FP e FN por rótulo nas duas configurações. Depois: (1) acrescente a sua regra de mês e ano da Atividade 3 e avalie de novo; (2) escreva três frases novas sobre a pandemia, anote a referência e inclua-as na avaliação. Resultado esperado: uma tabela comparando as configurações, a identificação do rótulo com pior F1 e uma explicação de por que as regras melhoram estas frases, mas podem não melhorar frases novas que o dicionário não cobre.$t$),
    (5, $t$Etapa 5 — Limites, ambiguidade e privacidade$t$,
     $t$Limites que precisam aparecer em qualquer relato de NER:
• Domínio: modelos treinados em um tipo de texto (Wikipédia) perdem desempenho em outro (boletins epidemiológicos, postagens). Meça no seu corpus.
• Ambiguidade: “Pfizer” pode ser a empresa ou a vacina; “São Paulo anunciou novas regras” usa o nome do local para se referir ao governo (metonímia); “Butantan” é instituto e também bairro. O contexto define o rótulo, e esquemas de anotação diferentes decidem de forma diferente.
• Capitalização: é uma pista forte. Converter o texto para minúsculas antes do NER costuma prejudicar a extração; por outro lado, heurísticas que marcam toda palavra iniciada por maiúscula erram no início das frases.
• Variantes: “OMS”, “Organização Mundial da Saúde” e “WHO” são a mesma entidade. Para contar menções, normalize as variantes com uma tabela de equivalências documentada.
• Contagens: a frequência de uma entidade descreve o corpus e depende das fontes e dos erros do extrator; não mede importância nem confiança da população.
• Privacidade: nomes de pessoas são dados pessoais. Pela LGPD, colete apenas o necessário, proteja ou anonimize os nomes e publique resultados agregados. Não cruze nomes extraídos com outras bases para montar perfis.$t$,
     $py$$py$,
     $t$Atividade 5 (planejamento). Você vai extrair entidades de 1.000 comunicados sobre vacinação. Escreva um plano de até 12 linhas com: tamanho e forma de sorteio da amostra a anotar; guia de anotação (pelo menos três regras de limite, como incluir ou não títulos e siglas); métricas por rótulo que serão relatadas; como tratar variantes de nomes; e como proteger nomes de pessoas. Resultado esperado: um plano que permita a outra pessoa repetir a avaliação e que não exponha dados pessoais.$t$)
)
INSERT INTO lesson_sections (lesson_id, order_index, title, content_md, python_code, exercise_md)
SELECT l.id, s.order_index, s.title, s.content_md, s.python_code, s.exercise_md
FROM section_seed s
JOIN lessons l ON l.slug = $t$entidades-nomeadas$t$
JOIN modules m ON m.id = l.module_id AND m.slug = $t$reconhecimento-entidades$t$
ON CONFLICT (lesson_id, order_index) DO UPDATE SET
    title = EXCLUDED.title,
    content_md = EXCLUDED.content_md,
    python_code = EXCLUDED.python_code,
    exercise_md = EXCLUDED.exercise_md;

INSERT INTO quizzes (module_id, lesson_id, slug, title, min_score, xp_reward)
SELECT l.module_id, l.id, $t$entidades-nomeadas-final$t$, $t$Quiz final: reconhecimento de entidades nomeadas$t$, 70, 50
FROM lessons l JOIN modules m ON m.id = l.module_id
WHERE l.slug = $t$entidades-nomeadas$t$ AND m.slug = $t$reconhecimento-entidades$t$
ON CONFLICT (slug) DO UPDATE SET lesson_id = EXCLUDED.lesson_id, title = EXCLUDED.title,
    min_score = EXCLUDED.min_score, xp_reward = EXCLUDED.xp_reward;

WITH question_seed(order_index, question_slug, statement, options_json, correct_option, explanation, feedback_correct, feedback_incorrect) AS (
    VALUES
    (1, $t$definicao$t$, $t$O que faz o Reconhecimento de Entidades Nomeadas (NER)?$t$,
     $o$["Identifica trechos do texto que nomeiam entidades e atribui a eles uma categoria, como pessoa, organização ou local.", "Classifica o sentimento de cada frase.", "Corrige a ortografia de nomes próprios.", "Agrupa documentos por assunto."]$o$, 0,
     $t$NER localiza trechos (spans) e lhes atribui rótulos; sentimento e agrupamento por assunto são outras tarefas.$t$,
     $t$Correto! NER localiza trechos (spans) e lhes atribui rótulos; sentimento e agrupamento por assunto são outras tarefas.$t$,
     $t$Resposta correta: Identifica trechos do texto que nomeiam entidades e atribui a eles uma categoria, como pessoa, organização ou local. NER localiza trechos (spans) e lhes atribui rótulos; sentimento e agrupamento por assunto são outras tarefas.$t$),
    (2, $t$limite-org$t$, $t$Na frase “O Ministério da Saúde divulgou o boletim”, qual é a entidade de organização mais adequada?$t$,
     $o$["“Saúde”", "“Ministério da Saúde”", "“boletim”", "“divulgou”"]$o$, 1,
     $t$A entidade é o nome completo da organização; marcar só “Saúde” seria um erro de limite.$t$,
     $t$Correto! A entidade é o nome completo da organização; marcar só “Saúde” seria um erro de limite.$t$,
     $t$Resposta correta: “Ministério da Saúde”. A entidade é o nome completo da organização; marcar só “Saúde” seria um erro de limite.$t$),
    (3, $t$categorias$t$, $t$Em “A Fiocruz, no Rio de Janeiro, divulgou um boletim em 12/03/2021”, qual correspondência está correta?$t$,
     $o$["Fiocruz → local; Rio de Janeiro → organização; 12/03/2021 → pessoa.", "Fiocruz → pessoa; Rio de Janeiro → data; 12/03/2021 → local.", "Fiocruz → organização; Rio de Janeiro → local; 12/03/2021 → data.", "Fiocruz → data; Rio de Janeiro → pessoa; 12/03/2021 → organização."]$o$, 2,
     $t$A Fiocruz é uma instituição (organização), o Rio de Janeiro é um local e 12/03/2021 é uma data.$t$,
     $t$Correto! A Fiocruz é uma instituição (organização), o Rio de Janeiro é um local e 12/03/2021 é uma data.$t$,
     $t$Resposta correta: Fiocruz → organização; Rio de Janeiro → local; 12/03/2021 → data. A Fiocruz é uma instituição (organização), o Rio de Janeiro é um local e 12/03/2021 é uma data.$t$),
    (4, $t$rotulos-pt$t$, $t$Quais rótulos de entidade o modelo pt_core_news_sm do spaCy usa?$t$,
     $o$["PERSON, NORP, GPE e DATE.", "B, I e O.", "NOUN, VERB e ADJ.", "PER, ORG, LOC e MISC."]$o$, 3,
     $t$O modelo português foi treinado com o WikiNER e tem os rótulos PER, ORG, LOC e MISC. B/I/O são etiquetas do esquema BIO e NOUN/VERB/ADJ são classes gramaticais.$t$,
     $t$Correto! O modelo português foi treinado com o WikiNER e tem os rótulos PER, ORG, LOC e MISC. B/I/O são etiquetas do esquema BIO e NOUN/VERB/ADJ são classes gramaticais.$t$,
     $t$Resposta correta: PER, ORG, LOC e MISC. O modelo português foi treinado com o WikiNER e tem os rótulos PER, ORG, LOC e MISC. B/I/O são etiquetas do esquema BIO e NOUN/VERB/ADJ são classes gramaticais.$t$),
    (5, $t$sem-data$t$, $t$Como o pt_core_news_sm não possui rótulo de data, qual estratégia permite extrair datas com ele?$t$,
     $o$["Adicionar regras, como expressões regulares ou padrões no EntityRuler.", "Converter todo o texto para letras maiúsculas.", "Remover os números do texto.", "Aumentar o número de tópicos."]$o$, 0,
     $t$Regras complementam o modelo em categorias que ele não cobre, como datas.$t$,
     $t$Correto! Regras complementam o modelo em categorias que ele não cobre, como datas.$t$,
     $t$Resposta correta: Adicionar regras, como expressões regulares ou padrões no EntityRuler. Regras complementam o modelo em categorias que ele não cobre, como datas.$t$),
    (6, $t$bio-b$t$, $t$No esquema BIO, o que indica a etiqueta B?$t$,
     $o$["Que o token está fora de qualquer entidade.", "Que o token é o início de uma entidade.", "Que o token é um verbo.", "Que a entidade é bilíngue."]$o$, 1,
     $t$B = início (begin), I = dentro (inside), O = fora (outside).$t$,
     $t$Correto! B = início (begin), I = dentro (inside), O = fora (outside).$t$,
     $t$Resposta correta: Que o token é o início de uma entidade. B = início (begin), I = dentro (inside), O = fora (outside).$t$),
    (7, $t$bio-seq$t$, $t$Qual sequência BIO representa “Instituto Butantan” como organização em “O Instituto Butantan produziu doses”?$t$,
     $o$["O B-ORG B-ORG O O", "B-ORG I-ORG I-ORG I-ORG", "O B-ORG I-ORG O O", "O I-ORG B-ORG O O"]$o$, 2,
     $t$“O” fica fora, “Instituto” inicia a entidade (B-ORG), “Butantan” continua (I-ORG) e as demais palavras ficam fora.$t$,
     $t$Correto! “O” fica fora, “Instituto” inicia a entidade (B-ORG), “Butantan” continua (I-ORG) e as demais palavras ficam fora.$t$,
     $t$Resposta correta: O B-ORG I-ORG O O. “O” fica fora, “Instituto” inicia a entidade (B-ORG), “Butantan” continua (I-ORG) e as demais palavras ficam fora.$t$),
    (8, $t$doc-ents$t$, $t$No spaCy, onde ficam as entidades reconhecidas de um texto processado com doc = nlp(texto)?$t$,
     $o$["Em doc.sents", "Em doc.noun_chunks", "Em nlp.vocab", "Em doc.ents"]$o$, 3,
     $t$doc.ents contém os spans de entidades; doc.sents são as sentenças e doc.noun_chunks os sintagmas nominais.$t$,
     $t$Correto! doc.ents contém os spans de entidades; doc.sents são as sentenças e doc.noun_chunks os sintagmas nominais.$t$,
     $t$Resposta correta: Em doc.ents. doc.ents contém os spans de entidades; doc.sents são as sentenças e doc.noun_chunks os sintagmas nominais.$t$),
    (9, $t$label-attr$t$, $t$Para cada entidade ent em doc.ents, qual atributo traz o rótulo como texto?$t$,
     $o$["ent.label_", "ent.lemma_", "ent.pos_", "ent.dep_"]$o$, 0,
     $t$label_ é o rótulo em texto (por exemplo, “ORG”); lemma_, pos_ e dep_ são atributos de outras análises.$t$,
     $t$Correto! label_ é o rótulo em texto (por exemplo, “ORG”); lemma_, pos_ e dep_ são atributos de outras análises.$t$,
     $t$Resposta correta: ent.label_. label_ é o rótulo em texto (por exemplo, “ORG”); lemma_, pos_ e dep_ são atributos de outras análises.$t$),
    (10, $t$char-offsets$t$, $t$Para que servem ent.start_char e ent.end_char?$t$,
     $o$["Indicam a confiança do modelo na entidade.", "Indicam a posição do trecho no texto original, permitindo comparar com a anotação de referência.", "Indicam quantas vezes a entidade aparece no corpus.", "Indicam o idioma da entidade."]$o$, 1,
     $t$As posições de caractere permitem verificar se o trecho previsto coincide exatamente com o anotado.$t$,
     $t$Correto! As posições de caractere permitem verificar se o trecho previsto coincide exatamente com o anotado.$t$,
     $t$Resposta correta: Indicam a posição do trecho no texto original, permitindo comparar com a anotação de referência. As posições de caractere permitem verificar se o trecho previsto coincide exatamente com o anotado.$t$),
    (11, $t$regras-vs-modelo$t$, $t$Qual afirmação compara corretamente regras e modelos estatísticos em NER?$t$,
     $o$["Regras generalizam melhor para padrões nunca vistos.", "Modelos estatísticos nunca erram limites de entidades.", "Regras são precisas em padrões fixos, mas frágeis a variações; modelos generalizam a partir de exemplos anotados, mas podem errar fora do domínio de treino.", "As duas abordagens dispensam avaliação."]$o$, 2,
     $t$Cada abordagem tem pontos fortes e fracos; por isso abordagens híbridas são comuns, e ambas precisam ser avaliadas.$t$,
     $t$Correto! Cada abordagem tem pontos fortes e fracos; por isso abordagens híbridas são comuns, e ambas precisam ser avaliadas.$t$,
     $t$Resposta correta: Regras são precisas em padrões fixos, mas frágeis a variações; modelos generalizam a partir de exemplos anotados, mas podem errar fora do domínio de treino. Cada abordagem tem pontos fortes e fracos; por isso abordagens híbridas são comuns, e ambas precisam ser avaliadas.$t$),
    (12, $t$gazetteer$t$, $t$Um dicionário (gazetteer) com nomes de vacinas como “CoronaVac” e “Comirnaty” é útil porque:$t$,
     $o$["substitui completamente a avaliação.", "reconhece qualquer vacina lançada no futuro.", "elimina a ambiguidade de todas as palavras.", "ajuda a reconhecer termos do domínio que um modelo genérico pode não identificar."]$o$, 3,
     $t$Dicionários cobrem nomes conhecidos do domínio, mas só reconhecem o que está na lista e ainda precisam ser avaliados.$t$,
     $t$Correto! Dicionários cobrem nomes conhecidos do domínio, mas só reconhecem o que está na lista e ainda precisam ser avaliados.$t$,
     $t$Resposta correta: ajuda a reconhecer termos do domínio que um modelo genérico pode não identificar. Dicionários cobrem nomes conhecidos do domínio, mas só reconhecem o que está na lista e ainda precisam ser avaliados.$t$),
    (13, $t$entityruler-antes$t$, $t$Por que o EntityRuler costuma ser adicionado com before="ner" quando se quer que as regras prevaleçam?$t$,
     $o$["Porque as entidades das regras são definidas primeiro e o componente ner as respeita, preenchendo apenas o restante.", "Porque o ner não funciona sem o EntityRuler.", "Porque isso acelera o download do modelo.", "Porque as regras só aceitam textos já anotados."]$o$, 0,
     $t$Com o EntityRuler antes do ner, o modelo ajusta suas previsões em torno das entidades já marcadas pelas regras.$t$,
     $t$Correto! Com o EntityRuler antes do ner, o modelo ajusta suas previsões em torno das entidades já marcadas pelas regras.$t$,
     $t$Resposta correta: Porque as entidades das regras são definidas primeiro e o componente ner as respeita, preenchendo apenas o restante. Com o EntityRuler antes do ner, o modelo ajusta suas previsões em torno das entidades já marcadas pelas regras.$t$),
    (14, $t$regex-data$t$, $t$Qual expressão regular reconhece datas no formato dd/mm/aaaa, como 05/02/2021?$t$,
     $o$["\\d{4}-\\d{2}", "\\b\\d{2}/\\d{2}/\\d{4}\\b", "[A-Z][a-z]+", "\\s+"]$o$, 1,
     $t$\d{2}/\d{2}/\d{4} exige dois dígitos, barra, dois dígitos, barra e quatro dígitos; \b marca limites de palavra.$t$,
     $t$Correto! \d{2}/\d{2}/\d{4} exige dois dígitos, barra, dois dígitos, barra e quatro dígitos; \b marca limites de palavra.$t$,
     $t$Resposta correta: \b\d{2}/\d{2}/\d{4}\b. \d{2}/\d{2}/\d{4} exige dois dígitos, barra, dois dígitos, barra e quatro dígitos; \b marca limites de palavra.$t$),
    (15, $t$regex-limite$t$, $t$A regra \d{2}/\d{2}/\d{4} pode gerar qual problema?$t$,
     $o$["Não reconhece nenhuma data.", "Reconhece apenas nomes de pessoas.", "Aceita sequências impossíveis, como 45/19/2021, pois não valida dia e mês.", "Apaga as datas do texto."]$o$, 2,
     $t$A regra verifica só o formato; validar dia (1–31) e mês (1–12) exige padrões mais restritos ou checagem posterior.$t$,
     $t$Correto! A regra verifica só o formato; validar dia (1–31) e mês (1–12) exige padrões mais restritos ou checagem posterior.$t$,
     $t$Resposta correta: Aceita sequências impossíveis, como 45/19/2021, pois não valida dia e mês. A regra verifica só o formato; validar dia (1–31) e mês (1–12) exige padrões mais restritos ou checagem posterior.$t$),
    (16, $t$ambiguidade-pfizer$t$, $t$Em “Recebi a Pfizer ontem” e “A Pfizer anunciou resultados”, por que o NER pode ter dificuldade?$t$,
     $o$["Porque “Pfizer” é um verbo.", "Porque o modelo não aceita nomes estrangeiros.", "Porque a palavra está no início da frase.", "Porque o mesmo nome se refere à vacina na primeira frase e à empresa na segunda; o contexto define a categoria."]$o$, 3,
     $t$Nomes de empresas usados para designar produtos são ambíguos; o rótulo correto depende do contexto e do guia de anotação.$t$,
     $t$Correto! Nomes de empresas usados para designar produtos são ambíguos; o rótulo correto depende do contexto e do guia de anotação.$t$,
     $t$Resposta correta: Porque o mesmo nome se refere à vacina na primeira frase e à empresa na segunda; o contexto define a categoria. Nomes de empresas usados para designar produtos são ambíguos; o rótulo correto depende do contexto e do guia de anotação.$t$),
    (17, $t$metonimia$t$, $t$Em “São Paulo anunciou novas regras de quarentena”, por que a classificação de “São Paulo” é discutível?$t$,
     $o$["Porque “São” é sempre um verbo.", "Porque o nome do local é usado para designar o governo (metonímia), e esquemas de anotação tratam isso de formas diferentes.", "Porque nomes compostos nunca são entidades.", "Porque o modelo só reconhece cidades estrangeiras."]$o$, 1,
     $t$Quem anuncia regras é o governo, não o território; alguns guias rotulam pelo nome (LOC) e outros pela função (ORG).$t$,
     $t$Correto! Quem anuncia regras é o governo, não o território; alguns guias rotulam pelo nome (LOC) e outros pela função (ORG).$t$,
     $t$Resposta correta: Porque o nome do local é usado para designar o governo (metonímia), e esquemas de anotação tratam isso de formas diferentes. Quem anuncia regras é o governo, não o território; alguns guias rotulam pelo nome (LOC) e outros pela função (ORG).$t$),
    (18, $t$limite-erro$t$, $t$A referência marca “Organização Mundial da Saúde” como ORG, mas o sistema marcou apenas “Organização Mundial” como ORG. Na avaliação por correspondência exata, isso conta como:$t$,
     $o$["acerto completo.", "acerto parcial de 75%.", "um falso positivo e um falso negativo.", "nada, pois é ignorado."]$o$, 2,
     $t$Na avaliação estrita, o trecho previsto não coincide com o da referência: a previsão é FP e a entidade não encontrada é FN.$t$,
     $t$Correto! Na avaliação estrita, o trecho previsto não coincide com o da referência: a previsão é FP e a entidade não encontrada é FN.$t$,
     $t$Resposta correta: um falso positivo e um falso negativo. Na avaliação estrita, o trecho previsto não coincide com o da referência: a previsão é FP e a entidade não encontrada é FN.$t$),
    (19, $t$rotulo-trocado$t$, $t$O sistema marcou “Instituto Butantan” como LOC, mas a referência diz ORG para o mesmo trecho. Na avaliação estrita por (início, fim, rótulo):$t$,
     $o$["É acerto, pois o trecho está certo.", "É ignorado.", "Conta como dois verdadeiros positivos.", "Conta como erro: um falso positivo (LOC) e um falso negativo (ORG)."]$o$, 3,
     $t$O rótulo faz parte da comparação; trecho certo com rótulo errado não é acerto.$t$,
     $t$Correto! O rótulo faz parte da comparação; trecho certo com rótulo errado não é acerto.$t$,
     $t$Resposta correta: Conta como erro: um falso positivo (LOC) e um falso negativo (ORG). O rótulo faz parte da comparação; trecho certo com rótulo errado não é acerto.$t$),
    (20, $t$precisao$t$, $t$O que mede a precisão na avaliação de NER?$t$,
     $o$["Entre as entidades previstas pelo sistema, a proporção que está correta.", "Entre as entidades da referência, a proporção encontrada.", "A velocidade do modelo.", "O número de rótulos diferentes."]$o$, 0,
     $t$Precisão = VP / (VP + FP): avalia a qualidade do que foi marcado.$t$,
     $t$Correto! Precisão = VP / (VP + FP): avalia a qualidade do que foi marcado.$t$,
     $t$Resposta correta: Entre as entidades previstas pelo sistema, a proporção que está correta. Precisão = VP / (VP + FP): avalia a qualidade do que foi marcado.$t$),
    (21, $t$recall$t$, $t$O que mede a revocação (recall)?$t$,
     $o$["A proporção de tokens fora de entidades.", "Entre as entidades da referência, a proporção que o sistema encontrou corretamente.", "A proporção de previsões incorretas.", "O tamanho médio das entidades."]$o$, 1,
     $t$Revocação = VP / (VP + FN): avalia quanto da referência foi recuperado.$t$,
     $t$Correto! Revocação = VP / (VP + FN): avalia quanto da referência foi recuperado.$t$,
     $t$Resposta correta: Entre as entidades da referência, a proporção que o sistema encontrou corretamente. Revocação = VP / (VP + FN): avalia quanto da referência foi recuperado.$t$),
    (22, $t$calc-precisao$t$, $t$Um sistema previu 10 entidades, das quais 8 estão corretas; a referência tem 16 entidades. Qual é a precisão?$t$,
     $o$["0,50", "0,62", "0,80", "1,00"]$o$, 2,
     $t$Precisão = 8 / 10 = 0,80.$t$,
     $t$Correto! Precisão = 8 / 10 = 0,80.$t$,
     $t$Resposta correta: 0,80. Precisão = 8 / 10 = 0,80.$t$),
    (23, $t$calc-recall$t$, $t$No mesmo cenário (8 acertos, 10 previstas, 16 na referência), qual é a revocação?$t$,
     $o$["0,80", "0,62", "0,16", "0,50"]$o$, 3,
     $t$Revocação = 8 / 16 = 0,50.$t$,
     $t$Correto! Revocação = 8 / 16 = 0,50.$t$,
     $t$Resposta correta: 0,50. Revocação = 8 / 16 = 0,50.$t$),
    (24, $t$calc-f1$t$, $t$Com precisão 0,80 e revocação 0,50, qual é aproximadamente o F1?$t$,
     $o$["0,62", "0,65", "0,40", "1,30"]$o$, 0,
     $t$F1 = 2 · 0,80 · 0,50 / (0,80 + 0,50) = 0,80 / 1,30 ≈ 0,62. A média aritmética (0,65) não é o F1.$t$,
     $t$Correto! F1 = 2 · 0,80 · 0,50 / (0,80 + 0,50) = 0,80 / 1,30 ≈ 0,62. A média aritmética (0,65) não é o F1.$t$,
     $t$Resposta correta: 0,62. F1 = 2 · 0,80 · 0,50 / (0,80 + 0,50) = 0,80 / 1,30 ≈ 0,62. A média aritmética (0,65) não é o F1.$t$),
    (25, $t$f1-harmonica$t$, $t$Por que o F1 usa a média harmônica de precisão e revocação?$t$,
     $o$["Porque é mais fácil de calcular que a média aritmética.", "Porque penaliza desequilíbrios: um valor muito baixo em uma das métricas puxa o F1 para baixo.", "Porque ignora os falsos negativos.", "Porque sempre resulta em 1."]$o$, 1,
     $t$A média harmônica fica próxima do menor valor, impedindo que uma métrica alta esconda outra muito baixa.$t$,
     $t$Correto! A média harmônica fica próxima do menor valor, impedindo que uma métrica alta esconda outra muito baixa.$t$,
     $t$Resposta correta: Porque penaliza desequilíbrios: um valor muito baixo em uma das métricas puxa o F1 para baixo. A média harmônica fica próxima do menor valor, impedindo que uma métrica alta esconda outra muito baixa.$t$),
    (26, $t$alta-precisao$t$, $t$Uma regra de datas tem precisão 0,95 e revocação 0,40. Qual é a interpretação?$t$,
     $o$["A regra encontra quase todas as datas, mas erra muitas.", "A regra é perfeita.", "Quando marca uma data, quase sempre acerta, mas deixa de encontrar a maioria das datas da referência.", "As métricas são incompatíveis e devem ser descartadas."]$o$, 2,
     $t$Precisão alta com revocação baixa é típico de regras restritas: acertam o que cobrem, mas cobrem pouco.$t$,
     $t$Correto! Precisão alta com revocação baixa é típico de regras restritas: acertam o que cobrem, mas cobrem pouco.$t$,
     $t$Resposta correta: Quando marca uma data, quase sempre acerta, mas deixa de encontrar a maioria das datas da referência. Precisão alta com revocação baixa é típico de regras restritas: acertam o que cobrem, mas cobrem pouco.$t$),
    (27, $t$por-rotulo$t$, $t$Por que relatar métricas por rótulo (PER, ORG, LOC, DATA) além da média geral?$t$,
     $o$["Porque a média geral não pode ser calculada.", "Porque todos os rótulos sempre têm o mesmo desempenho.", "Porque o spaCy não calcula métricas gerais.", "Porque um bom desempenho médio pode esconder um rótulo com desempenho ruim, como datas ou organizações do domínio."]$o$, 3,
     $t$Rótulos frequentes dominam a média; o detalhamento mostra onde o extrator precisa melhorar.$t$,
     $t$Correto! Rótulos frequentes dominam a média; o detalhamento mostra onde o extrator precisa melhorar.$t$,
     $t$Resposta correta: Porque um bom desempenho médio pode esconder um rótulo com desempenho ruim, como datas ou organizações do domínio. Rótulos frequentes dominam a média; o detalhamento mostra onde o extrator precisa melhorar.$t$),
    (28, $t$gold$t$, $t$O que é uma anotação de referência (gold standard)?$t$,
     $o$["Um conjunto de textos anotado manualmente, com critérios definidos, usado para comparar com as previsões.", "A saída do modelo mais caro disponível.", "A lista das entidades mais frequentes.", "Um texto sem pontuação."]$o$, 0,
     $t$A referência é feita por pessoas seguindo um guia; sem ela não há como medir acertos e erros.$t$,
     $t$Correto! A referência é feita por pessoas seguindo um guia; sem ela não há como medir acertos e erros.$t$,
     $t$Resposta correta: Um conjunto de textos anotado manualmente, com critérios definidos, usado para comparar com as previsões. A referência é feita por pessoas seguindo um guia; sem ela não há como medir acertos e erros.$t$),
    (29, $t$guia-anotacao$t$, $t$Duas pessoas anotaram o mesmo texto: uma marcou “Ministério da Saúde” e a outra apenas “Ministério”. O que isso indica?$t$,
     $o$["Que o texto deve ser descartado.", "Que é preciso um guia de anotação com critérios de limite e medir a concordância entre anotadores.", "Que o modelo está errado.", "Que a entidade não existe."]$o$, 1,
     $t$Divergências entre anotadores mostram critérios pouco claros; um guia e a medida de concordância tornam a referência confiável.$t$,
     $t$Correto! Divergências entre anotadores mostram critérios pouco claros; um guia e a medida de concordância tornam a referência confiável.$t$,
     $t$Resposta correta: Que é preciso um guia de anotação com critérios de limite e medir a concordância entre anotadores. Divergências entre anotadores mostram critérios pouco claros; um guia e a medida de concordância tornam a referência confiável.$t$),
    (30, $t$dominio$t$, $t$Um modelo treinado com textos da Wikipédia é aplicado a boletins epidemiológicos. Que efeito é esperado?$t$,
     $o$["Desempenho idêntico, pois o idioma é o mesmo.", "O modelo aprende sozinho os novos termos durante o uso.", "Queda de desempenho em termos e estilos específicos do domínio, o que exige avaliação nesse tipo de texto.", "O modelo passa a marcar todas as palavras como entidades."]$o$, 2,
     $t$Mudança de domínio reduz o desempenho; um modelo pré-treinado não aprende durante o uso.$t$,
     $t$Correto! Mudança de domínio reduz o desempenho; um modelo pré-treinado não aprende durante o uso.$t$,
     $t$Resposta correta: Queda de desempenho em termos e estilos específicos do domínio, o que exige avaliação nesse tipo de texto. Mudança de domínio reduz o desempenho; um modelo pré-treinado não aprende durante o uso.$t$),
    (31, $t$saida-versao$t$, $t$Por que não se deve copiar como “saída esperada” a lista de entidades de um exemplo sem executar o código?$t$,
     $o$["Porque o spaCy gera saídas aleatórias a cada execução.", "Porque entidades só podem ser vistas em gráficos.", "Porque o Python não imprime listas.", "Porque a saída depende da versão do modelo e pode mudar entre versões; é preciso executar e conferir."]$o$, 3,
     $t$Para a mesma versão do modelo a previsão se repete, mas versões diferentes podem prever entidades diferentes.$t$,
     $t$Correto! Para a mesma versão do modelo a previsão se repete, mas versões diferentes podem prever entidades diferentes.$t$,
     $t$Resposta correta: Porque a saída depende da versão do modelo e pode mudar entre versões; é preciso executar e conferir. Para a mesma versão do modelo a previsão se repete, mas versões diferentes podem prever entidades diferentes.$t$),
    (32, $t$heuristica-maiuscula$t$, $t$Uma heurística marca como entidade toda sequência de palavras iniciadas por letra maiúscula. Qual é um erro típico dela?$t$,
     $o$["Marcar a primeira palavra de frases, como “Segundo” ou “Hoje”, como entidade.", "Deixar de marcar palavras em maiúsculas.", "Marcar números como pessoas.", "Não funcionar em textos curtos."]$o$, 0,
     $t$Toda frase começa com maiúscula, então a heurística gera falsos positivos; ela também não diz qual é a categoria.$t$,
     $t$Correto! Toda frase começa com maiúscula, então a heurística gera falsos positivos; ela também não diz qual é a categoria.$t$,
     $t$Resposta correta: Marcar a primeira palavra de frases, como “Segundo” ou “Hoje”, como entidade. Toda frase começa com maiúscula, então a heurística gera falsos positivos; ela também não diz qual é a categoria.$t$),
    (33, $t$minusculas$t$, $t$Por que converter todo o texto para minúsculas antes do NER costuma prejudicar o resultado?$t$,
     $o$["Porque o spaCy não aceita textos em minúsculas.", "Porque a capitalização é uma pista importante para identificar nomes próprios.", "Porque as datas deixam de existir.", "Porque aumenta o número de stopwords."]$o$, 1,
     $t$Diferente de outras tarefas, no NER a maiúscula carrega informação; normalize só depois da extração, se necessário.$t$,
     $t$Correto! Diferente de outras tarefas, no NER a maiúscula carrega informação; normalize só depois da extração, se necessário.$t$,
     $t$Resposta correta: Porque a capitalização é uma pista importante para identificar nomes próprios. Diferente de outras tarefas, no NER a maiúscula carrega informação; normalize só depois da extração, se necessário.$t$),
    (34, $t$lgpd$t$, $t$Ao extrair pessoas (PER) de postagens em redes sociais sobre COVID-19, qual prática é adequada?$t$,
     $o$["Publicar a lista completa de nomes para dar transparência.", "Cruzar os nomes com outras bases para enriquecer os perfis.", "Minimizar e proteger os dados pessoais, publicando resultados agregados ou anonimizados, conforme a LGPD.", "Ignorar a privacidade, pois as postagens são públicas."]$o$, 2,
     $t$Dados públicos continuam sendo dados pessoais; a LGPD exige finalidade, necessidade e segurança no tratamento.$t$,
     $t$Correto! Dados públicos continuam sendo dados pessoais; a LGPD exige finalidade, necessidade e segurança no tratamento.$t$,
     $t$Resposta correta: Minimizar e proteger os dados pessoais, publicando resultados agregados ou anonimizados, conforme a LGPD. Dados públicos continuam sendo dados pessoais; a LGPD exige finalidade, necessidade e segurança no tratamento.$t$),
    (35, $t$pergunta-ner$t$, $t$Qual pergunta de pesquisa é adequada para NER?$t$,
     $o$["Quais grupos de assuntos aparecem no corpus?", "O texto expressa opinião positiva?", "Quais são as palavras mais frequentes?", "Quais instituições e locais são mais citados em comunicados sobre vacinação entre 2021 e 2022?"]$o$, 3,
     $t$NER extrai quem, onde e quando; assuntos são modelagem de tópicos, opinião é análise de sentimentos e frequência de palavras é contagem de termos.$t$,
     $t$Correto! NER extrai quem, onde e quando; assuntos são modelagem de tópicos, opinião é análise de sentimentos e frequência de palavras é contagem de termos.$t$,
     $t$Resposta correta: Quais instituições e locais são mais citados em comunicados sobre vacinação entre 2021 e 2022?. NER extrai quem, onde e quando; assuntos são modelagem de tópicos, opinião é análise de sentimentos e frequência de palavras é contagem de termos.$t$),
    (36, $t$contagem-entidades$t$, $t$As entidades mais citadas em um corpus foram “Ministério da Saúde” e “Anvisa”. Qual conclusão é adequada?$t$,
     $o$["No corpus coletado, essas organizações aparecem com mais frequência; a contagem depende das fontes escolhidas e dos erros do extrator.", "Essas organizações foram as mais eficientes durante a pandemia.", "A população confiava mais nessas instituições.", "Outras instituições não participaram da resposta à pandemia."]$o$, 0,
     $t$Frequência de menções descreve o corpus; não mede eficiência, confiança ou participação.$t$,
     $t$Correto! Frequência de menções descreve o corpus; não mede eficiência, confiança ou participação.$t$,
     $t$Resposta correta: No corpus coletado, essas organizações aparecem com mais frequência; a contagem depende das fontes escolhidas e dos erros do extrator. Frequência de menções descreve o corpus; não mede eficiência, confiança ou participação.$t$),
    (37, $t$variantes$t$, $t$“OMS”, “Organização Mundial da Saúde” e “WHO” aparecem como entidades distintas. Qual etapa ajuda a contá-las corretamente?$t$,
     $o$["Remover todas as siglas do texto.", "Normalizar as variantes para uma mesma entidade, com uma tabela de equivalências documentada.", "Aumentar o número de tópicos.", "Converter tudo para minúsculas e contar novamente."]$o$, 1,
     $t$A normalização (ou vinculação de entidades) junta formas diferentes de citar a mesma entidade.$t$,
     $t$Correto! A normalização (ou vinculação de entidades) junta formas diferentes de citar a mesma entidade.$t$,
     $t$Resposta correta: Normalizar as variantes para uma mesma entidade, com uma tabela de equivalências documentada. A normalização (ou vinculação de entidades) junta formas diferentes de citar a mesma entidade.$t$),
    (38, $t$misc$t$, $t$No pt_core_news_sm, um nome como “CoronaVac” pode receber o rótulo MISC. O que esse rótulo indica?$t$,
     $o$["Que a entidade é uma pessoa.", "Que houve erro de execução.", "Uma categoria de entidades diversas, como produtos e eventos, que não se encaixam em pessoa, organização ou local.", "Que a palavra é uma stopword."]$o$, 2,
     $t$MISC agrupa entidades diversas (miscellaneous), como eventos, nacionalidades, produtos e obras.$t$,
     $t$Correto! MISC agrupa entidades diversas (miscellaneous), como eventos, nacionalidades, produtos e obras.$t$,
     $t$Resposta correta: Uma categoria de entidades diversas, como produtos e eventos, que não se encaixam em pessoa, organização ou local. MISC agrupa entidades diversas (miscellaneous), como eventos, nacionalidades, produtos e obras.$t$),
    (39, $t$erro-anvisa$t$, $t$Ao rodar o modelo, “Anvisa” recebeu o rótulo MISC, mas a referência diz ORG. Qual é a atitude mais adequada?$t$,
     $o$["Concluir que a Anvisa não é uma organização.", "Remover a frase do corpus.", "Trocar o rótulo de todas as entidades para ORG.", "Registrar o erro, verificar se ele se repete em outros textos e, se for recorrente, adicionar regras de domínio ou testar outro modelo, reavaliando depois."]$o$, 3,
     $t$Erros recorrentes indicam limitação de domínio; corrija com regras ou outro modelo e meça de novo, sem alterar a referência.$t$,
     $t$Correto! Erros recorrentes indicam limitação de domínio; corrija com regras ou outro modelo e meça de novo, sem alterar a referência.$t$,
     $t$Resposta correta: Registrar o erro, verificar se ele se repete em outros textos e, se for recorrente, adicionar regras de domínio ou testar outro modelo, reavaliando depois. Erros recorrentes indicam limitação de domínio; corrija com regras ou outro modelo e meça de novo, sem alterar a referência.$t$),
    (40, $t$nao-entidade$t$, $t$Qual destes trechos NÃO é uma entidade nomeada no sentido usual do NER?$t$,
     $o$["“vacina” (substantivo comum)", "“Instituto Butantan”", "“Brasília”", "“Anvisa”"]$o$, 0,
     $t$“vacina” é um substantivo comum; os demais nomeiam uma instituição, uma cidade e uma agência específicas.$t$,
     $t$Correto! “vacina” é um substantivo comum; os demais nomeiam uma instituição, uma cidade e uma agência específicas.$t$,
     $t$Resposta correta: “vacina” (substantivo comum). “vacina” é um substantivo comum; os demais nomeiam uma instituição, uma cidade e uma agência específicas.$t$)
)
INSERT INTO questions (quiz_id, question_slug, order_index, statement, options_json, correct_option, explanation, feedback_correct, feedback_incorrect)
SELECT qz.id, s.question_slug, s.order_index, s.statement, s.options_json, s.correct_option,
       s.explanation, s.feedback_correct, s.feedback_incorrect
FROM question_seed s
JOIN quizzes qz ON qz.slug = $t$entidades-nomeadas-final$t$
ON CONFLICT (quiz_id, question_slug) DO UPDATE SET
    statement = EXCLUDED.statement,
    options_json = EXCLUDED.options_json,
    correct_option = EXCLUDED.correct_option,
    explanation = EXCLUDED.explanation,
    feedback_correct = EXCLUDED.feedback_correct,
    feedback_incorrect = EXCLUDED.feedback_incorrect;
