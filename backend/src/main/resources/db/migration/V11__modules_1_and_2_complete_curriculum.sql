UPDATE modules SET
    description = 'Investigue como transformar documentos, notícias e comunicados em evidências: corpus, fluxo, aplicações e limites.'
WHERE slug = 'introducao-mineracao-texto';

UPDATE modules SET
    description = 'Prepare textos em português brasileiro com tokenização, normalização, stopwords, stemming e lematização, avaliando perdas de informação.'
WHERE slug = 'fundamentos-pln';

UPDATE lessons SET
    objectives = 'Ao final, o estudante distinguirá dados estruturados e não estruturados; definirá documento e corpus com critérios de inclusão; organizará coleta, preparação, representação, análise e avaliação; reconhecerá aplicações e limites de frequência e classificação; documentará fonte, data, cobertura e vieses.',
    concept_md = 'Mineração de texto combina métodos para transformar documentos em linguagem natural em representações que possam ser exploradas para responder a uma pergunta. Uma tabela de casos com colunas data, município e total é estruturada; uma notícia, um boletim em PDF ou uma postagem têm texto livre e variação de forma. Um corpus é o conjunto de documentos selecionados e documentados para uma análise: não é sinônimo de toda a informação existente sobre o tema.',
    algorithm_md = 'Fluxo didático: (1) delimitar pergunta e unidade de análise; (2) definir período, fontes e critérios de inclusão; (3) coletar textos e metadados e verificar permissões; (4) inspecionar qualidade, idioma e duplicatas; (5) aplicar pré-processamento justificável; (6) representar documentos, por exemplo com contagens; (7) analisar e avaliar resultados; (8) interpretar no contexto, registrar limitações e permitir reprodução. O fluxo é iterativo: um erro de coleta pode exigir retorno às etapas anteriores.',
    covid_example_md = 'O arquivo “50 Matérias 1” reúne reportagens com datas, veículos e URLs, em períodos distintos de 2020 a 2026 e com recortes nacionais, estaduais e locais, incluindo Lins. O PDF “Informações Oficiais sobre COVID-19” reúne alegações e indica fontes como OMS, Ministério da Saúde, SEADE e Prefeitura de Lins. São materiais úteis para estudar heterogeneidade de fonte e gênero textual. Antes de tratar uma alegação como evidência, confira a fonte original, a data de referência e a metodologia; uma notícia ou uma lista compilada não substitui essa checagem.',
    interpretation_md = 'A frequência de um termo descreve os documentos coletados, não a prevalência de uma opinião ou evento na população. Diferenças entre períodos podem refletir volume publicado, política editorial, mudanças na notificação ou seleção do corpus. Similaridade lexical não prova causalidade; modelos podem falhar com ironia, negação, contexto, linguagem regional e grupos sub-representados. Registre decisões e mantenha os textos originais para auditoria.',
    references_md = 'Materiais de aula fornecidos: “50 Matérias 1” (reportagens, datas, veículos, URLs e textos sobre COVID-19, São Paulo e Lins) e “Informações Oficiais sobre COVID-19” (compilação com fontes declaradas, incluindo OMS, Ministério da Saúde, SEADE e Prefeitura de Lins). Para qualquer número ou afirmação factual, consulte e cite a fonte primária e sua data de atualização. Manning, Raghavan e Schütze, Introduction to Information Retrieval (2008), capítulos 1–2.'
WHERE slug = 'conceitos-iniciais';

UPDATE lessons SET
    objectives = 'Ao final, o estudante segmentará texto em tokens; aplicará normalização de caixa e espaços preservando sinais relevantes; avaliará stopwords em função da tarefa; distinguirá stemming de lematização; reconhecerá desafios do português brasileiro, como acentos, contrações, flexões, nomes próprios e negação; testará as transformações com exemplos reproduzíveis.',
    concept_md = 'Tokenização converte uma sequência em unidades como palavras ou sentenças. Normalização pode padronizar caixa e espaços, mas deve preservar informação útil. Stopwords são termos frequentemente pouco discriminativos para algumas tarefas, não uma lista universal: remover “não” pode inverter “não houve aumento”. Stemming reduz palavras por regras de corte e pode produzir radicais; lematização procura uma forma de dicionário considerando características linguísticas. No português brasileiro, acentos, contrações (“do”, “à”), flexões (“casos”, “caso”), clíticos e nomes de lugares afetam os resultados.',
    algorithm_md = 'Inspecione o original; defina a unidade e a regra de tokenização; normalize somente o necessário; compare tokens antes e depois; escolha stopwords a partir da pergunta e preserve negações quando relevantes; teste stemming com exemplos conhecidos; use um modelo de português para lematizar e confira seu resultado. O projeto usa regex e uma lista explícita de stopwords no serviço FastAPI, NLTK RSLP para stemming e spaCy pt_core_news_sm para lematização. O Dockerfile do serviço baixa o modelo durante a construção da imagem; se ele não estiver disponível em outro ambiente, o fallback devolve tokens sem lematização linguística. Não confunda esse fallback com um lematizador.',
    covid_example_md = 'Na frase “A reportagem diz que não houve aumento de casos em Lins”, preservar “não” é essencial para uma análise de polaridade. Converter “vacinação” para minúsculas facilita a contagem, mas retirar acentos pode fundir grafias diferentes. “Lins” é nome próprio, enquanto “casos” pode ser reduzido a “cas” por stemming; esse radical não é um lema. Sempre compare a saída com o original.',
    interpretation_md = 'Uma transformação é adequada quando ajuda a tarefa sem eliminar distinções necessárias. Tokenizadores simples por expressão regular não resolvem todos os casos de pontuação, siglas, URLs, hashtags e palavras compostas. A saída de stemming é um radical operacional; a saída de lematização depende do modelo e do contexto gramatical. Registre idioma/modelo e inspecione erros, especialmente nomes, termos médicos e negações.',
    references_md = 'NLTK 3.9.1 e spaCy 3.8.3 estão em nlp-service/requirements.txt; o Dockerfile baixa pt_core_news_sm e os recursos RSLP durante a construção da imagem. Implementação examinada: nlp-service/app/nlp_engine.py. Bird, Klein e Loper, Natural Language Processing with Python (2009), capítulos 2 e 3.'
WHERE slug = 'tokenizacao-stopwords';

WITH section_seed(lesson_slug, order_index, title, content_md, python_code, exercise_md) AS (
    VALUES
    ('conceitos-iniciais', 1, 'Objetivos e pergunta de análise',
     'Comece por uma pergunta que possa ser respondida pelos documentos disponíveis. Exemplo: “Como mudou o vocabulário das manchetes sobre medidas de prevenção entre fevereiro de 2020 e março de 2021?”. Defina se cada registro é uma matéria, uma manchete ou um parágrafo. Uma pergunta vaga como “o que as notícias dizem?” não define uma medida nem uma unidade.', '',
     'Leia as datas e manchetes do corpus “50 Matérias 1”. Escreva uma pergunta comparativa e declare a unidade de análise. Resultado esperado: uma pergunta delimitada por tema/período e a unidade escolhida, sem inferir a opinião de toda a população.'),
    ('conceitos-iniciais', 2, 'Dados estruturados, texto e corpus',
     'Campos como data, veículo e URL formam metadados estruturados; o corpo de uma notícia é texto não estruturado. Um corpus reúne documentos segundo regras explícitas. O PDF fornecido declara fontes para cada item e aponta possíveis conjuntos tabulares (por exemplo, séries SEADE); esses objetos têm estrutura e pergunta analítica diferentes do texto das matérias.', '',
     'Selecione cinco matérias, anote os campos que podem virar colunas e separe-os do conteúdo textual. Resultado esperado: uma tabela de metadados com data, veículo e URL e uma coleção de cinco textos, mantendo o vínculo entre cada texto e seu registro.'),
    ('conceitos-iniciais', 3, 'Fluxo e exemplo de contagem',
     'O exemplo reduz as manchetes a palavras para uma exploração inicial. A contagem não representa a frequência de eventos reais; informa apenas quantas vezes cada token aparece nas três manchetes selecionadas. A lista foi transcrita dos títulos e fontes descritos no material fornecido.',
     $py$import re
from collections import Counter

documentos = [
    "SP investiga dois casos suspeitos de coronavírus na capital e um no interior",
    "Covid-19: primeiro caso foi confirmado em São Paulo",
    "Lins: região fará lockdown coletivo",
]

tokens = [
    token
    for documento in documentos
    for token in re.findall(r"[^\W\d_]+", documento.casefold(), flags=re.UNICODE)
]
print(f"Documentos: {len(documentos)}")
print("Mais frequentes:", Counter(tokens).most_common(5))$py$,
     'Execute o código e acrescente uma manchete do corpus. Resultado esperado antes da alteração: 3 documentos; a lista dos cinco tokens mais frequentes é calculada em minúsculas, preservando acentos. Anote que mudar o recorte muda a contagem.'),
    ('conceitos-iniciais', 4, 'Prática 1 — delimitar o corpus',
     'A primeira prática transforma a pergunta em critérios de seleção. Os materiais fornecidos contêm diferentes datas, veículos e recortes geográficos; misturá-los sem registrar esses campos torna a interpretação difícil.',
     $py$materias = [
    {"data": "2020-02-24", "veiculo": "G1", "recorte": "São Paulo", "tema": "casos suspeitos"},
    {"data": "2020-02-26", "veiculo": "Agência Brasil", "recorte": "Brasil", "tema": "primeiro caso"},
    {"data": "2021-03-12", "veiculo": "JCNet/Sampi", "recorte": "Lins e região", "tema": "medidas locais"},
]

inicio, fim = "2020-01-01", "2021-12-31"
selecionadas = [m for m in materias if inicio <= m["data"] <= fim]
print("Incluídas:", len(selecionadas))
print("Veículos:", sorted({m["veiculo"] for m in selecionadas}))
print("Recortes:", sorted({m["recorte"] for m in selecionadas}))$py$,
     'Instruções: adapte os registros aos critérios da sua pergunta; justifique período, tema e veículos; não complete metadados ausentes por suposição. Resultado esperado para a amostra exibida: 3 incluídas, três veículos e três recortes. Entregável: critérios de inclusão/exclusão e tabela com fonte e data.'),
    ('conceitos-iniciais', 5, 'Prática 2 — preparar e representar',
     'Agora compare contagens absolutas e relativas. Uma matéria longa pode contribuir com mais ocorrências do que uma manchete; declare qual unidade e denominador usa. Remover duplicatas também exige uma regra e registro do que foi removido.',
     $py$import re
from collections import Counter

documentos = [
    "Vacinação reduz casos graves. Vacinação amplia proteção.",
    "Casos graves exigem atenção.",
    "Vacinação reduz casos graves. Vacinação amplia proteção.",  # cópia exata intencional
]
normalizados = [re.sub(r"\s+", " ", t).strip().casefold() for t in documentos]
unicos = list(dict.fromkeys(normalizados))
tokens = [w for t in unicos for w in re.findall(r"[^\W\d_]+", t, flags=re.UNICODE)]
contagem = Counter(tokens)
total = len(tokens)
print(f"Antes: {len(documentos)}; após deduplicação exata: {len(unicos)}")
print("vacinação:", contagem["vacinação"], "ocorrências; frequência relativa:", round(contagem["vacinação"] / total, 3))$py$,
     'Instruções: execute e compare a contagem antes/depois. Resultado esperado: 3 documentos viram 2; “vacinação” aparece 2 vezes em 11 tokens únicos (frequência relativa 0,182). Acrescente uma paráfrase e observe que ela permanece; proponha uma revisão sem excluir conteúdo automaticamente.'),
    ('conceitos-iniciais', 6, 'Prática 3 — interpretar e auditar fontes',
     'A interpretação fecha o fluxo: confronte a saída com a pergunta e com os metadados. O PDF de informações oficiais atribui afirmações a diferentes órgãos e inclui períodos distintos; confira cada item na fonte primária antes de usá-lo como dado factual. As reportagens também variam em gênero, veículo e localização.',
     $py$registros = [
    {"fonte": "OMS", "ano": 2020, "tipo": "marco temporal", "alegacao": "declaração de pandemia"},
    {"fonte": "SEADE", "ano": 2023, "tipo": "metadado de série", "alegacao": "mudança de periodicidade"},
    {"fonte": "Prefeitura de Lins", "ano": 2021, "tipo": "decreto/notícia local", "alegacao": "medida municipal"},
]
for item in registros:
    faltantes = [campo for campo in ("fonte", "ano", "tipo", "alegacao") if not item.get(campo)]
    print(item["fonte"], "verificar fonte primária" if not faltantes else f"metadados ausentes: {faltantes}")$py$,
     'Instruções: escolha três alegações do PDF, confirme fonte original, data de atualização, definição da medida e limitações; classifique o corpus por gênero e recorte. Resultado esperado: uma tabela de auditoria com fonte/URL/data/verificação e ao menos duas limitações (por exemplo, cobertura desigual de veículos ou revisões retrospectivas). Não trate coincidência temporal como causalidade.')
), module_lessons AS (
    SELECT l.id, s.* FROM section_seed s JOIN lessons l ON l.slug = s.lesson_slug
)
INSERT INTO lesson_sections (lesson_id, order_index, title, content_md, python_code, exercise_md)
SELECT id, order_index, title, content_md, python_code, exercise_md FROM module_lessons
ON CONFLICT (lesson_id, order_index) DO UPDATE SET
    title = EXCLUDED.title, content_md = EXCLUDED.content_md,
    python_code = EXCLUDED.python_code, exercise_md = EXCLUDED.exercise_md;

WITH section_seed(lesson_slug, order_index, title, content_md, python_code, exercise_md) AS (
    VALUES
    ('tokenizacao-stopwords', 1, 'Tokenização e unidades',
     'Tokenizar é dividir uma sequência em unidades. Separar palavras por espaços é didático, mas pontuação, hífen, apóstrofo, siglas e URLs exigem regras. A expressão regular do exemplo preserva letras acentuadas e não inclui números; uma regra diferente pode ser melhor para datas, códigos ou termos como COVID-19.',
     $py$import re

texto = "A reportagem de Lins cita COVID-19, vacinação e casos."
tokens = re.findall(r"[^\W\d_]+", texto.casefold(), flags=re.UNICODE)
print(tokens)$py$,
     'Execute e conte os tokens. Resultado esperado: ["a", "reportagem", "de", "lins", "cita", "covid", "vacinação", "e", "casos"]. A regra separa COVID-19 em letras e não captura o hífen nem o algarismo; diga quando seria necessário preservar o termo completo.'),
    ('tokenizacao-stopwords', 2, 'Normalização, acentos e stopwords',
     'Casefold unifica maiúsculas/minúsculas; espaços podem ser compactados. Preservar acentos é o padrão seguro. Stopwords devem ser escolhidas para a tarefa: “de” pode ser irrelevante numa busca, mas “não” é indispensável para distinguir “houve aumento” de “não houve aumento”.',
     $py$import re

texto = "A reportagem diz que NÃO houve aumento de casos em Lins."
tokens = re.findall(r"[^\W\d_]+", texto.casefold(), flags=re.UNICODE)
stopwords_revisadas = {"a", "de", "que", "em"}
filtrados = [t for t in tokens if t not in stopwords_revisadas]
print("Antes:", tokens)
print("Depois:", filtrados)$py$,
     'Instruções: remova “não” apenas como experimento e compare a frase resultante com a original. Resultado esperado: a lista filtrada mantém “não”, “aumento” e “casos”; sua remoção elimina a negação. Justifique uma lista específica para busca versus análise de polaridade.'),
    ('tokenizacao-stopwords', 3, 'Stemming e lematização',
     'Stemming aplica regras de redução e pode gerar radicais que não são palavras, como “cas” a partir de “casos”. O NLTK fornece RSLPStemmer para português. Lematização procura o lema com análise linguística; o spaCy a executa quando pt_core_news_sm está disponível. O Dockerfile do serviço baixa esse modelo durante a construção; se o download falhar em outro ambiente, o fallback devolve os tokens, não lemas.',
     $py$try:
    from nltk.stem import RSLPStemmer
    palavras = ["casos", "vacinação", "vacinadas", "saúde"]
    stemmer = RSLPStemmer()
    print([(palavra, stemmer.stem(palavra)) for palavra in palavras])
except ModuleNotFoundError:
    print("Instale os requisitos de nlp-service para executar o RSLPStemmer.")

try:
    import spacy
    nlp = spacy.load("pt_core_news_sm")
    doc = nlp("As vacinas protegeram pessoas vacinadas.")
    print("Lemas:", [(token.text, token.lemma_) for token in doc if not token.is_space])
except (ImportError, OSError) as erro:
    print("Lematização não executada: instale spaCy e o modelo pt_core_news_sm.")
    print(type(erro).__name__)
$py$,
     'Execute no nlp-service, que declara NLTK e spaCy em requirements.txt. Resultado esperado: pares de radicais RSLP; se pt_core_news_sm não estiver instalado, uma mensagem explícita em vez de lemas inventados. Instale o modelo conforme a documentação do projeto antes de repetir a parte de lematização.'),
    ('tokenizacao-stopwords', 4, 'Prática 1 — tokenizar e preservar grafia',
     'A primeira prática começa com o texto de uma manchete e torna visíveis as escolhas de segmentação. Guarde a versão original para comparação e teste pontuação, acentos e compostos.',
     $py$import re

texto = "Covid-19: São Paulo investiga casos; vacinação não foi interrompida."
tokens = re.findall(r"[^\W\d_]+", texto.casefold(), flags=re.UNICODE)
print(len(tokens), tokens)$py$,
     'Instruções: rode o código, marque cada token que veio de um nome próprio ou termo composto e proponha uma regra alternativa para COVID-19. Resultado esperado: 9 tokens; “covid” é extraído e o dígito 19 não aparece, enquanto “são” e “vacinação” mantêm acentos. Explique como isso afeta buscas por siglas e datas.'),
    ('tokenizacao-stopwords', 5, 'Prática 2 — revisar stopwords pelo objetivo',
     'A segunda prática compara duas tarefas com a mesma frase. A lista automática do serviço inclui palavras comuns; em cada estudo, revise-a com exemplos rotulados e verifique se termos de domínio ou negações foram removidos.',
     $py$import re

frase = "A matéria informa que não houve aumento de casos em Lins."
tokens = re.findall(r"[^\W\d_]+", frase.casefold(), flags=re.UNICODE)
stopwords_busca = {"a", "que", "de", "em", "matéria", "informa"}
stopwords_polaridade = {"a", "que", "de", "em"}  # deliberadamente preserva “não”
print("Busca:", [t for t in tokens if t not in stopwords_busca])
print("Polaridade:", [t for t in tokens if t not in stopwords_polaridade])$py$,
     'Instruções: compare as duas saídas. Resultado esperado: a lista de busca remove “matéria” e “informa”; a lista para polaridade mantém essas palavras e a negação “não”. Em ambas, “aumento”, “casos” e “Lins” permanecem. Acrescente candidatas e avalie manualmente o efeito.'),
    ('tokenizacao-stopwords', 6, 'Prática 3 — comparar stemming e lemas',
     'A última prática exige comparar a saída com formas conhecidas, incluindo plural, flexão verbal e acento. Um radical útil para agrupar formas não precisa ser uma palavra válida; o lema deve ser conferido no contexto e no modelo instalado.',
     $py$formas = ["caso", "casos", "vacinou", "vacinadas", "vacinação"]
try:
    from nltk.stem import RSLPStemmer
    stemmer = RSLPStemmer()
    print("Radicais RSLP:", [(f, stemmer.stem(f)) for f in formas])
except ModuleNotFoundError:
    print("Instale os requisitos de nlp-service para executar o RSLPStemmer.")
try:
    import spacy
    nlp = spacy.load("pt_core_news_sm")
    print("Lemas:", [(t.text, t.lemma_) for t in nlp("casos vacinadas vacinou")])
except (ImportError, OSError):
    print("Modelo pt_core_news_sm indisponível; não há lemas nesta execução.")$py$,
     'Instruções: execute, compare formas agrupadas pelo radical e, se disponível, pelos lemas. Resultado esperado: RSLP fornece reduções dependentes de regra; o resultado pode não ser palavra de dicionário. Sem o modelo spaCy, a saída informa indisponibilidade. Entregável: tabela com forma, radical, lema (quando calculado) e um erro observado.'),
    ('conceitos-iniciais', 7, 'Fontes do corpus de aula',
     'O corpus didático fornecido contém reportagens de veículos diferentes, registros locais de Lins e períodos diversos. O PDF de referência lista afirmações com fontes declaradas e também alerta para atualizações e revisões. Use os arquivos como materiais de prática; para conclusões factuais, procure a publicação original.', '',
     'Compare duas manchetes da mesma semana e duas de anos diferentes. Resultado esperado: uma nota curta sobre diferenças de vocabulário, veículo e período, acompanhada de URLs e sem generalização para a população.'),
    ('tokenizacao-stopwords', 7, 'Particularidades do português brasileiro',
     'Acentos, contrações, flexões, clíticos, nomes próprios e termos compostos influenciam segmentação e busca. Palavras como “caso/casos” têm flexão; “não” muda polaridade; “São Paulo” é uma entidade com duas palavras; “COVID-19” combina letras, hífen e dígitos. Uma regex pode ser suficiente para uma contagem inicial, não para todos os usos.', '',
     'Monte seis exemplos do corpus contendo acentos, contração, nome próprio, negação, sigla ou hífen e plural. Resultado esperado: uma tabela com o texto original, tokens produzidos, distinção preservada/perdida e regra que você alteraria.')
), module_lessons AS (
    SELECT l.id, s.* FROM section_seed s JOIN lessons l ON l.slug = s.lesson_slug
)
INSERT INTO lesson_sections (lesson_id, order_index, title, content_md, python_code, exercise_md)
SELECT id, order_index, title, content_md, python_code, exercise_md FROM module_lessons
ON CONFLICT (lesson_id, order_index) DO UPDATE SET
    title = EXCLUDED.title, content_md = EXCLUDED.content_md,
    python_code = EXCLUDED.python_code, exercise_md = EXCLUDED.exercise_md;

-- Preserve as questões já publicadas, atribuindo slugs estáveis para que o conteúdo
-- restante possa ser completado por upsert no formato que a Área do Aluno já consome.
UPDATE questions q SET question_slug = CASE
    WHEN q.statement LIKE 'Qual é a principal diferença entre dados estruturados%' THEN 'structured-vs-unstructured'
    WHEN q.statement LIKE 'Qual sequência descreve melhor um fluxo de mineração%' THEN 'pipeline-order'
    WHEN q.statement LIKE 'Uma contagem maior de um termo em um mês%' THEN 'counts-and-sampling'
    WHEN q.statement LIKE 'Para comparar a presença de um termo em dois corpora%' THEN 'relative-frequency'
    WHEN q.statement = 'Qual é a finalidade da tokenização?' THEN 'tokenization-purpose'
    WHEN q.statement LIKE 'Por que remover “não” pode prejudicar%' THEN 'negation-preservation'
    WHEN q.statement LIKE 'Qual afirmação diferencia corretamente stemming%' THEN 'stemming-vs-lemmatization'
    WHEN q.statement LIKE 'Como tratar acentos na normalização em português%' THEN 'preserve-pt-br-diacritics'
    ELSE q.question_slug END
FROM quizzes z
WHERE z.id = q.quiz_id AND (
    (z.slug = 'intro-mining-check' AND q.statement LIKE 'Qual é a principal diferença entre dados estruturados%') OR
    (z.slug = 'intro-mining-check' AND q.statement LIKE 'Qual sequência descreve melhor um fluxo de mineração%') OR
    (z.slug = 'intro-mining-check' AND q.statement LIKE 'Uma contagem maior de um termo em um mês%') OR
    (z.slug = 'intro-mining-check' AND q.statement LIKE 'Para comparar a presença de um termo em dois corpora%') OR
    (z.slug = 'fundamentos-pln-final' AND q.statement = 'Qual é a finalidade da tokenização?') OR
    (z.slug = 'fundamentos-pln-final' AND q.statement LIKE 'Por que remover “não” pode prejudicar%') OR
    (z.slug = 'fundamentos-pln-final' AND q.statement LIKE 'Qual afirmação diferencia corretamente stemming%') OR
    (z.slug = 'fundamentos-pln-final' AND q.statement LIKE 'Como tratar acentos na normalização em português%')
);

-- Libera os índices antigos antes de atribuir a ordem didática 1–40, pois há
-- unicidade por quiz e uma atualização direta poderia colidir durante o upsert.
UPDATE questions q SET order_index = 1000000 + q.id
FROM quizzes z
WHERE z.id = q.quiz_id AND z.slug IN ('intro-mining-check', 'fundamentos-pln-final');

WITH question_seed(quiz_slug, question_slug, order_index, statement, options_json, correct_option, explanation) AS (
    VALUES
    ('intro-mining-check','structured-vs-unstructured',1,'Qual é a principal diferença entre dados estruturados e textos não estruturados?','["Textos não estruturados já possuem colunas e tipos numéricos definidos.","Textos não estruturados não seguem um esquema rígido de tabela e exigem preparação para muitas análises.","Dados estruturados não podem ser analisados por algoritmos computacionais.","Textos não estruturados não contêm metadados como data ou fonte."]'::jsonb,1,'Textos livres variam em forma e não obedecem necessariamente a colunas fixas; metadados podem acompanhá-los.'),
    ('intro-mining-check','pipeline-order',2,'Qual sequência descreve melhor um fluxo de mineração de texto?','["Escolher o modelo, descartar a coleta e apresentar o resultado.","Definir pergunta, selecionar e documentar documentos, preparar, representar, analisar e avaliar.","Remover números e executar qualquer algoritmo, sem inspecionar a saída.","Contar palavras e generalizar diretamente para a população."]'::jsonb,1,'A análise começa com uma pergunta e inclui coleta, preparação, representação e avaliação.'),
    ('intro-mining-check','counts-and-sampling',3,'Um termo aparece mais vezes em um mês do corpus. O que essa diferença permite concluir diretamente?','["Que toda a população usou mais o termo naquele mês.","Que os documentos coletados contêm mais ocorrências, devendo-se avaliar volume e composição do corpus.","Que o evento descrito pelo termo aumentou na mesma proporção.","Que o modelo identificou corretamente o sentido de cada ocorrência."]'::jsonb,1,'Contagens descrevem os textos observados; tamanho, seleção e contexto influenciam a comparação.'),
    ('intro-mining-check','relative-frequency',4,'Para comparar presença de um termo em corpora com volumes diferentes, qual medida ajuda a tornar o denominador explícito?','["A contagem absoluta, sem considerar o total.","A frequência relativa, dividindo pela quantidade definida de tokens ou documentos.","A quantidade de veículos, sem contar os textos.","O tamanho médio das manchetes, sem relacioná-lo ao termo."]'::jsonb,1,'A frequência relativa relaciona a contagem a um total declarado; escolha tokens ou documentos conforme a pergunta.'),
    ('intro-mining-check','corpus-definition',5,'O que melhor define um corpus em uma análise textual?','["Todo texto existente sobre um assunto.","Uma coleção de documentos selecionada segundo critérios registrados para uma pergunta.","Um algoritmo que transforma palavras em números.","Uma tabela de resultados sem os documentos de origem."]'::jsonb,1,'Um corpus é uma coleção delimitada e documentada, não necessariamente todo o material existente.'),
    ('intro-mining-check','unit-of-analysis',6,'Uma pesquisa conta manchetes. Qual é a unidade de análise nesse desenho?','["Cada manchete incluída.","Cada leitor dos jornais.","Cada palavra do dicionário português.","Cada município mencionado, mesmo que não esteja no corpus."]'::jsonb,0,'A unidade é o objeto contado ou comparado; neste caso, cada manchete.'),
    ('intro-mining-check','structured-metadata',7,'Em uma notícia com campos de data e veículo e um corpo em texto livre, como classificar esses elementos?','["Data e veículo são metadados estruturados; o corpo é texto não estruturado.","Todos são não estruturados porque pertencem a uma notícia.","O corpo é estruturado porque contém frases.","Data é texto livre e o corpo é uma tabela relacional."]'::jsonb,0,'Campos com formato definido podem ser estruturados mesmo quando associados a um documento textual.'),
    ('intro-mining-check','research-question',8,'Qual pergunta delimita melhor uma análise de manchetes do corpus fornecido?','["O que a COVID-19 significa para todos?","Quais termos de prevenção aparecem nas manchetes selecionadas de fevereiro a março de 2020?","As notícias são boas ou ruins?","Qual texto conta a verdade sobre a pandemia?"]'::jsonb,1,'Tema, fonte documental e período tornam a pergunta investigável no corpus.'),
    ('intro-mining-check','inclusion-criteria',9,'Por que registrar critérios de inclusão e exclusão de documentos?','["Para tornar transparente qual material pode sustentar a análise.","Para garantir que o resultado seja causal.","Para impedir revisões no corpus.","Para substituir a inspeção de qualidade."]'::jsonb,0,'Critérios permitem entender a cobertura e reproduzir a composição do corpus.'),
    ('intro-mining-check','source-diversity',10,'O corpus mistura reportagens nacionais, notícias locais e diferentes veículos. Qual é a prática adequada?','["Ignorar fonte e local, pois texto é sempre comparável.","Registrar veículo, gênero, período e recorte e considerar como essas diferenças afetam resultados.","Assumir que cada veículo publicou a mesma quantidade.","Remover todas as matérias locais antes de ler."]'::jsonb,1,'Fonte e recorte podem alterar vocabulário e cobertura; devem ser documentados e considerados.'),
    ('intro-mining-check','duplicate-effect',11,'Como cópias da mesma notícia podem afetar contagens no corpus?','["Podem dar peso excessivo ao conteúdo repetido.","Sempre corrigem sub-representação.","Transformam o texto em dado estruturado.","Eliminam diferenças entre veículos."]'::jsonb,0,'Duplicatas podem inflar frequências e fazer uma mensagem parecer mais recorrente.'),
    ('intro-mining-check','exact-dedup-limit',12,'O que uma deduplicação por igualdade exata pode deixar passar?','["Cópias byte a byte idênticas.","Republicações editadas e paráfrases que diferem em alguns trechos.","Registros com o mesmo texto normalizado.","Linhas literalmente repetidas."]'::jsonb,1,'A igualdade exata não detecta necessariamente textos alterados ou reescritos.'),
    ('intro-mining-check','representation-purpose',13,'Por que representar textos como contagens ou vetores antes de aplicar muitos algoritmos?','["Porque algoritmos precisam de uma representação numérica definida.","Porque a representação prova o sentido real das frases.","Porque ela remove a necessidade de escolher uma pergunta.","Porque todo vetor preserva a ordem e a ironia automaticamente."]'::jsonb,0,'Representações numéricas permitem operações computacionais, mas podem perder aspectos do texto.'),
    ('intro-mining-check','frequency-limit',14,'O que a contagem simples de palavras não captura por si só?','["A quantidade de ocorrências do token contado.","A ordem, a ironia e o contexto da frase.","O total de tokens após a regra escolhida.","A diferença entre dois números de contagem."]'::jsonb,1,'Contagem de palavras não representa automaticamente ordem, ironia ou contexto.'),
    ('intro-mining-check','context-dependence',15,'Uma mesma palavra pode ter sentidos diferentes em reportagens distintas. Qual é a consequência?','["Contagem de frequência pode juntar usos diferentes sem distingui-los.","A palavra deve ser sempre removida.","A análise passa a provar intenção editorial.","Todo uso tem necessariamente o mesmo sentido."]'::jsonb,0,'A frequência agrega formas iguais e não desambigua sentidos sem contexto ou método adicional.'),
    ('intro-mining-check','covid-corpus-use',16,'Qual uso dos arquivos fornecidos é adequado para uma aula de mineração de texto?','["Comparar manchetes por período e veículo, documentando o recorte.","Tomar todas as frases compiladas como amostra representativa do Brasil.","Tratar cada afirmação sobre saúde como confirmada sem abrir a fonte.","Inferir causalidade entre manchetes e números de casos."]'::jsonb,0,'Os materiais permitem exercícios de corpus; não garantem representatividade nem verificação automática das alegações.'),
    ('intro-mining-check','source-verification',17,'O PDF de referência atribui uma afirmação a uma instituição. O que fazer antes de usá-la como evidência factual?','["Confirmar a publicação original, a data e a definição do indicador.","Usar a atribuição como prova suficiente.","Substituir a fonte por uma manchete semelhante.","Ignorar período e metodologia se o número parecer plausível."]'::jsonb,0,'A fonte primária, a data de atualização e a definição operacional precisam ser verificadas.'),
    ('intro-mining-check','temporal-coverage',18,'Por que comparar um corpus de 2020 com um de 2026 exige atenção ao período?','["Vocabulário, contexto, fontes e práticas de publicação podem ter mudado.","Textos de anos diferentes não podem ser tokenizados.","A data torna a contagem automaticamente causal.","O período não pode ser guardado como metadado."]'::jsonb,0,'Mudanças temporais de contexto e cobertura podem explicar diferenças além do tema pesquisado.'),
    ('intro-mining-check','evaluation',19,'O que significa avaliar uma etapa de classificação textual?','["Comparar suas saídas com critérios ou exemplos de referência adequados à tarefa.","Contar quantas linhas de código foram executadas.","Escolher sempre o modelo com mais parâmetros.","Assumir acerto porque o resultado parece coerente."]'::jsonb,0,'Avaliação confronta resultados com critérios definidos; aparência plausível não basta.'),
    ('intro-mining-check','iteration',20,'Uma inspeção revela que muitos registros não têm data. Qual resposta combina com um fluxo iterativo?','["Rever coleta ou critérios e registrar a decisão antes de comparar períodos.","Inventar datas para completar a tabela.","Ignorar o problema porque análise textual dispensa metadados.","Aumentar o número de tópicos do modelo."]'::jsonb,0,'Problemas de qualidade podem exigir retorno à coleta; dados ausentes não devem ser inventados.'),
    ('intro-mining-check','reproducibility',21,'Quais informações ajudam outra pessoa a reproduzir um recorte de corpus?','["Fontes, período, consulta ou critérios, data de coleta e transformações.","Somente o nome do algoritmo.","A cor do gráfico final.","Uma lista dos resultados sem os parâmetros."]'::jsonb,0,'Documentar proveniência e decisões torna o procedimento compreensível e reproduzível.'),
    ('intro-mining-check','privacy-minimization',22,'Ao coletar textos para um estudo, qual prática reduz riscos desnecessários?','["Coletar e expor identificadores pessoais mesmo quando não são necessários.","Minimizar dados pessoais, proteger os registros e verificar as condições de uso.","Assumir que todo conteúdo online pode ser redistribuído livremente.","Enviar os textos para qualquer serviço externo."]'::jsonb,1,'Minimização e proteção devem fazer parte do planejamento da coleta.'),
    ('intro-mining-check','bias-coverage',23,'Se quase todas as matérias do corpus vêm de um único veículo, qual limitação é mais direta?','["A cobertura pode refletir sobretudo as escolhas editoriais desse veículo.","As palavras deixam de ter frequência.","O corpus passa a representar automaticamente a população.","Não é possível registrar a fonte em metadados."]'::jsonb,0,'Concentração de fontes limita o alcance e pode introduzir viés de cobertura.'),
    ('intro-mining-check','correlation-causation',24,'Uma mudança de vocabulário ocorre no mesmo mês de uma mudança em casos notificados. O que se pode afirmar sem análise adicional?','["Uma mudança causou a outra.","As duas mudanças coincidiram no recorte observado; causalidade não foi estabelecida.","O vocabulário representa todas as pessoas.","A notificação foi medida diretamente pelas manchetes."]'::jsonb,1,'Coincidência temporal não demonstra causalidade nem transforma texto em medida epidemiológica.'),
    ('intro-mining-check','application-search',25,'Qual é uma aplicação compatível com mineração de texto?','["Agrupar documentos por vocabulário para facilitar exploração temática.","Determinar automaticamente a verdade de cada notícia.","Substituir a validação de dados oficiais.","Inferir diagnóstico clínico a partir de qualquer manchete."]'::jsonb,0,'Agrupamento e exploração temática são aplicações; verificação factual exige evidências próprias.'),
    ('intro-mining-check','application-monitoring',26,'Como uma equipe pode usar análise de termos em comunicados de saúde?','["Acompanhar quais temas aparecem nos documentos selecionados ao longo do tempo.","Medir diretamente a opinião de toda a população.","Prever exatamente o número de internações sem dados clínicos.","Eliminar a necessidade de ler amostras dos textos."]'::jsonb,0,'A análise pode monitorar temas no material coletado, respeitando o limite da cobertura.'),
    ('intro-mining-check','structured-comparison',27,'Qual pergunta é mais apropriada para combinar uma tabela epidemiológica com notícias?','["Como os termos das notícias variam por período junto às séries descritas, sem presumir causalidade?","Qual palavra causou cada internação?","As manchetes substituem a definição das variáveis da tabela?","Quantas pessoas pensaram exatamente o termo mais comum?"]'::jsonb,0,'A comparação pode explorar associação temporal, mas deve manter as medidas e inferências distintas.'),
    ('intro-mining-check','document-vs-token',28,'Se a equipe deseja saber quantas matérias mencionam “vacinação”, qual unidade deve contar?','["Documentos que contêm o termo, contando cada matéria no máximo uma vez.","Todas as ocorrências do termo, sem distinguir documento.","A quantidade de caracteres do termo.","O número de veículos na lista de fontes."]'::jsonb,0,'A pergunta é sobre matérias que mencionam o termo, portanto a unidade é o documento.'),
    ('intro-mining-check','normalization-comparison',29,'Ao comparar frequências de duas coleções de tamanhos diferentes, por que declarar o denominador usado?','["Para que a frequência relativa tenha interpretação e comparação reproduzíveis.","Para garantir a mesma quantidade de palavras em cada documento.","Para eliminar qualquer viés de seleção.","Para provar o significado de cada ocorrência."]'::jsonb,0,'A medida depende do que foi usado como total: tokens, documentos ou outra unidade.'),
    ('intro-mining-check','claim-vs-data',30,'O título de uma reportagem diz “casos aumentam”. Como o título deve ser usado num exercício de texto?','["Como texto publicado que contém uma alegação, distinta da série numérica que poderia verificá-la.","Como prova suficiente de que os casos aumentaram.","Como observação direta da população inteira.","Como substituto da data e da fonte."]'::jsonb,0,'Uma manchete é dado textual e também pode conter uma alegação a verificar em fonte apropriada.'),
    ('intro-mining-check','representativeness',31,'O corpus contém exatamente 50 matérias. O que esse tamanho garante?','["Representatividade nacional.","Apenas que o conjunto selecionado tem 50 matérias; representatividade depende do desenho de amostragem.","Ausência de duplicatas.","Equilíbrio entre anos e veículos."]'::jsonb,1,'O número de registros não garante cobertura equilibrada nem representatividade.'),
    ('intro-mining-check','genre-variation',32,'Por que boletins oficiais e reportagens podem produzir vocabulários diferentes?','["Têm propósitos, estrutura e público distintos.","Um dos gêneros não contém palavras.","A mineração transforma automaticamente os gêneros em iguais.","Só boletins podem ser incluídos em um corpus textual."]'::jsonb,0,'Gênero e finalidade influenciam escolhas lexicais e devem ser considerados na análise.'),
    ('intro-mining-check','metadata-linkage',33,'Por que manter cada texto ligado à sua URL e data?','["Para rastrear a origem, conferir contexto e formar recortes temporais.","Para que a URL seja contada como opinião.","Para dispensar o armazenamento do texto.","Para remover diferenças entre veículos."]'::jsonb,0,'Metadados de proveniência apoiam verificação, filtragem e reprodução.'),
    ('intro-mining-check','false-positive',34,'Um método identifica “positivo” numa frase “teste positivo, mas paciente estável”. Qual limitação pode explicar o erro?','["O método pode ignorar contexto e sentido específico do domínio.","A frase não contém tokens.","A palavra “positivo” sempre expressa sentimento favorável.","O erro ocorre porque textos não podem ser analisados."]'::jsonb,0,'Uma palavra pode ter sentido clínico ou contextual diferente de polaridade emocional.'),
    ('intro-mining-check','dashboard-interpretation',35,'Um painel mostra o termo mais frequente no corpus de notícias. Qual rótulo é mais rigoroso?','["Termo mais frequente nos documentos selecionados segundo a tokenização descrita.","Tema mais importante para a população brasileira.","Causa principal da pandemia.","Opinião predominante entre leitores."]'::jsonb,0,'O rótulo deve descrever o corpus e o procedimento, sem ampliar a conclusão.'),
    ('intro-mining-check','missing-data',36,'Como lidar com matérias sem data confiável numa comparação por ano?','["Separá-las ou excluí-las segundo regra explícita e registrar quantas ficaram de fora.","Atribuir a todas o ano mais frequente.","Usar a data de acesso como se fosse publicação.","Apagar a URL e conservar o ano presumido."]'::jsonb,0,'Uma regra documentada evita atribuir datas não verificadas.'),
    ('intro-mining-check','evaluation-sample',37,'Por que ler uma amostra dos documentos antes de confiar em uma lista de termos?','["Para verificar tokenização, conteúdo, duplicatas e erros de representação.","Para confirmar automaticamente todas as alegações factuais.","Para evitar definir critérios de inclusão.","Para substituir qualquer avaliação quantitativa."]'::jsonb,0,'Inspeção manual ajuda a detectar problemas que uma contagem agregada esconde.'),
    ('intro-mining-check','official-source-lag',38,'Uma fonte oficial informa mudança de periodicidade das notificações. O que isso implica para série temporal?','["Comparabilidade pode mudar; a periodicidade precisa ser anotada antes de interpretar tendências.","A série fica inválida em todos os períodos.","A frequência de palavras corrige automaticamente a mudança.","A periodicidade não afeta interpretação de números."]'::jsonb,0,'Mudanças no processo de coleta/notificação afetam comparação temporal e devem ser documentadas.'),
    ('intro-mining-check','ethical-publication',39,'Qual resultado é adequado publicar a partir de textos com dados pessoais desnecessários?','["Somente resultados agregados e protegidos, removendo identificadores não necessários.","Textos completos com nomes e contatos para facilitar auditoria pública.","Dados pessoais junto com previsões individuais.","Capturas de tela com identificadores porque o conteúdo era online."]'::jsonb,0,'A divulgação deve minimizar exposição de pessoas e seguir a finalidade do estudo.'),
    ('intro-mining-check','workflow-choice',40,'Depois de validar a pergunta, qual é o próximo passo típico antes de modelar?','["Definir e coletar um corpus adequado, com critérios e metadados.","Escolher o resultado esperado e ajustar os textos a ele.","Apagar os documentos originais.","Interpretar as conclusões antes de executar a análise."]'::jsonb,0,'Coleta e documentação precedem preparação, representação, análise e avaliação.'),
    ('fundamentos-pln-final','tokenization-purpose',1,'Qual é a finalidade da tokenização?','["Separar o texto em unidades, como palavras ou sentenças.","Traduzir automaticamente o texto.","Determinar se uma alegação é verdadeira.","Eliminar qualquer contexto linguístico."]'::jsonb,0,'Tokenização segmenta o texto em unidades para processamento posterior.'),
    ('fundamentos-pln-final','negation-preservation',2,'Por que remover “não” pode prejudicar uma análise de polaridade?','["A negação pode inverter ou modificar o sentido da frase.","Stopwords não podem ser usadas em português.","Tokens não têm ordem em nenhuma representação.","“Não” é sempre erro de digitação."]'::jsonb,0,'A negação altera o sentido e deve ser preservada quando relevante para a tarefa.'),
    ('fundamentos-pln-final','stemming-vs-lemmatization',3,'Qual afirmação diferencia corretamente stemming de lematização?','["Stemming reduz por regras e pode gerar radicais; lematização busca o lema linguístico.","Stemming sempre consulta um dicionário; lematização apenas corta sufixos.","São sinônimos perfeitos em qualquer ferramenta.","Ambos traduzem palavras para outro idioma."]'::jsonb,0,'Stemming é uma redução por regras; lematização procura uma forma lexical.'),
    ('fundamentos-pln-final','preserve-pt-br-diacritics',4,'Como tratar acentos na normalização em português brasileiro?','["Preservar por padrão e removê-los somente com justificativa e avaliação.","Remover sempre, sem avaliar a tarefa.","Converter todas as vogais acentuadas em números.","Eliminar palavras com acento."]'::jsonb,0,'A remoção de acentos pode perder distinções; preserve-os salvo necessidade avaliada.'),
    ('fundamentos-pln-final','token-boundary',5,'Com a regra do exemplo, que extrai sequências de letras e ignora dígitos e hífens, como “COVID-19” é segmentado?','["Como um token contendo letras, hífen e algarismos.","Como o token “covid”, sem capturar o número 19.","Como uma sentença completa.","Como dois tokens, “covid” e “dezenove”."]'::jsonb,1,'A expressão extrai sequências de letras e deixa os dígitos de fora; o termo não é preservado por inteiro.'),
    ('fundamentos-pln-final','casefold',6,'O que `casefold()` faz no exemplo de preparação?','["Converte texto para uma forma de caixa baixa adequada à comparação de texto.","Remove acentos e sinais de pontuação.","Transforma cada palavra em lema.","Apaga palavras repetidas do documento."]'::jsonb,0,'casefold unifica diferenças de maiúsculas/minúsculas; não executa lematização.'),
    ('fundamentos-pln-final','stopword-purpose',7,'Qual descrição de stopwords é mais precisa?','["Palavras sempre sem significado em qualquer contexto.","Palavras frequentemente filtradas para uma tarefa específica, após avaliar seu efeito.","Todas as palavras com acento.","Termos raros que não aparecem no corpus."]'::jsonb,1,'A utilidade da lista depende da pergunta e do domínio; não há lista universal.'),
    ('fundamentos-pln-final','task-specific-stopwords',8,'Uma lista de stopwords adequada para busca deve ser automaticamente reutilizada em análise de negação?','["Sim, listas são universais.","Não; em análise de negação, termos como “não” podem ser decisivos.","Sim, porque tokenização remove a ordem.","Não, porque nenhuma palavra portuguesa pode ser removida."]'::jsonb,1,'A lista deve ser revista por tarefa; remover negações pode inverter a interpretação.'),
    ('fundamentos-pln-final','portuguese-contractions',9,'O que uma contração como “do” pode representar para a tokenização?','["Uma forma contraída que pode ser mantida como token ou analisada em partes conforme a tarefa.","Uma entidade nomeada obrigatória.","Um radical produzido por stemming.","Uma palavra que não pode aparecer em português brasileiro."]'::jsonb,0,'Contrações agregam formas gramaticais; a segmentação depende do objetivo e do modelo.'),
    ('fundamentos-pln-final','plural-variation',10,'Por que “caso” e “casos” podem ser tratados de formas diferentes em um pipeline?','["São formas singular e plural que stemming ou lematização podem aproximar.","São necessariamente palavras sem relação.","A tokenização sempre converte ambas em “caso”.", "Acentos impedem que sejam processadas."]'::jsonb,0,'Flexões podem ser reduzidas por regras ou normalizadas para um lema, dependendo do método.'),
    ('fundamentos-pln-final','stem-output',11,'Um stemmer retorna “cas” para “casos”. Como interpretar essa saída?','["Como um radical de busca/comparação, que pode não ser palavra de dicionário.","Como o lema garantido da palavra.","Como uma correção ortográfica definitiva.","Como tradução para outra língua."]'::jsonb,0,'Radicais de stemming são resultados operacionais e podem não formar palavras válidas.'),
    ('fundamentos-pln-final','rslp-tool',12,'Qual ferramenta declarada no serviço do projeto é usada para stemming em português?','["RSLPStemmer do NLTK.","Uma função chamada `inventar_lema`.","O classificador de sentimentos do scikit-learn.","O leitor de PDF do spaCy."]'::jsonb,0,'O serviço tenta usar nltk.stem.RSLPStemmer; não é uma função inventada.'),
    ('fundamentos-pln-final','spacy-model-requirement',13,'O que é necessário para executar a lematização linguística do exemplo spaCy?','["O pacote spaCy e o modelo de português pt_core_news_sm carregável.","Somente uma expressão regular de letras.","Uma lista de palavras comuns sem modelo.","O pacote pandas, sem recursos de idioma."]'::jsonb,0,'A lematização depende do modelo de língua; a instalação de spaCy sozinha não o garante.'),
    ('fundamentos-pln-final','fallback-interpretation',14,'Se o modelo pt_core_news_sm não está instalado, o que faz o fallback atual de `nlp_engine.py`?','["Retorna tokens sem stopwords como lista de lemas, sem análise linguística.","Devolve os tokens restantes sem convertê-los em lemas linguísticos.","Baixa automaticamente o modelo.","Executa RSLP e chama os radicais de lemas."]'::jsonb,1,'O fallback usa os tokens restantes; ele não realiza lematização linguística.'),
    ('fundamentos-pln-final','accent-loss',15,'Qual risco há em remover diacríticos antes de analisar português?','["Grafias distintas podem se tornar indistinguíveis e nomes podem perder fidelidade.","Todas as palavras ficam lematizadas corretamente.","O texto deixa de ter tokenização possível.","O método passa a reconhecer negação automaticamente."]'::jsonb,0,'Retirar acentos pode colapsar distinções e prejudicar fidelidade de termos e nomes.'),
    ('fundamentos-pln-final','proper-names',16,'Qual cuidado se aplica ao nome próprio “São Paulo” em um corpus?','["Pode ser dividido em tokens, mas o nome como entidade e a informação geográfica devem ser preservados conforme a tarefa.","Deve ser removido como stopword em todos os estudos.","Deve ser convertido em dois radicais sem guardar o original.","Não pode ser representado em Python."]'::jsonb,0,'A segmentação palavra a palavra não deve apagar o valor do nome como expressão ou entidade.'),
    ('fundamentos-pln-final','punctuation',17,'O que a expressão regular de letras do exemplo faz com a pontuação?','["Inclui todos os sinais como parte dos tokens.","Usa sinais como separadores e retorna sequências de letras.","Converte pontuação em lemas.","Remove sentenças inteiras que contêm vírgulas."]'::jsonb,1,'A regex encontra sequências de letras; pontuação não é incluída nos tokens retornados.'),
    ('fundamentos-pln-final','numbers',18,'Se a análise usa datas, por que uma regex que descarta dígitos pode ser inadequada?','["Ela perde componentes numéricos importantes da data.","Datas não podem ser analisadas por computador.","A regex converte datas em stopwords.","Os dígitos sempre representam ruído sem valor."]'::jsonb,0,'A regra do exemplo exclui números; outra pergunta pode exigir tokens numéricos.'),
    ('fundamentos-pln-final','normalization-order',19,'Por que manter o texto original ao normalizar?','["Para comparar transformações, auditar decisões e recuperar detalhes descartados.","Para impedir que o texto seja processado.","Para que stopwords sejam aplicadas automaticamente.","Para duplicar a pontuação no corpus."]'::jsonb,0,'Guardar a fonte permite avaliar o efeito das transformações e revisar erros.'),
    ('fundamentos-pln-final','unicode-regex',20,'Qual é a vantagem de usar uma regra Unicode para letras em português?','["Ela pode reconhecer letras acentuadas em vez de restringir-se ao alfabeto ASCII básico.","Ela traduz palavras para português.","Ela remove a necessidade de avaliar hífens e números.","Ela converte toda palavra em lema."]'::jsonb,0,'Uma classe Unicode de letras permite incluir caracteres acentuados usados em português.'),
    ('fundamentos-pln-final','stopword-domain',21,'Por que palavras como “caso”, “positivo” e “teste” exigem cuidado em textos de saúde?','["Podem ter valor temático ou sentido específico do domínio.","São sempre artigos e preposições.","O RSLP só aceita palavras inglesas.","Não podem aparecer após tokenização."]'::jsonb,0,'Termos comuns em geral podem ser informativos num domínio; avalie sua função.'),
    ('fundamentos-pln-final','negation-example',22,'Na frase “não houve aumento de casos”, qual informação se perde ao remover “não”?','["A polaridade da afirmação sobre aumento.","A data de publicação.","A segmentação da palavra “casos”.","O idioma do texto."]'::jsonb,0,'A remoção apaga a negação e pode inverter a leitura da frase.'),
    ('fundamentos-pln-final','token-vs-sentence',23,'Qual alternativa descreve uma tokenização por sentença?','["Dividir o documento em frases, em vez de palavras.","Reduzir cada forma a um radical.","Remover palavras frequentes.","Converter frases em linhas de banco sem segmentação."]'::jsonb,0,'A unidade de tokenização pode ser a sentença; a escolha depende da tarefa.'),
    ('fundamentos-pln-final','stemming-consistency',24,'Por que inspecionar saídas do stemmer com palavras do corpus?','["Para perceber cortes inesperados e o impacto sobre termos relevantes.","Para garantir que todo radical exista no dicionário.","Para transformar o stemmer em lematizador.","Para evitar definir uma tarefa."]'::jsonb,0,'A inspeção revela como as regras afetam vocabulário e erros possíveis.'),
    ('fundamentos-pln-final','lemmatization-context',25,'Por que lematização pode depender da frase e da classe gramatical?','["A forma de base pode variar com função e contexto morfológico.","Lemas são sempre iguais às letras iniciais.","O algoritmo usa apenas o tamanho da palavra.","A classe gramatical é uma stopword."]'::jsonb,0,'Análise linguística e contexto ajudam a escolher o lema correto.'),
    ('fundamentos-pln-final','model-version',26,'O que documentar para que outra pessoa interprete resultados de lematização?','["Modelo e versão usados, texto de entrada e eventuais fallbacks.","Apenas a cor do terminal.","O nome de um autor de notícia.","Somente o total de artigos do corpus."]'::jsonb,0,'A saída depende do modelo; registrar versão e fallback ajuda a reproduzir e avaliar.'),
    ('fundamentos-pln-final','pipeline-trace',27,'Qual comparação ajuda a avaliar uma normalização?','["Texto original e texto/tokenização após cada transformação relevante.","Somente a saída final do algoritmo.","Uma frase diferente criada depois da análise.","A lista de usuários da plataforma."]'::jsonb,0,'Comparar antes e depois torna perdas e mudanças observáveis.'),
    ('fundamentos-pln-final','accent-vs-case',28,'Qual transformação unifica “VACINAÇÃO” e “vacinação” sem remover o acento?','["Converter para minúsculas mantendo os caracteres acentuados.","Remover todas as vogais.","Aplicar stemming antes de ler o texto.","Trocar cada letra por um número aleatório."]'::jsonb,0,'Casefold reduz diferenças de caixa sem exigir remoção de diacríticos.'),
    ('fundamentos-pln-final','compound-expression',29,'Como tratar “COVID-19” numa tarefa de busca por variantes da expressão?','["Escolher e documentar tokenização que preserve ou reconstrua a expressão, testando hífen e dígitos.","Assumir que toda regex de letras preserva o termo completo.","Remover sempre a expressão como stopword.","Transformar o hífen em lema."]'::jsonb,0,'Termos alfanuméricos compostos exigem regra alinhada à consulta e validação.'),
    ('fundamentos-pln-final','clitics',30,'Por que clíticos e formas pronominais podem ser um desafio de tokenização em português?','["A segmentação ou associação ao verbo pode variar e afetar a unidade desejada.","Não existem em português brasileiro.","São sempre nomes de municípios.","São removidos por casefold."]'::jsonb,0,'Clíticos podem exigir tratamento linguístico específico, além de divisão por espaços.'),
    ('fundamentos-pln-final','stemming-not-translation',31,'O que stemming não faz?','["Traduzir uma palavra para outra língua.","Reduzir certas terminações segundo regras.","Agrupar algumas formas parecidas.","Gerar uma forma que pode não ser palavra completa."]'::jsonb,0,'Stemming reduz formas morfológicas; não é tradução.'),
    ('fundamentos-pln-final','stopword-review',32,'Qual método simples ajuda a revisar uma lista de stopwords?','["Testar frases representativas da tarefa e inspecionar o que foi removido.","Remover toda palavra com mais de cinco letras.","Usar a mesma lista para qualquer idioma.","Evitar olhar os textos originais."]'::jsonb,0,'Exemplos da tarefa permitem ver se filtros removem informação essencial.'),
    ('fundamentos-pln-final','tokenization-limit',33,'Uma divisão por espaços trataria corretamente toda pontuação, URL e sigla?','["Sim, pois cada espaço marca sempre uma palavra linguística.","Não; pontuação, URLs e siglas exigem regras e revisão específicas.","Sim, desde que o texto esteja em minúsculas.","Não, porque texto nunca pode ser segmentado."]'::jsonb,1,'Espaços são um ponto de partida, mas não cobrem todos os limites de token.'),
    ('fundamentos-pln-final','pt-br-dialect',34,'O que fazer com abreviações ou variantes regionais encontradas em textos brasileiros?','["Inspecionar amostras e decidir se a tarefa requer normalização específica, mantendo registro da regra.","Apagar todas as formas locais sem verificação.","Assumir que o modelo padrão sempre as interpreta corretamente.","Converter para inglês antes de contar."]'::jsonb,0,'Variação regional pode ser informativa; normalizar exige critério e documentação.'),
    ('fundamentos-pln-final','api-vs-example',35,'Qual endpoint do serviço FastAPI executa o pré-processamento e retorna as etapas aplicadas?','["/analyze/preprocess","/analyze/frequency","/analyze/tfidf","/analyze/sentiment"]'::jsonb,0,'O endpoint `/analyze/preprocess` chama o pré-processamento implementado em nlp_engine.py.'),
    ('fundamentos-pln-final','regex-vs-linguistic',36,'Qual é uma diferença importante entre regex de letras e um tokenizador linguístico?','["A regex aplica padrões de caracteres; um tokenizador linguístico pode usar regras/modelo de idioma.","A regex sempre entende contexto melhor que modelos.","O tokenizador linguístico não produz tokens.","Ambos lematizam obrigatoriamente."]'::jsonb,0,'Regex define fronteiras por caracteres; ferramentas linguísticas podem incorporar convenções e análise.'),
    ('fundamentos-pln-final','plural-lemmatization',37,'Se “casos” for lematizado corretamente no contexto nominal, qual forma de dicionário é esperada?','["caso","casos","casando","casual" ]'::jsonb,0,'Para o substantivo plural “casos”, o lema esperado é o singular “caso”.'),
    ('fundamentos-pln-final','uppercase-negation',38,'A palavra “NÃO” em maiúsculas deve ser tratada como diferente de “não” após casefold?','["Não; casefold torna a caixa comparável e preserva a palavra de negação.","Sim; letras maiúsculas não podem ser tokenizadas.","Sim; a versão maiúscula vira stopword automaticamente.","Não; casefold remove todos os espaços."]'::jsonb,0,'Casefold unifica a caixa; não deve remover a negação.'),
    ('fundamentos-pln-final','preprocessing-choice',39,'Qual sequência é uma escolha razoável antes de contar palavras de manchetes em português?','["Inspecionar, definir tokenização, normalizar caixa, revisar stopwords e conferir amostras.","Remover acentos, negações e números sempre, sem comparar resultados.","Lematizar sem modelo e chamar a saída de lema.","Aplicar stemming e descartar os textos originais."]'::jsonb,0,'A sequência explicita escolhas e inclui inspeção e revisão de efeitos.'),
    ('fundamentos-pln-final','output-interpretation',40,'Qual descrição é correta para comparar tokens, stems e lemas?','["Tokens são unidades segmentadas; stems são reduções por regras; lemas são formas lexicais estimadas por análise linguística.","Tokens, stems e lemas são sempre a mesma lista.","Stems são sempre palavras de dicionário e lemas são qualquer prefixo.","Lemas são traduções automáticas do texto."]'::jsonb,0,'Os três objetos têm objetivos distintos; stem não deve ser rotulado como lema.')
), resolved AS (
    SELECT s.*, q.id AS quiz_id, ((s.order_index - 1) % 4) AS target_option
    FROM question_seed s JOIN quizzes q ON q.slug = s.quiz_slug
)
INSERT INTO questions (quiz_id, question_slug, order_index, statement, options_json, correct_option, explanation, feedback_correct, feedback_incorrect)
SELECT quiz_id, question_slug, order_index, statement,
       jsonb_build_array(
           options_json -> ((correct_option - target_option + 4) % 4),
           options_json -> ((correct_option - target_option + 1 + 4) % 4),
           options_json -> ((correct_option - target_option + 2 + 4) % 4),
           options_json -> ((correct_option - target_option + 3 + 4) % 4)
       )::TEXT,
       target_option, explanation, explanation, explanation FROM resolved
ON CONFLICT (quiz_id, question_slug) DO UPDATE SET
    order_index = EXCLUDED.order_index,
    statement = EXCLUDED.statement,
    options_json = EXCLUDED.options_json,
    correct_option = EXCLUDED.correct_option,
    explanation = EXCLUDED.explanation,
    feedback_correct = EXCLUDED.feedback_correct,
    feedback_incorrect = EXCLUDED.feedback_incorrect;

UPDATE quizzes SET title = 'Quiz final: introdução à mineração de texto', min_score = 70, xp_reward = 50
WHERE slug = 'intro-mining-check';
UPDATE quizzes SET title = 'Quiz final: fundamentos de PLN em português brasileiro', min_score = 70, xp_reward = 50
WHERE slug = 'fundamentos-pln-final';
