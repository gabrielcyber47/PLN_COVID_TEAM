-- Módulo 7: Modelagem de Tópicos
-- Responsável pelo conteúdo: Ryan Ramos
-- Migração aditiva: cria a aula, as etapas, a avaliação final e o banco de 40 questões do módulo.
-- Usa ON CONFLICT para poder ser reaplicada sem duplicar registros.

INSERT INTO lessons (module_id, order_index, slug, title, objectives, concept_md, algorithm_md, covid_example_md, interpretation_md, references_md, published)
SELECT m.id, 1, $t$modelagem-topicos-lda$t$, $t$Modelagem de tópicos com LDA$t$,
       $t$Explicar o que são tópicos latentes; preparar um corpus para o LDA; ajustar o modelo no scikit-learn e comparar parâmetros; ler as distribuições tópico–palavra e documento–tópico; reconhecer os limites de interpretação e relatar os resultados de forma reprodutível.$t$,
       $t$Modelagem de tópicos é uma família de métodos não supervisionados que procura padrões de coocorrência de palavras em uma coleção de documentos. No LDA, um tópico é uma distribuição de probabilidade sobre o vocabulário, e cada documento é uma mistura de tópicos em proporções que somam 1. Os tópicos são “latentes” porque não são observados nem rotulados: o algoritmo estima grupos de palavras e uma pessoa decide se esses grupos têm um significado útil para a pergunta de pesquisa.$t$,
       $t$O LDA (Latent Dirichlet Allocation; Blei, Ng e Jordan, 2003) supõe um processo gerador: para cada documento, sorteia-se uma proporção de tópicos (priori de Dirichlet com parâmetro alfa); para cada palavra, sorteia-se um tópico dessa proporção e depois uma palavra da distribuição daquele tópico (priori de Dirichlet com parâmetro eta). O ajuste faz o caminho inverso: a partir das contagens observadas, estima as distribuições tópico–palavra e documento–tópico. No scikit-learn, a classe LatentDirichletAllocation usa inferência variacional; os parâmetros principais são n_components (número de tópicos), doc_topic_prior (alfa), topic_word_prior (eta), max_iter, learning_method e random_state. Fluxo: preparar o corpus → gerar a matriz documento–termo de contagens → ajustar o LDA com alguns valores de k → ler termos e documentos representativos → nomear e validar os tópicos → relatar parâmetros e limitações.$t$,
       $t$Em notícias e comunicados sobre a pandemia, um tópico pode reunir termos como “vacinação”, “dose”, “reforço” e “idosos”, enquanto outro concentra “leitos”, “uti”, “hospitais” e “ocupação”. Um boletim sobre a campanha de reforço que também comenta internações pode ser descrito como, por exemplo, 70% do primeiro tópico e 30% do segundo. Os rótulos “vacinação” e “capacidade hospitalar” são interpretação humana dos termos mais prováveis: o modelo fornece apenas números.$t$,
       $t$Os resultados dependem do corpus, do pré-processamento, do número de tópicos, dos priors e da semente aleatória. Com poucos documentos, os tópicos são instáveis e apenas ilustrativos. Um tópico descreve padrões de palavras no material coletado: não prova que um assunto foi importante para a sociedade nem mede comportamento da população. Antes de relatar, leia documentos representativos de cada tópico, compare execuções com sementes diferentes e registre todas as decisões.$t$,
       $t$Blei, D. M.; Ng, A. Y.; Jordan, M. I. (2003). Latent Dirichlet Allocation. Journal of Machine Learning Research, 3, 993–1022.
Blei, D. M. (2012). Probabilistic Topic Models. Communications of the ACM, 55(4), 77–84.
Chang, J. et al. (2009). Reading Tea Leaves: How Humans Interpret Topic Models. NeurIPS.
Hoffman, M.; Blei, D.; Bach, F. (2010). Online Learning for Latent Dirichlet Allocation. NeurIPS.
Documentação do scikit-learn: sklearn.decomposition.LatentDirichletAllocation e sklearn.feature_extraction.text.CountVectorizer.$t$, TRUE
FROM modules m WHERE m.slug = $t$modelagem-topicos$t$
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
    (1, $t$Etapa 1 — Tópicos latentes: a ideia central$t$,
     $t$Imagine 2.000 notícias sobre COVID-19 sem nenhum rótulo. Ler tudo é caro; a modelagem de tópicos sugere grupos de palavras que costumam aparecer juntas e indica quanto de cada grupo há em cada documento.

Três ideias sustentam o LDA:
1. Um tópico é uma distribuição sobre todas as palavras do vocabulário: algumas recebem probabilidade alta, a maioria recebe probabilidade baixa.
2. Cada documento é uma mistura de tópicos (pertença mista). Um boletim pode falar de vacinação e de internações ao mesmo tempo. Isso difere de um agrupamento rígido, como o k-means, que coloca cada documento em um único grupo.
3. O método é não supervisionado: não há rótulos de assunto no treino. Os nomes dos tópicos são dados depois, por uma pessoa, a partir dos termos e dos documentos.$t$,
     $py$$py$,
     $t$Atividade 1 (conceitual). Leia as manchetes: (a) “Campanha de vacinação aplica segunda dose em postos de saúde”; (b) “Hospitais abrem novos leitos de UTI para pacientes com covid”; (c) “Dose de reforço reduz internações de idosos, aponta boletim”. Proponha manualmente dois tópicos com quatro palavras cada e atribua a cada manchete uma proporção aproximada de cada tópico (somando 100%). Resultado esperado: (a) e (b) ficam quase inteiras em um tópico cada; (c) mistura os dois, mostrando por que o LDA trabalha com proporções e não com um único rótulo por documento.$t$),
    (2, $t$Etapa 2 — Preparação do corpus$t$,
     $t$O LDA trabalha sobre uma matriz documento–termo de contagens: cada linha é um documento, cada coluna uma palavra do vocabulário e cada célula o número de ocorrências. O modelo gerador do LDA é definido sobre contagens, por isso usamos CountVectorizer, e não TF-IDF.

Decisões que alteram os tópicos e devem ser documentadas:
• Minúsculas e padrão de token (o CountVectorizer já converte para minúsculas por padrão).
• Stopwords: use uma lista revisada para o domínio. Um termo como “covid”, presente em quase todos os documentos, tende a aparecer em todos os tópicos e pode ser tratado como stopword de domínio.
• min_df descarta termos raros (por exemplo, presentes em menos de 2 documentos); max_df descarta termos onipresentes (por exemplo, presentes em mais de 90% dos documentos).
• Variantes como “covid-19”, “covid” e “coronavírus” dividem a evidência de um mesmo conceito entre colunas diferentes; decida se devem ser unificadas.
• Textos muito curtos oferecem pouca coocorrência; em corpus de postagens curtas, os tópicos ficam mais instáveis.

O corpus do exemplo tem 9 frases escritas para a aula no estilo de manchetes. Ele é pequeno de propósito, para que você consiga conferir tudo à mão; em pesquisa real, use centenas ou milhares de documentos com fonte e data registradas.$t$,
     $py$documentos = [
    "Ministério da Saúde amplia vacinação com dose de reforço para idosos",
    "Campanha de vacinação aplica segunda dose em postos de saúde",
    "Dose de reforço reduz internações de idosos, aponta boletim",
    "Ocupação de leitos de UTI cresce e hospitais adiam cirurgias",
    "Hospitais abrem novos leitos de UTI para pacientes com covid",
    "Falta de leitos pressiona hospitais durante nova onda de covid",
    "Escolas retomam aulas presenciais com uso de máscara",
    "Secretaria de Educação define protocolo para retorno das aulas",
    "Professores e alunos voltam às escolas com ensino híbrido",
]

stopwords_pt = [
    "a", "o", "as", "os", "de", "da", "do", "das", "dos", "e", "em", "no", "na",
    "com", "para", "por", "um", "uma", "às", "ao", "aos", "durante", "covid",
]

from sklearn.feature_extraction.text import CountVectorizer

vetorizador = CountVectorizer(stop_words=stopwords_pt)
matriz = vetorizador.fit_transform(documentos)

print("Documentos x termos:", matriz.shape)
print("Vocabulário:", list(vetorizador.get_feature_names_out()))
print("Contagens do 1º documento:")
for termo, contagem in zip(vetorizador.get_feature_names_out(), matriz.toarray()[0]):
    if contagem > 0:
        print(f"  {termo}: {contagem}")$py$,
     $t$Atividade 2 (preparação). Execute o código e anote o tamanho da matriz. Depois: (1) retire “covid” da lista de stopwords e veja o termo entrar no vocabulário; (2) recoloque-o e use min_df=2 no CountVectorizer. Resultado esperado: com min_df=2 o vocabulário encolhe e só ficam termos presentes em pelo menos dois documentos (como “dose”, “leitos”, “uti”, “escolas” e “aulas”). Escreva uma frase explicando por que essa filtragem é útil em corpus grandes e arriscada em corpus tão pequeno quanto este.$t$),
    (3, $t$Etapa 3 — Ajustando o LDA no scikit-learn$t$,
     $t$Depois da matriz, o ajuste tem três passos: criar o modelo com o número de tópicos (n_components), chamar fit e ler os resultados.

• lda.components_ tem uma linha por tópico e uma coluna por termo. Os valores são pseudocontagens; dividindo cada linha pela sua soma obtém-se a distribuição de palavras do tópico.
• Para listar os termos principais de um tópico, ordenamos a linha do maior para o menor peso: linha.argsort()[::-1][:5] devolve os índices das 5 palavras de maior peso.
• random_state fixa a semente: com os mesmos dados, parâmetros e versão das bibliotecas, a execução se repete. Sem isso, cada execução pode gerar tópicos diferentes.
• A numeração dos tópicos (tópico 1, 2, 3) é arbitrária: compare tópicos pelo conteúdo, não pelo número.

Não copie a saída de outra pessoa como “resposta certa”: execute o código. Com 9 frases, o modelo pode separar bem os assuntos ou misturá-los, conforme a semente — e isso faz parte do que estamos estudando.$t$,
     $py$documentos = [
    "Ministério da Saúde amplia vacinação com dose de reforço para idosos",
    "Campanha de vacinação aplica segunda dose em postos de saúde",
    "Dose de reforço reduz internações de idosos, aponta boletim",
    "Ocupação de leitos de UTI cresce e hospitais adiam cirurgias",
    "Hospitais abrem novos leitos de UTI para pacientes com covid",
    "Falta de leitos pressiona hospitais durante nova onda de covid",
    "Escolas retomam aulas presenciais com uso de máscara",
    "Secretaria de Educação define protocolo para retorno das aulas",
    "Professores e alunos voltam às escolas com ensino híbrido",
]

stopwords_pt = [
    "a", "o", "as", "os", "de", "da", "do", "das", "dos", "e", "em", "no", "na",
    "com", "para", "por", "um", "uma", "às", "ao", "aos", "durante", "covid",
]

from sklearn.feature_extraction.text import CountVectorizer
from sklearn.decomposition import LatentDirichletAllocation

vetorizador = CountVectorizer(stop_words=stopwords_pt)
matriz = vetorizador.fit_transform(documentos)
termos = vetorizador.get_feature_names_out()

lda = LatentDirichletAllocation(n_components=3, random_state=42)
lda.fit(matriz)

for numero, pesos in enumerate(lda.components_, start=1):
    principais = pesos.argsort()[::-1][:5]
    probabilidades = pesos / pesos.sum()
    descricao = ", ".join(f"{termos[i]} ({probabilidades[i]:.2f})" for i in principais)
    print(f"Tópico {numero}: {descricao}")$py$,
     $t$Atividade 3 (ajuste e estabilidade). Execute com random_state=42 e anote as 5 palavras de cada tópico, dando um rótulo provisório a cada um. Depois repita com random_state=0 e random_state=7. Monte uma tabela semente × tópico. Resultado esperado: a ordem dos tópicos muda entre execuções e, em algumas sementes, assuntos aparecem misturados; registre quais grupos de palavras se repetem (esses são os mais confiáveis) e quais aparecem só em uma execução.$t$),
    (4, $t$Etapa 4 — Escolha de parâmetros$t$,
     $t$Não existe um número “certo” de tópicos. Escolhe-se k comparando alternativas:
• Perplexidade em documentos separados do treino: quanto menor, maior a probabilidade que o modelo atribui a textos que não viu. É útil para comparar modelos, mas Chang et al. (2009) mostraram que melhor perplexidade nem sempre corresponde a tópicos mais interpretáveis para pessoas.
• Coerência: mede se as palavras principais de um tópico tendem a ocorrer juntas nos documentos; costuma acompanhar melhor a interpretabilidade. (Não está no scikit-learn; bibliotecas como gensim a implementam.)
• Leitura humana: os tópicos são distintos? Dá para nomeá-los? Há tópicos repetidos ou de lixo?

Efeitos típicos: k pequeno demais funde assuntos diferentes em tópicos amplos; k grande demais fragmenta assuntos e cria tópicos repetidos ou sustentados por poucos documentos. O valor padrão do scikit-learn é n_components=10, o que raramente é adequado sem teste.

Outros parâmetros:
• doc_topic_prior (alfa): valores menores fazem cada documento concentrar-se em poucos tópicos. Se não informado, o scikit-learn usa 1/n_components.
• topic_word_prior (eta): valores menores fazem cada tópico concentrar-se em poucas palavras. Padrão: 1/n_components.
• max_iter: número máximo de passagens sobre os dados (padrão 10); aumente se os tópicos ainda mudarem muito.
• learning_method: "batch" (padrão) usa todos os dados a cada iteração; "online" atualiza em minilotes, útil para corpus muito grandes.$t$,
     $py$documentos = [
    "Ministério da Saúde amplia vacinação com dose de reforço para idosos",
    "Campanha de vacinação aplica segunda dose em postos de saúde",
    "Dose de reforço reduz internações de idosos, aponta boletim",
    "Ocupação de leitos de UTI cresce e hospitais adiam cirurgias",
    "Hospitais abrem novos leitos de UTI para pacientes com covid",
    "Falta de leitos pressiona hospitais durante nova onda de covid",
    "Escolas retomam aulas presenciais com uso de máscara",
    "Secretaria de Educação define protocolo para retorno das aulas",
    "Professores e alunos voltam às escolas com ensino híbrido",
]

stopwords_pt = [
    "a", "o", "as", "os", "de", "da", "do", "das", "dos", "e", "em", "no", "na",
    "com", "para", "por", "um", "uma", "às", "ao", "aos", "durante", "covid",
]

from sklearn.feature_extraction.text import CountVectorizer
from sklearn.decomposition import LatentDirichletAllocation
from sklearn.model_selection import train_test_split

treino, teste = train_test_split(documentos, test_size=3, random_state=1)

vetorizador = CountVectorizer(stop_words=stopwords_pt)
matriz_treino = vetorizador.fit_transform(treino)
matriz_teste = vetorizador.transform(teste)  # termos novos do teste são ignorados

for k in (2, 3, 4):
    lda = LatentDirichletAllocation(n_components=k, random_state=42)
    lda.fit(matriz_treino)
    print(f"k={k}: perplexidade no teste = {lda.perplexity(matriz_teste):.1f}")

# Com 6 documentos de treino e 3 de teste, esses números são só ilustrativos:
# em um corpus real, repita a comparação com mais dados e várias sementes.$py$,
     $t$Atividade 4 (escolha de k). Rode o código e anote a perplexidade para k = 2, 3 e 4. Em seguida, para cada k, rode o exemplo da Etapa 3 e leia os termos. Escreva um parágrafo escolhendo um k e justificando com a métrica e com a leitura dos tópicos. Resultado esperado: uma justificativa que combine os dois critérios e reconheça que, com tão poucos documentos, a perplexidade é instável (mude o random_state do train_test_split e observe).$t$),
    (5, $t$Etapa 5 — Lendo termos e proporções$t$,
     $t$Um modelo ajustado produz duas leituras complementares:
• Tópico → palavras (components_ normalizado). Se “dose” tem probabilidade 0,08 no tópico 2, ela é uma das palavras que o modelo associa a esse tópico. Isso não significa que 8% dos documentos contêm “dose”.
• Documento → tópicos (lda.transform). Cada linha é a distribuição de tópicos de um documento e soma 1. Proporções [0,62; 0,30; 0,08] dizem que, segundo o modelo, o documento está associado principalmente ao primeiro tópico, com participação relevante do segundo.

Roteiro de leitura:
1. Liste as palavras principais de cada tópico.
2. Para cada tópico, leia os documentos com maior proporção dele.
3. Dê um rótulo provisório e confira se os documentos o confirmam.
4. Marque tópicos “de lixo” (dominados por palavras genéricas como “ainda”, “sobre”, “pode”): costumam indicar stopwords insuficientes.
5. Lembre que uma palavra pode ter peso alto em mais de um tópico, pois cada tópico é uma distribuição sobre todo o vocabulário.
6. Confira o valor da proporção, não só a posição: se a maior proporção de um tópico em todos os documentos for baixa (por exemplo, 0,05), o tópico não domina nenhum texto e o “documento mais representativo” foi escolhido entre valores pequenos. Trate esse tópico como fraco.$t$,
     $py$documentos = [
    "Ministério da Saúde amplia vacinação com dose de reforço para idosos",
    "Campanha de vacinação aplica segunda dose em postos de saúde",
    "Dose de reforço reduz internações de idosos, aponta boletim",
    "Ocupação de leitos de UTI cresce e hospitais adiam cirurgias",
    "Hospitais abrem novos leitos de UTI para pacientes com covid",
    "Falta de leitos pressiona hospitais durante nova onda de covid",
    "Escolas retomam aulas presenciais com uso de máscara",
    "Secretaria de Educação define protocolo para retorno das aulas",
    "Professores e alunos voltam às escolas com ensino híbrido",
]

stopwords_pt = [
    "a", "o", "as", "os", "de", "da", "do", "das", "dos", "e", "em", "no", "na",
    "com", "para", "por", "um", "uma", "às", "ao", "aos", "durante", "covid",
]

from sklearn.feature_extraction.text import CountVectorizer
from sklearn.decomposition import LatentDirichletAllocation

vetorizador = CountVectorizer(stop_words=stopwords_pt)
matriz = vetorizador.fit_transform(documentos)

lda = LatentDirichletAllocation(n_components=3, random_state=42)
proporcoes = lda.fit_transform(matriz)  # uma linha por documento

for texto, linha in zip(documentos, proporcoes):
    valores = "  ".join(f"T{t + 1}={p:.2f}" for t, p in enumerate(linha))
    print(f"{valores}  |  {texto}")

print()
for t in range(lda.n_components):
    indice = proporcoes[:, t].argmax()
    print(f"Documento mais representativo do tópico {t + 1}: {documentos[indice]}")$py$,
     $t$Atividade 5 (interpretação). Execute com random_state=42 e depois com random_state=0. Para cada tópico, leia o documento mais representativo, anote a proporção dele e confirme ou corrija o rótulo provisório da Atividade 3. Verifique se algum tópico não domina nenhum documento e se algum tópico reúne documentos de assuntos diferentes. Resultado esperado: rótulos revisados com base nos documentos; tópicos fracos ou mistos marcados como tal, em vez de receberem um rótulo forçado; e uma frase comparando as duas sementes.$t$),
    (6, $t$Etapa 6 — Limites de interpretação e relato$t$,
     $t$Cuidados ao interpretar tópicos:
• Instabilidade: sementes, pré-processamento e k mudam os resultados. Relate só o que se repete.
• Saco de palavras: o LDA ignora a ordem. “Especialistas recomendam a vacina” e “especialistas não recomendam a vacina” ficam muito parecidos, sobretudo se “não” for removido como stopword. Tópicos não medem opinião nem sentimento.
• Representatividade: tópicos descrevem o corpus coletado. Um corpus só de comunicados oficiais reflete a pauta e a linguagem dessas fontes, não o debate em redes sociais ou na população.
• Causalidade: o aumento da proporção de um tópico em 2020 não prova mudança de comportamento nem diz o que causou essa variação.
• Subjetividade dos rótulos: os nomes são interpretação humana; mostre os termos e exemplos para que o leitor possa discordar.

Para que outra pessoa reproduza o trabalho, registre: fonte e período do corpus, pré-processamento (stopwords, min_df, max_df), número de tópicos, priors, max_iter, semente, versão das bibliotecas, termos principais e documentos de exemplo.$t$,
     $py$$py$,
     $t$Atividade 6 (síntese). Escreva um mini-relatório (até 12 linhas) sobre o modelo que você escolheu, contendo: corpus usado e suas limitações; pré-processamento; k, sementes testadas e versão do scikit-learn; rótulo de cada tópico com os 5 termos principais e 1 documento de exemplo; duas limitações da análise. Resultado esperado: um relato que alguém consiga reproduzir e que não afirme causalidade nem representatividade além do corpus analisado.$t$)
)
INSERT INTO lesson_sections (lesson_id, order_index, title, content_md, python_code, exercise_md)
SELECT l.id, s.order_index, s.title, s.content_md, s.python_code, s.exercise_md
FROM section_seed s
JOIN lessons l ON l.slug = $t$modelagem-topicos-lda$t$
JOIN modules m ON m.id = l.module_id AND m.slug = $t$modelagem-topicos$t$
ON CONFLICT (lesson_id, order_index) DO UPDATE SET
    title = EXCLUDED.title,
    content_md = EXCLUDED.content_md,
    python_code = EXCLUDED.python_code,
    exercise_md = EXCLUDED.exercise_md;

INSERT INTO quizzes (module_id, lesson_id, slug, title, min_score, xp_reward)
SELECT l.module_id, l.id, $t$modelagem-topicos-final$t$, $t$Quiz final: modelagem de tópicos$t$, 70, 50
FROM lessons l JOIN modules m ON m.id = l.module_id
WHERE l.slug = $t$modelagem-topicos-lda$t$ AND m.slug = $t$modelagem-topicos$t$
ON CONFLICT (slug) DO UPDATE SET lesson_id = EXCLUDED.lesson_id, title = EXCLUDED.title,
    min_score = EXCLUDED.min_score, xp_reward = EXCLUDED.xp_reward;

WITH question_seed(order_index, question_slug, statement, options_json, correct_option, explanation, feedback_correct, feedback_incorrect) AS (
    VALUES
    (1, $t$topico-definicao$t$, $t$No LDA, o que é um tópico?$t$,
     $o$["Uma lista de documentos sobre o mesmo assunto, definida antes do treino.", "Uma distribuição de probabilidade sobre as palavras do vocabulário.", "Uma categoria rotulada manualmente pelo pesquisador antes do ajuste.", "A palavra mais frequente do corpus."]$o$, 1,
     $t$No LDA, cada tópico é uma distribuição sobre o vocabulário; o nome do tópico é dado depois, por interpretação humana.$t$,
     $t$Correto! No LDA, cada tópico é uma distribuição sobre o vocabulário; o nome do tópico é dado depois, por interpretação humana.$t$,
     $t$Resposta correta: Uma distribuição de probabilidade sobre as palavras do vocabulário. No LDA, cada tópico é uma distribuição sobre o vocabulário; o nome do tópico é dado depois, por interpretação humana.$t$),
    (2, $t$latente$t$, $t$Por que os tópicos do LDA são chamados de “latentes”?$t$,
     $o$["Porque aparecem apenas no final dos documentos.", "Porque são definidos por um dicionário externo de assuntos.", "Porque não são observados diretamente: o modelo os infere a partir da coocorrência de palavras.", "Porque só existem em textos com mais de mil palavras."]$o$, 2,
     $t$“Latente” significa oculto: os tópicos não estão anotados nos dados e são estimados a partir de padrões de palavras.$t$,
     $t$Correto! “Latente” significa oculto: os tópicos não estão anotados nos dados e são estimados a partir de padrões de palavras.$t$,
     $t$Resposta correta: Porque não são observados diretamente: o modelo os infere a partir da coocorrência de palavras. “Latente” significa oculto: os tópicos não estão anotados nos dados e são estimados a partir de padrões de palavras.$t$),
    (3, $t$nao-supervisionado$t$, $t$Qual afirmação descreve o tipo de aprendizado do LDA?$t$,
     $o$["Não supervisionado: não exige documentos rotulados com o assunto.", "Supervisionado: precisa de um rótulo de tópico para cada documento.", "Por reforço: aprende com recompensas dadas pelo usuário.", "Semissupervisionado: exige ao menos metade dos documentos rotulados."]$o$, 0,
     $t$O LDA recebe apenas as contagens de palavras; nenhum rótulo de assunto é usado no ajuste.$t$,
     $t$Correto! O LDA recebe apenas as contagens de palavras; nenhum rótulo de assunto é usado no ajuste.$t$,
     $t$Resposta correta: Não supervisionado: não exige documentos rotulados com o assunto. O LDA recebe apenas as contagens de palavras; nenhum rótulo de assunto é usado no ajuste.$t$),
    (4, $t$mistura$t$, $t$Como o LDA representa um documento?$t$,
     $o$["Como pertencente a exatamente um tópico.", "Como uma sequência ordenada de tópicos, um por frase.", "Como a média dos vetores de embeddings das suas palavras.", "Como uma mistura de tópicos, com proporções que somam 1."]$o$, 3,
     $t$Cada documento recebe uma distribuição sobre os tópicos (pertença mista), o que permite que um texto trate de vários assuntos.$t$,
     $t$Correto! Cada documento recebe uma distribuição sobre os tópicos (pertença mista), o que permite que um texto trate de vários assuntos.$t$,
     $t$Resposta correta: Como uma mistura de tópicos, com proporções que somam 1. Cada documento recebe uma distribuição sobre os tópicos (pertença mista), o que permite que um texto trate de vários assuntos.$t$),
    (5, $t$kmeans-diferenca$t$, $t$Qual é a diferença entre o LDA e um agrupamento rígido, como o k-means aplicado a documentos?$t$,
     $o$["O k-means permite que um documento pertença parcialmente a vários grupos; o LDA não.", "O LDA atribui proporções de vários tópicos a cada documento; o agrupamento rígido coloca cada documento em um único grupo.", "Os dois produzem o mesmo resultado quando o número de grupos é igual.", "O LDA só funciona com dados numéricos de sensores."]$o$, 1,
     $t$No agrupamento rígido cada documento vai para um grupo; no LDA ele é uma mistura de tópicos.$t$,
     $t$Correto! No agrupamento rígido cada documento vai para um grupo; no LDA ele é uma mistura de tópicos.$t$,
     $t$Resposta correta: O LDA atribui proporções de vários tópicos a cada documento; o agrupamento rígido coloca cada documento em um único grupo. No agrupamento rígido cada documento vai para um grupo; no LDA ele é uma mistura de tópicos.$t$),
    (6, $t$entrada-contagens$t$, $t$Qual entrada é a mais adequada para o LatentDirichletAllocation do scikit-learn?$t$,
     $o$["Uma matriz documento–termo de contagens, como a gerada pelo CountVectorizer.", "O texto bruto, sem vetorização.", "Uma matriz de similaridade do cosseno entre documentos.", "Uma lista de rótulos de sentimento."]$o$, 0,
     $t$O modelo gerador do LDA é definido sobre contagens de palavras; por isso usa-se a matriz do CountVectorizer.$t$,
     $t$Correto! O modelo gerador do LDA é definido sobre contagens de palavras; por isso usa-se a matriz do CountVectorizer.$t$,
     $t$Resposta correta: Uma matriz documento–termo de contagens, como a gerada pelo CountVectorizer. O modelo gerador do LDA é definido sobre contagens de palavras; por isso usa-se a matriz do CountVectorizer.$t$),
    (7, $t$stopwords$t$, $t$Em um corpus de notícias sobre a pandemia, o que tende a acontecer se stopwords como “de”, “a” e “que” não forem removidas antes do LDA?$t$,
     $o$["Os tópicos ficam automaticamente mais fáceis de interpretar.", "O modelo deixa de convergir e gera erro.", "Palavras funcionais muito frequentes podem dominar os termos principais de vários tópicos.", "O número de tópicos é reduzido automaticamente."]$o$, 2,
     $t$Palavras funcionais são muito frequentes em todos os textos e acabam ocupando o topo de vários tópicos, escondendo os termos informativos.$t$,
     $t$Correto! Palavras funcionais são muito frequentes em todos os textos e acabam ocupando o topo de vários tópicos, escondendo os termos informativos.$t$,
     $t$Resposta correta: Palavras funcionais muito frequentes podem dominar os termos principais de vários tópicos. Palavras funcionais são muito frequentes em todos os textos e acabam ocupando o topo de vários tópicos, escondendo os termos informativos.$t$),
    (8, $t$termo-dominio$t$, $t$O termo “covid” aparece em quase todos os documentos do corpus. Qual é uma decisão de preparação razoável?$t$,
     $o$["Duplicar o termo para reforçar o tema central.", "Tratá-lo como stopword de domínio ou filtrá-lo com max_df, documentando a decisão.", "Remover todos os documentos que contêm o termo.", "Substituí-lo por um número aleatório."]$o$, 1,
     $t$Um termo onipresente não ajuda a distinguir tópicos; removê-lo ou filtrá-lo por max_df é comum, desde que a decisão seja registrada.$t$,
     $t$Correto! Um termo onipresente não ajuda a distinguir tópicos; removê-lo ou filtrá-lo por max_df é comum, desde que a decisão seja registrada.$t$,
     $t$Resposta correta: Tratá-lo como stopword de domínio ou filtrá-lo com max_df, documentando a decisão. Um termo onipresente não ajuda a distinguir tópicos; removê-lo ou filtrá-lo por max_df é comum, desde que a decisão seja registrada.$t$),
    (9, $t$max-df$t$, $t$No CountVectorizer, o que faz o parâmetro max_df=0.9?$t$,
     $o$["Mantém apenas os 90% de documentos mais longos.", "Limita o vocabulário a 90 palavras.", "Remove 10% dos documentos de forma aleatória.", "Ignora termos que aparecem em mais de 90% dos documentos."]$o$, 3,
     $t$Com valor decimal, max_df é uma proporção de documentos: termos acima desse limite são descartados do vocabulário.$t$,
     $t$Correto! Com valor decimal, max_df é uma proporção de documentos: termos acima desse limite são descartados do vocabulário.$t$,
     $t$Resposta correta: Ignora termos que aparecem em mais de 90% dos documentos. Com valor decimal, max_df é uma proporção de documentos: termos acima desse limite são descartados do vocabulário.$t$),
    (10, $t$min-df$t$, $t$Qual é o efeito de min_df=2 no CountVectorizer?$t$,
     $o$["Ignora termos presentes em menos de 2 documentos.", "Exige que cada documento tenha no mínimo 2 palavras.", "Mantém só as 2 palavras mais frequentes.", "Junta pares de palavras em bigramas."]$o$, 0,
     $t$Com valor inteiro, min_df é um número de documentos: termos que aparecem em menos documentos do que isso são descartados.$t$,
     $t$Correto! Com valor inteiro, min_df é um número de documentos: termos que aparecem em menos documentos do que isso são descartados.$t$,
     $t$Resposta correta: Ignora termos presentes em menos de 2 documentos. Com valor inteiro, min_df é um número de documentos: termos que aparecem em menos documentos do que isso são descartados.$t$),
    (11, $t$variantes$t$, $t$Em textos da pandemia aparecem “covid-19”, “covid” e “coronavírus”. Por que decidir como tratar essas variantes antes do LDA?$t$,
     $o$["Porque o LDA traduz automaticamente as variantes.", "Porque, contadas separadamente, dividem a evidência de um mesmo conceito entre colunas diferentes da matriz.", "Porque variantes impedem o cálculo da perplexidade.", "Porque o CountVectorizer rejeita palavras com hífen."]$o$, 1,
     $t$Cada forma vira uma coluna; sem unificação, a evidência sobre o mesmo conceito fica dividida. A decisão deve ser documentada.$t$,
     $t$Correto! Cada forma vira uma coluna; sem unificação, a evidência sobre o mesmo conceito fica dividida. A decisão deve ser documentada.$t$,
     $t$Resposta correta: Porque, contadas separadamente, dividem a evidência de um mesmo conceito entre colunas diferentes da matriz. Cada forma vira uma coluna; sem unificação, a evidência sobre o mesmo conceito fica dividida. A decisão deve ser documentada.$t$),
    (12, $t$textos-curtos$t$, $t$Por que textos muito curtos, como postagens de uma linha, costumam ser difíceis para o LDA?$t$,
     $o$["Porque o scikit-learn não aceita documentos com menos de 100 palavras.", "Porque textos curtos sempre têm mais stopwords do que palavras de conteúdo.", "Porque o LDA exige que todos os documentos tenham o mesmo tamanho.", "Porque oferecem poucas coocorrências de palavras por documento, o que torna a estimativa das proporções instável."]$o$, 3,
     $t$O LDA aprende com palavras que aparecem juntas; com poucas palavras por documento há pouca evidência para estimar a mistura de tópicos.$t$,
     $t$Correto! O LDA aprende com palavras que aparecem juntas; com poucas palavras por documento há pouca evidência para estimar a mistura de tópicos.$t$,
     $t$Resposta correta: Porque oferecem poucas coocorrências de palavras por documento, o que torna a estimativa das proporções instável. O LDA aprende com palavras que aparecem juntas; com poucas palavras por documento há pouca evidência para estimar a mistura de tópicos.$t$),
    (13, $t$argsort$t$, $t$Aplicado a uma linha de lda.components_, o que retorna o código linha.argsort()[::-1][:5]?$t$,
     $o$["Os 5 documentos com maior proporção desse tópico.", "As 5 palavras menos prováveis do tópico.", "Os índices das 5 palavras de maior peso no tópico, do maior para o menor.", "Os 5 tópicos mais parecidos com ele."]$o$, 2,
     $t$argsort ordena do menor para o maior; [::-1] inverte a ordem e [:5] pega os 5 primeiros: os índices dos termos de maior peso.$t$,
     $t$Correto! argsort ordena do menor para o maior; [::-1] inverte a ordem e [:5] pega os 5 primeiros: os índices dos termos de maior peso.$t$,
     $t$Resposta correta: Os índices das 5 palavras de maior peso no tópico, do maior para o menor. argsort ordena do menor para o maior; [::-1] inverte a ordem e [:5] pega os 5 primeiros: os índices dos termos de maior peso.$t$),
    (14, $t$alpha$t$, $t$O parâmetro doc_topic_prior (alfa) controla principalmente:$t$,
     $o$["quão concentrada em poucos tópicos tende a ser a distribuição de cada documento.", "o tamanho máximo do vocabulário.", "a quantidade de documentos usados no treino.", "a ordem em que os tópicos são impressos."]$o$, 0,
     $t$Alfa é o prior da distribuição documento–tópico: valores menores favorecem documentos concentrados em poucos tópicos.$t$,
     $t$Correto! Alfa é o prior da distribuição documento–tópico: valores menores favorecem documentos concentrados em poucos tópicos.$t$,
     $t$Resposta correta: quão concentrada em poucos tópicos tende a ser a distribuição de cada documento. Alfa é o prior da distribuição documento–tópico: valores menores favorecem documentos concentrados em poucos tópicos.$t$),
    (15, $t$alpha-pequeno$t$, $t$Ao reduzir bastante o doc_topic_prior, o que se espera das proporções documento–tópico?$t$,
     $o$["Que cada documento distribua seu peso igualmente entre todos os tópicos.", "Que os tópicos passem a ter nomes automáticos.", "Que cada documento tenda a concentrar o peso em poucos tópicos.", "Que o vocabulário seja reduzido pela metade."]$o$, 2,
     $t$Um alfa pequeno torna mais prováveis distribuições esparsas, em que poucos tópicos dominam cada documento.$t$,
     $t$Correto! Um alfa pequeno torna mais prováveis distribuições esparsas, em que poucos tópicos dominam cada documento.$t$,
     $t$Resposta correta: Que cada documento tenda a concentrar o peso em poucos tópicos. Um alfa pequeno torna mais prováveis distribuições esparsas, em que poucos tópicos dominam cada documento.$t$),
    (16, $t$eta$t$, $t$O parâmetro topic_word_prior (eta) influencia:$t$,
     $o$["o número de documentos por tópico.", "a velocidade de leitura do arquivo CSV.", "o idioma das stopwords.", "quão concentrada em poucas palavras tende a ser a distribuição de cada tópico."]$o$, 3,
     $t$Eta é o prior da distribuição tópico–palavra: valores menores favorecem tópicos dominados por poucas palavras.$t$,
     $t$Correto! Eta é o prior da distribuição tópico–palavra: valores menores favorecem tópicos dominados por poucas palavras.$t$,
     $t$Resposta correta: quão concentrada em poucas palavras tende a ser a distribuição de cada tópico. Eta é o prior da distribuição tópico–palavra: valores menores favorecem tópicos dominados por poucas palavras.$t$),
    (17, $t$random-state$t$, $t$Por que fixar random_state ao treinar o LDA?$t$,
     $o$["Para tornar a execução reprodutível com os mesmos dados, parâmetros e versão das bibliotecas.", "Para garantir que os tópicos encontrados sejam os verdadeiros.", "Para dispensar a escolha do número de tópicos.", "Para aumentar a precisão do modelo em 10%."]$o$, 0,
     $t$A semente controla a inicialização aleatória. Fixá-la permite repetir o resultado, mas não o torna mais “verdadeiro”.$t$,
     $t$Correto! A semente controla a inicialização aleatória. Fixá-la permite repetir o resultado, mas não o torna mais “verdadeiro”.$t$,
     $t$Resposta correta: Para tornar a execução reprodutível com os mesmos dados, parâmetros e versão das bibliotecas. A semente controla a inicialização aleatória. Fixá-la permite repetir o resultado, mas não o torna mais “verdadeiro”.$t$),
    (18, $t$numeracao$t$, $t$Com sementes diferentes, o “tópico 1” de uma execução corresponde ao “tópico 3” de outra. O que isso indica?$t$,
     $o$["Que houve erro de instalação do scikit-learn.", "Que a numeração dos tópicos é arbitrária; é preciso compará-los pelo conteúdo dos termos.", "Que o corpus tem documentos duplicados.", "Que o modelo deve ser descartado."]$o$, 1,
     $t$Os índices dos tópicos não têm significado próprio; tópicos equivalentes podem aparecer em posições diferentes.$t$,
     $t$Correto! Os índices dos tópicos não têm significado próprio; tópicos equivalentes podem aparecer em posições diferentes.$t$,
     $t$Resposta correta: Que a numeração dos tópicos é arbitrária; é preciso compará-los pelo conteúdo dos termos. Os índices dos tópicos não têm significado próprio; tópicos equivalentes podem aparecer em posições diferentes.$t$),
    (19, $t$instabilidade$t$, $t$Ao trocar a semente, a composição de alguns tópicos muda bastante. Qual é a interpretação mais cuidadosa?$t$,
     $o$["Os tópicos instáveis são os mais importantes do corpus.", "A semente original deve ser mantida, pois foi a primeira testada.", "Tópicos que não se repetem entre execuções devem ser relatados com cautela ou revistos.", "A mudança prova que o corpus é falso."]$o$, 2,
     $t$Tópicos que reaparecem em várias execuções são mais confiáveis; os instáveis pedem revisão do corpus, de k ou do pré-processamento.$t$,
     $t$Correto! Tópicos que reaparecem em várias execuções são mais confiáveis; os instáveis pedem revisão do corpus, de k ou do pré-processamento.$t$,
     $t$Resposta correta: Tópicos que não se repetem entre execuções devem ser relatados com cautela ou revistos. Tópicos que reaparecem em várias execuções são mais confiáveis; os instáveis pedem revisão do corpus, de k ou do pré-processamento.$t$),
    (20, $t$escolher-k$t$, $t$Qual é a melhor prática para escolher o número de tópicos?$t$,
     $o$["Usar sempre 10, valor padrão do scikit-learn.", "Escolher o maior número possível para não perder informação.", "Usar o número de fontes do corpus.", "Comparar vários valores com métricas (como perplexidade em dados separados ou coerência) e com a leitura humana dos tópicos."]$o$, 3,
     $t$Não há valor universal; combina-se métricas e avaliação qualitativa. O padrão n_components=10 raramente serve sem teste.$t$,
     $t$Correto! Não há valor universal; combina-se métricas e avaliação qualitativa. O padrão n_components=10 raramente serve sem teste.$t$,
     $t$Resposta correta: Comparar vários valores com métricas (como perplexidade em dados separados ou coerência) e com a leitura humana dos tópicos. Não há valor universal; combina-se métricas e avaliação qualitativa. O padrão n_components=10 raramente serve sem teste.$t$),
    (21, $t$perplexidade$t$, $t$Como se interpreta a perplexidade de um LDA calculada em documentos separados do treino?$t$,
     $o$["Valores menores indicam que o modelo atribui maior probabilidade aos documentos de teste.", "Valores maiores indicam tópicos mais fáceis de interpretar.", "Ela informa diretamente quantos tópicos existem no corpus.", "Ela é a acurácia da classificação de cada documento."]$o$, 0,
     $t$Perplexidade mede o quão “surpreso” o modelo fica com textos novos: quanto menor, melhor o ajuste probabilístico.$t$,
     $t$Correto! Perplexidade mede o quão “surpreso” o modelo fica com textos novos: quanto menor, melhor o ajuste probabilístico.$t$,
     $t$Resposta correta: Valores menores indicam que o modelo atribui maior probabilidade aos documentos de teste. Perplexidade mede o quão “surpreso” o modelo fica com textos novos: quanto menor, melhor o ajuste probabilístico.$t$),
    (22, $t$perplexidade-humano$t$, $t$Por que a menor perplexidade não deve ser o único critério para escolher o modelo?$t$,
     $o$["Porque a perplexidade só pode ser calculada em inglês.", "Porque estudos mostraram que melhor perplexidade nem sempre corresponde a tópicos mais interpretáveis para pessoas.", "Porque a perplexidade só pode ser usada em modelos supervisionados.", "Porque o scikit-learn não calcula perplexidade."]$o$, 1,
     $t$Chang et al. (2009) mostraram que métricas de verossimilhança podem discordar do julgamento humano sobre a qualidade dos tópicos.$t$,
     $t$Correto! Chang et al. (2009) mostraram que métricas de verossimilhança podem discordar do julgamento humano sobre a qualidade dos tópicos.$t$,
     $t$Resposta correta: Porque estudos mostraram que melhor perplexidade nem sempre corresponde a tópicos mais interpretáveis para pessoas. Chang et al. (2009) mostraram que métricas de verossimilhança podem discordar do julgamento humano sobre a qualidade dos tópicos.$t$),
    (23, $t$coerencia$t$, $t$O que uma medida de coerência de tópicos procura avaliar?$t$,
     $o$["O tempo de treino do modelo.", "O número de documentos sem tópico.", "Se as palavras principais de um tópico tendem a ocorrer juntas nos documentos, o que costuma se relacionar à interpretabilidade.", "A ortografia correta das palavras do tópico."]$o$, 2,
     $t$Coerência verifica a coocorrência dos termos principais de cada tópico; tópicos coerentes tendem a ser mais fáceis de nomear.$t$,
     $t$Correto! Coerência verifica a coocorrência dos termos principais de cada tópico; tópicos coerentes tendem a ser mais fáceis de nomear.$t$,
     $t$Resposta correta: Se as palavras principais de um tópico tendem a ocorrer juntas nos documentos, o que costuma se relacionar à interpretabilidade. Coerência verifica a coocorrência dos termos principais de cada tópico; tópicos coerentes tendem a ser mais fáceis de nomear.$t$),
    (24, $t$k-grande$t$, $t$Ao aumentar muito o número de tópicos em um corpus pequeno, o que costuma acontecer?$t$,
     $o$["Os tópicos ficam sempre mais claros.", "O modelo passa a exigir rótulos.", "O vocabulário cresce automaticamente.", "Surgem tópicos fragmentados, repetitivos ou sustentados por poucos documentos."]$o$, 3,
     $t$Com k alto e poucos dados, o modelo divide assuntos em pedaços pequenos e instáveis.$t$,
     $t$Correto! Com k alto e poucos dados, o modelo divide assuntos em pedaços pequenos e instáveis.$t$,
     $t$Resposta correta: Surgem tópicos fragmentados, repetitivos ou sustentados por poucos documentos. Com k alto e poucos dados, o modelo divide assuntos em pedaços pequenos e instáveis.$t$),
    (25, $t$k-pequeno$t$, $t$E com um número de tópicos pequeno demais?$t$,
     $o$["Assuntos distintos podem ser fundidos em um mesmo tópico amplo.", "Cada documento passa a ter seu próprio tópico.", "O modelo deixa de aceitar stopwords.", "A perplexidade deixa de ser calculável."]$o$, 0,
     $t$Com poucos tópicos, o modelo precisa agrupar assuntos diferentes, gerando tópicos genéricos.$t$,
     $t$Correto! Com poucos tópicos, o modelo precisa agrupar assuntos diferentes, gerando tópicos genéricos.$t$,
     $t$Resposta correta: Assuntos distintos podem ser fundidos em um mesmo tópico amplo. Com poucos tópicos, o modelo precisa agrupar assuntos diferentes, gerando tópicos genéricos.$t$),
    (26, $t$components$t$, $t$Após o ajuste, o que o atributo components_ do LatentDirichletAllocation armazena?$t$,
     $o$["A lista de documentos de cada tópico.", "Pesos tópico–termo (pseudocontagens) que, normalizados por linha, dão a distribuição de palavras de cada tópico.", "A matriz de contagens original.", "O nome de cada tópico."]$o$, 1,
     $t$components_ tem forma (tópicos × termos); dividir cada linha pela soma gera probabilidades de palavras por tópico.$t$,
     $t$Correto! components_ tem forma (tópicos × termos); dividir cada linha pela soma gera probabilidades de palavras por tópico.$t$,
     $t$Resposta correta: Pesos tópico–termo (pseudocontagens) que, normalizados por linha, dão a distribuição de palavras de cada tópico. components_ tem forma (tópicos × termos); dividir cada linha pela soma gera probabilidades de palavras por tópico.$t$),
    (27, $t$transform$t$, $t$O que retorna lda.transform(matriz)?$t$,
     $o$["Os rótulos verdadeiros dos documentos.", "As palavras mais frequentes do corpus.", "A distribuição de tópicos de cada documento, com cada linha somando 1.", "A matriz de contagens sem stopwords."]$o$, 2,
     $t$transform devolve uma linha por documento com a proporção estimada de cada tópico.$t$,
     $t$Correto! transform devolve uma linha por documento com a proporção estimada de cada tópico.$t$,
     $t$Resposta correta: A distribuição de tópicos de cada documento, com cada linha somando 1. transform devolve uma linha por documento com a proporção estimada de cada tópico.$t$),
    (28, $t$leitura-termos$t$, $t$Um tópico tem como termos principais “leitos”, “uti”, “ocupação”, “internação” e “hospitais”. Qual rótulo provisório é mais defensável?$t$,
     $o$["Vacinação infantil.", "Educação a distância.", "Economia e desemprego.", "Capacidade hospitalar."]$o$, 3,
     $t$Os termos tratam de leitos e internações; o rótulo deve ser confirmado lendo documentos representativos.$t$,
     $t$Correto! Os termos tratam de leitos e internações; o rótulo deve ser confirmado lendo documentos representativos.$t$,
     $t$Resposta correta: Capacidade hospitalar. Os termos tratam de leitos e internações; o rótulo deve ser confirmado lendo documentos representativos.$t$),
    (29, $t$rotulo-humano$t$, $t$Quem dá o nome “vacinação” a um tópico cujos termos principais são “vacina”, “dose”, “reforço” e “aplicação”?$t$,
     $o$["Uma pessoa, interpretando os termos e lendo documentos representativos.", "O próprio LDA, que gera nomes automaticamente.", "O CountVectorizer.", "O parâmetro random_state."]$o$, 0,
     $t$O LDA só produz distribuições numéricas; a nomeação é uma interpretação humana e deve ser justificada.$t$,
     $t$Correto! O LDA só produz distribuições numéricas; a nomeação é uma interpretação humana e deve ser justificada.$t$,
     $t$Resposta correta: Uma pessoa, interpretando os termos e lendo documentos representativos. O LDA só produz distribuições numéricas; a nomeação é uma interpretação humana e deve ser justificada.$t$),
    (30, $t$proporcao-doc$t$, $t$Um boletim tem proporções [0,62; 0,30; 0,08] para os tópicos vacinação, capacidade hospitalar e educação. Qual leitura é correta?$t$,
     $o$["O boletim fala exclusivamente de vacinação.", "Segundo o modelo, o boletim está associado principalmente ao tópico de vacinação, com participação relevante de capacidade hospitalar.", "8% das palavras do boletim estão erradas.", "O boletim deve ser removido por misturar tópicos."]$o$, 1,
     $t$As proporções descrevem a mistura estimada; misturar tópicos é esperado e não é erro.$t$,
     $t$Correto! As proporções descrevem a mistura estimada; misturar tópicos é esperado e não é erro.$t$,
     $t$Resposta correta: Segundo o modelo, o boletim está associado principalmente ao tópico de vacinação, com participação relevante de capacidade hospitalar. As proporções descrevem a mistura estimada; misturar tópicos é esperado e não é erro.$t$),
    (31, $t$docs-representativos$t$, $t$Para validar o rótulo de um tópico, qual procedimento é recomendado?$t$,
     $o$["Contar quantas letras têm os termos principais.", "Aumentar max_iter até o rótulo aparecer.", "Ler os documentos com maior proporção desse tópico e verificar se o rótulo os descreve.", "Excluir os documentos que não combinam com o rótulo."]$o$, 2,
     $t$Documentos representativos permitem conferir se os termos de fato correspondem a um assunto reconhecível.$t$,
     $t$Correto! Documentos representativos permitem conferir se os termos de fato correspondem a um assunto reconhecível.$t$,
     $t$Resposta correta: Ler os documentos com maior proporção desse tópico e verificar se o rótulo os descreve. Documentos representativos permitem conferir se os termos de fato correspondem a um assunto reconhecível.$t$),
    (32, $t$topico-lixo$t$, $t$Um tópico tem como termos principais “ainda”, “sobre”, “disse”, “ser” e “pode”. O que isso sugere?$t$,
     $o$["Um tópico central e muito informativo do corpus.", "Que o modelo identificou o tema “declarações oficiais” com segurança.", "Que o número de tópicos está correto.", "Um tópico pouco informativo, possivelmente sinalizando stopwords insuficientes."]$o$, 3,
     $t$Palavras genéricas no topo indicam um tópico “de lixo”; revise a lista de stopwords ou os filtros de frequência.$t$,
     $t$Correto! Palavras genéricas no topo indicam um tópico “de lixo”; revise a lista de stopwords ou os filtros de frequência.$t$,
     $t$Resposta correta: Um tópico pouco informativo, possivelmente sinalizando stopwords insuficientes. Palavras genéricas no topo indicam um tópico “de lixo”; revise a lista de stopwords ou os filtros de frequência.$t$),
    (33, $t$palavra-compartilhada$t$, $t$Uma palavra aparece entre os termos principais de dois tópicos diferentes. Isso é possível no LDA?$t$,
     $o$["Sim; cada tópico é uma distribuição sobre todo o vocabulário, e a mesma palavra pode ter peso alto em mais de um.", "Não; cada palavra pertence a um único tópico.", "Só se o corpus tiver documentos duplicados.", "Só quando random_state não é fixado."]$o$, 0,
     $t$Os tópicos não particionam o vocabulário: uma palavra como “saúde” pode ser importante em vários deles.$t$,
     $t$Correto! Os tópicos não particionam o vocabulário: uma palavra como “saúde” pode ser importante em vários deles.$t$,
     $t$Resposta correta: Sim; cada tópico é uma distribuição sobre todo o vocabulário, e a mesma palavra pode ter peso alto em mais de um. Os tópicos não particionam o vocabulário: uma palavra como “saúde” pode ser importante em vários deles.$t$),
    (34, $t$negacao-bow$t$, $t$Os textos “especialistas recomendam a vacina” e “especialistas não recomendam a vacina” tendem a ser tratados de forma parecida pelo LDA. Por quê?$t$,
     $o$["Porque o LDA analisa sentimento e ignora negações.", "Porque o LDA usa saco de palavras, que ignora a ordem, e “não” costuma ser removido como stopword.", "Porque o LDA traduz os textos antes de modelar.", "Porque o LDA só lê os títulos."]$o$, 1,
     $t$Na representação por contagens a ordem se perde; por isso tópicos não servem para medir posição ou opinião.$t$,
     $t$Correto! Na representação por contagens a ordem se perde; por isso tópicos não servem para medir posição ou opinião.$t$,
     $t$Resposta correta: Porque o LDA usa saco de palavras, que ignora a ordem, e “não” costuma ser removido como stopword. Na representação por contagens a ordem se perde; por isso tópicos não servem para medir posição ou opinião.$t$),
    (35, $t$causalidade$t$, $t$A proporção de um tópico sobre “máscaras” cresce nos documentos de 2020. Qual conclusão é adequada?$t$,
     $o$["O uso de máscaras pela população aumentou na mesma proporção.", "O tópico causou a mudança de comportamento da população.", "No corpus analisado, documentos de 2020 têm mais desse tópico; isso, sozinho, não mede o comportamento da população.", "Máscaras foram o assunto mais importante da pandemia."]$o$, 2,
     $t$Tópicos descrevem o corpus coletado. Conclusões sobre a população ou sobre causas exigem outras evidências.$t$,
     $t$Correto! Tópicos descrevem o corpus coletado. Conclusões sobre a população ou sobre causas exigem outras evidências.$t$,
     $t$Resposta correta: No corpus analisado, documentos de 2020 têm mais desse tópico; isso, sozinho, não mede o comportamento da população. Tópicos descrevem o corpus coletado. Conclusões sobre a população ou sobre causas exigem outras evidências.$t$),
    (36, $t$vies-corpus$t$, $t$Um corpus contém apenas comunicados oficiais. Qual limitação deve constar no relato dos tópicos?$t$,
     $o$["Nenhuma, pois fontes oficiais não têm viés.", "Que o LDA não funciona com textos oficiais.", "Que os tópicos valem para qualquer país.", "Que os tópicos refletem a pauta e a linguagem dessas fontes, e não o debate em outros meios ou na população."]$o$, 3,
     $t$A seleção das fontes define o que o modelo pode encontrar; isso precisa ser declarado.$t$,
     $t$Correto! A seleção das fontes define o que o modelo pode encontrar; isso precisa ser declarado.$t$,
     $t$Resposta correta: Que os tópicos refletem a pauta e a linguagem dessas fontes, e não o debate em outros meios ou na população. A seleção das fontes define o que o modelo pode encontrar; isso precisa ser declarado.$t$),
    (37, $t$relato$t$, $t$Qual conjunto de informações deve acompanhar um relato de tópicos para permitir reprodução?$t$,
     $o$["Pré-processamento, filtros de vocabulário, número de tópicos, priors, semente, versão das bibliotecas e exemplos de documentos.", "Apenas a nuvem de palavras final.", "Somente o nome dado a cada tópico.", "Apenas a perplexidade do melhor modelo."]$o$, 0,
     $t$Sem essas informações outra pessoa não consegue repetir nem avaliar a análise.$t$,
     $t$Correto! Sem essas informações outra pessoa não consegue repetir nem avaliar a análise.$t$,
     $t$Resposta correta: Pré-processamento, filtros de vocabulário, número de tópicos, priors, semente, versão das bibliotecas e exemplos de documentos. Sem essas informações outra pessoa não consegue repetir nem avaliar a análise.$t$),
    (38, $t$probabilidade-termo$t$, $t$No components_ normalizado, a palavra “dose” tem probabilidade 0,08 no tópico 2. O que isso significa?$t$,
     $o$["8% dos documentos contêm “dose”.", "Na distribuição de palavras do tópico 2, “dose” recebe probabilidade 0,08 e está entre as palavras associadas a esse tópico.", "“dose” aparece 8 vezes no corpus.", "O tópico 2 está presente em 8% do corpus."]$o$, 1,
     $t$Esse valor pertence à distribuição tópico–palavra; não é frequência em documentos nem proporção do tópico no corpus.$t$,
     $t$Correto! Esse valor pertence à distribuição tópico–palavra; não é frequência em documentos nem proporção do tópico no corpus.$t$,
     $t$Resposta correta: Na distribuição de palavras do tópico 2, “dose” recebe probabilidade 0,08 e está entre as palavras associadas a esse tópico. Esse valor pertence à distribuição tópico–palavra; não é frequência em documentos nem proporção do tópico no corpus.$t$),
    (39, $t$corpus-pequeno$t$, $t$Com apenas 9 frases curtas, um aluno obteve tópicos com termos misturados. Qual é a explicação mais provável?$t$,
     $o$["O scikit-learn está desatualizado.", "O LDA não pode ser usado em português.", "Há pouca evidência de coocorrência; com um corpus tão pequeno, os tópicos são apenas ilustrativos.", "O número de tópicos deveria ser igual ao número de frases."]$o$, 2,
     $t$O LDA precisa de muitos documentos para estimar tópicos estáveis; em corpus mínimos o resultado varia muito.$t$,
     $t$Correto! O LDA precisa de muitos documentos para estimar tópicos estáveis; em corpus mínimos o resultado varia muito.$t$,
     $t$Resposta correta: Há pouca evidência de coocorrência; com um corpus tão pequeno, os tópicos são apenas ilustrativos. O LDA precisa de muitos documentos para estimar tópicos estáveis; em corpus mínimos o resultado varia muito.$t$),
    (40, $t$aplicacao$t$, $t$Qual pergunta de pesquisa é adequada para modelagem de tópicos?$t$,
     $o$["Qual é a data exata de cada comunicado?", "Quais pessoas são citadas em cada notícia?", "Este texto é positivo ou negativo?", "Quais grupos de assuntos recorrentes aparecem em 2.000 notícias sobre a pandemia e como suas proporções variam entre 2020 e 2022?"]$o$, 3,
     $t$Modelagem de tópicos explora assuntos recorrentes em coleções grandes; datas e pessoas são tarefa de extração (NER) e polaridade é análise de sentimentos.$t$,
     $t$Correto! Modelagem de tópicos explora assuntos recorrentes em coleções grandes; datas e pessoas são tarefa de extração (NER) e polaridade é análise de sentimentos.$t$,
     $t$Resposta correta: Quais grupos de assuntos recorrentes aparecem em 2.000 notícias sobre a pandemia e como suas proporções variam entre 2020 e 2022?. Modelagem de tópicos explora assuntos recorrentes em coleções grandes; datas e pessoas são tarefa de extração (NER) e polaridade é análise de sentimentos.$t$)
)
INSERT INTO questions (quiz_id, question_slug, order_index, statement, options_json, correct_option, explanation, feedback_correct, feedback_incorrect)
SELECT qz.id, s.question_slug, s.order_index, s.statement, s.options_json, s.correct_option,
       s.explanation, s.feedback_correct, s.feedback_incorrect
FROM question_seed s
JOIN quizzes qz ON qz.slug = $t$modelagem-topicos-final$t$
ON CONFLICT (quiz_id, question_slug) DO UPDATE SET
    statement = EXCLUDED.statement,
    options_json = EXCLUDED.options_json,
    correct_option = EXCLUDED.correct_option,
    explanation = EXCLUDED.explanation,
    feedback_correct = EXCLUDED.feedback_correct,
    feedback_incorrect = EXCLUDED.feedback_incorrect;
