-- O módulo 3 reaproveita a aula, o quiz e as quatro perguntas da V7.
-- O módulo 4 usa as mesmas tabelas e o sorteio configurado pela V8_9.

UPDATE modules SET description = 'Normalização Unicode, ruído, duplicatas, privacidade e auditoria de viés em textos sobre COVID-19.'
WHERE slug = 'preparacao-limpeza';

UPDATE modules SET description = 'Frequências, n-gramas, Bag of Words, TF-IDF e similaridade do cosseno em textos sobre COVID-19.'
WHERE slug = 'frequencia-representacao';

UPDATE lessons SET
    title = 'Limpeza e qualidade de dados textuais',
    objectives = 'Normalizar texto Unicode, separar ruído de evidência, deduplicar com rastreabilidade e auditar privacidade e cobertura.',
    concept_md = 'A preparação é orientada pela pergunta. Menus repetidos atrapalham a contagem temática, enquanto endereços públicos ajudam a verificar fontes. NFC e remoção de diacríticos são transformações diferentes.',
    algorithm_md = 'Separe texto e metadados, normalize uma cópia, agrupe duplicatas por chave conservadora, revise casos próximos e compare perdas por fonte e período.',
    covid_example_md = 'Os exemplos usam boletins sintéticos inspirados no contexto da COVID-19 em Lins. A mudança de 12 para 21 casos ilustra uma revisão que deve permanecer identificável.',
    interpretation_md = 'Inspecione falsos descartes e resíduos. Uma perda maior em boletins municipais pode mudar a composição do corpus e distorcer comparações.',
    references_md = 'Unicode Standard Annex #15, Unicode Normalization Forms. Jurafsky e Martin, Speech and Language Processing, capítulos sobre pré-processamento.'
WHERE slug = 'limpeza-e-qualidade'
  AND module_id = (SELECT id FROM modules WHERE slug = 'preparacao-limpeza');

INSERT INTO lessons (module_id, order_index, slug, title, objectives, concept_md, algorithm_md, covid_example_md, interpretation_md, references_md, published)
SELECT id, 1, 'representacao-covid', 'Representação de textos sobre COVID-19',
       'Comparar frequências e n-gramas, construir matrizes Bag of Words, calcular TF-IDF e interpretar similaridade do cosseno.',
       'N-gramas preservam adjacências locais. Bag of Words organiza contagens em colunas. TF-IDF repondera termos segundo sua distribuição no corpus. O cosseno mede o alinhamento de vetores no mesmo espaço.',
       'Defina tokens e documentos, ajuste o vocabulário, calcule frequências, aplique TF-IDF e compare vetores. Em avaliações, ajuste vocabulário e IDF nos dados de treino e reaproveite os parâmetros no teste.',
       'Boletins sintéticos sobre doses, reforço e leitos permitem distinguir contagem de termos, peso por raridade e sobreposição lexical.',
       'O resultado depende do corpus e da preparação. Em textos sobre COVID-19, inspecione negações, datas e números antes de interpretar similaridade como equivalência.',
       'Manning, Raghavan e Schütze, Introduction to Information Retrieval, capítulo 6. O laboratório FastAPI usa scikit-learn para TF-IDF e cosseno.', TRUE
FROM modules WHERE slug = 'frequencia-representacao'
ON CONFLICT (module_id, slug) DO NOTHING;

WITH section_seed(lesson_slug, order_index, title, content_md, python_code, exercise_md) AS (
    VALUES
    ('limpeza-e-qualidade', 1, 'Aula 1 — Normalização e ruído',
     'NFC padroniza composições Unicode equivalentes sem retirar diacríticos. Menus repetidos são ruído para análise temática. Em textos sintéticos sobre COVID-19, mantenha negações, números e siglas. Marque a URL no texto lexical e preserve a procedência em metadados controlados. Salve o bloco abaixo como um arquivo .py e execute com Python 3. Os exemplos do módulo usam apenas a biblioteca padrão.',
     $py$import re
import unicodedata

texto = "  Lins: na\u0303o houve aumento nos 12 casos. https://example.org/nota  "
limpo = unicodedata.normalize("NFC", texto)
limpo = re.sub(r"https?://\S+", "[URL]", limpo)
limpo = " ".join(limpo.split())
print(limpo)
assert limpo == "Lins: não houve aumento nos 12 casos. [URL]"$py$,
     'Prática 1 — Execute e compare com uma versão em minúsculas usando casefold(). Resultado esperado: “não”, “12” e [URL] sobrevivem à limpeza. Justifique quando guardar a URL original e compare “avó” e “avô” se os diacríticos forem removidos.'),
    ('limpeza-e-qualidade', 2, 'Aula 2 — Duplicatas e versões',
     'Agrupe pela chave normalizada e mantenha os IDs e as fontes de cada cópia. Semelhança aproximada ajuda a selecionar candidatos para revisão. Uma diferença em data, quantidade ou negação pode indicar uma atualização importante.',
     $py$from unicodedata import normalize

boletins = [("A", "Lins: 12 casos"), ("B", " Lins:  12 casos "), ("C", "Lins: 21 casos")]
grupos = {}
for identificador, texto in boletins:
    chave = " ".join(normalize("NFC", texto).split())
    grupos.setdefault(chave, []).append(identificador)
print(grupos)
assert grupos["Lins: 12 casos"] == ["A", "B"]
assert grupos["Lins: 21 casos"] == ["C"]$py$,
     'Prática 2 — Conte um representante por grupo, preservando os vínculos. Acrescente D, “Total de casos em Lins: 12”. Esperado: A/B juntos, C separado e D em um terceiro grupo para revisão. Confira data e fonte antes de vincular D.'),
    ('limpeza-e-qualidade', 3, 'Aula 3 — Privacidade e cobertura',
     'Minimize dados pessoais e restrinja o acesso às cópias sensíveis. Uma combinação de data, local e detalhes raros também pode identificar alguém. Meça o efeito dos filtros por fonte e período. Use exemplos sintéticos para compartilhar resultados.',
     $py$from collections import Counter
import re

registros = [("municipal", "    "), ("municipal", "Contato aluno@example.org"),
             ("estadual", "Boletim semanal"), ("estadual", "Resumo estadual")]
antes = Counter(fonte for fonte, _ in registros)
retidos = [(fonte, texto) for fonte, texto in registros if texto.strip()]
depois = Counter(fonte for fonte, _ in retidos)
for fonte, total in sorted(antes.items()):
    print(fonte, f"{depois[fonte] / total:.0%}")
exportacao = [re.sub(r"[\w.+-]+@[\w.-]+\.[a-zA-Z]{2,}", "[EMAIL]", texto)
             for _, texto in retidos]
print(exportacao)
assert "Contato [EMAIL]" in exportacao$py$,
     'Prática 3 — Calcule a retenção por fonte e inspecione a exportação. Esperado: estadual 100%, municipal 50% e [EMAIL] no lugar do endereço. Preencha o registro vazio com um boletim sintético e confira a retenção municipal de 100%. Explique como a perda desigual distorce comparações.'),
    ('representacao-covid', 1, 'Aula 1 — N-gramas e frequências',
     'Um n-grama reúne n tokens contíguos. Trigramas preservam expressões como dose de reforço. Conte dentro de cada documento, respeite limites de frase quando necessário e explicite o denominador de frequências relativas. Salve o bloco abaixo como um arquivo .py e execute com Python 3. Os exemplos do módulo usam apenas a biblioteca padrão.',
     $py$from collections import Counter

textos = ["dose de reforço dose", "dose de vacina"]
listas = [texto.split() for texto in textos]
unigramas = Counter(token for tokens in listas for token in tokens)
bigramas = Counter(par for tokens in listas for par in zip(tokens, tokens[1:]))
print(unigramas["dose"], sum(unigramas.values()), bigramas[("dose", "de")])
assert (unigramas["dose"], sum(unigramas.values()), bigramas[("dose", "de")]) == (3, 7, 2)$py$,
     'Prática 1 — Calcule a frequência relativa de dose e use zip(tokens, tokens[1:], tokens[2:]) para contar trigramas. Esperado: 3/7 ≈ 42,9% e “dose de reforço” uma vez. Explique por que concatenar os documentos produziria o bigrama artificial “dose dose”.'),
    ('representacao-covid', 2, 'Aula 2 — Bag of Words e TF-IDF',
     'A matriz de contagem tem uma linha por documento e uma coluna por termo. Aqui TF é a contagem bruta e o IDF suavizado é ln((1+N)/(1+DF)) + 1. DF conta documentos que contêm o termo. Os pesos abaixo são anteriores à normalização L2.',
     $py$from collections import Counter
from math import log

textos = ["dose dose boletim", "reforço boletim", "leitos boletim"]
contagens = [Counter(texto.split()) for texto in textos]
vocabulario = sorted(set().union(*(set(c) for c in contagens)))
matriz = [[c[termo] for termo in vocabulario] for c in contagens]
df = [sum(valor > 0 for valor in coluna) for coluna in zip(*matriz)]
idf = [log((1 + len(textos)) / (1 + valor)) + 1 for valor in df]
pesos = [[round(tf * peso, 3) for tf, peso in zip(linha, idf)] for linha in matriz]
print(vocabulario, matriz, pesos, sep="\n")
assert len(pesos[0]) == len(vocabulario)$py$,
     'Prática 2 — Reconstrua a primeira linha à mão. Esperado: colunas boletim, dose, leitos, reforço, contagens (1; 2; 0; 0) e pesos (1; 3,386; 0; 0). Troque “reforço boletim” por “dose boletim”. O peso de dose no primeiro texto cai para 2,575 porque DF aumenta de 1 para 2.'),
    ('representacao-covid', 3, 'Aula 3 — Similaridade e interpretação',
     'O cosseno divide o produto escalar pelo produto das normas. Para vetores não negativos e não nulos, varia entre 0 e 1. Vetores proporcionais têm cosseno 1. Um vetor vazio torna a medida matematicamente indefinida.',
     $py$from math import sqrt

# Colunas: dose, reforço, leitos
consulta = (2, 1, 0)
boletins = {"A": (4, 2, 0), "B": (1, 0, 1), "C": (0, 0, 3), "D": (0, 0, 0)}
for nome, vetor in boletins.items():
    produto = sum(x * y for x, y in zip(consulta, vetor))
    denominador = sqrt(sum(x * x for x in consulta) * sum(y * y for y in vetor))
    print(nome, round(produto / denominador, 3) if denominador else "sem comparação")$py$,
     'Prática 3 — Ordene os resultados. Esperado: A 1,000; B 0,632; C 0,000; D sem comparação. Compare também “houve aumento de casos” e “não houve aumento de casos”. Explique por que a alta sobreposição exige revisar negação, data e números antes de fundir boletins.')
)
INSERT INTO lesson_sections (lesson_id, order_index, title, content_md, python_code, exercise_md)
SELECT l.id, s.order_index, s.title, s.content_md, s.python_code, s.exercise_md
FROM section_seed s JOIN lessons l ON l.slug = s.lesson_slug
JOIN modules m ON m.id = l.module_id
WHERE m.slug IN ('preparacao-limpeza', 'frequencia-representacao')
ON CONFLICT (lesson_id, order_index) DO UPDATE SET
    title = EXCLUDED.title,
    content_md = EXCLUDED.content_md,
    python_code = EXCLUDED.python_code,
    exercise_md = EXCLUDED.exercise_md;

INSERT INTO quizzes (module_id, lesson_id, slug, title, min_score, xp_reward)
SELECT l.module_id, l.id, 'representacao-covid-final', 'Quiz final: frequência e representação', 70, 50
FROM lessons l JOIN modules m ON m.id = l.module_id
WHERE l.slug = 'representacao-covid' AND m.slug = 'frequencia-representacao'
ON CONFLICT (slug) DO NOTHING;

WITH question_seed(quiz_slug, question_slug, order_index, statement, options_json, correct_option, explanation) AS (
    VALUES
    ('limpeza-textual-final', 'nfc', 5, 'Qual regra iguala as duas composições Unicode de “não” preservando o acento?', '["Remover diacríticos","NFC","Compactar espaços","Converter para ASCII"]', 1, 'NFC unifica formas canonicamente equivalentes sem apagar o til.'),
    ('limpeza-textual-final', 'colisao', 6, 'Qual par pode colidir se todos os diacríticos forem removidos?', '["UTI e UBS","caso e casos","dose e doses","avó e avô"]', 3, 'Os acentos distinguem avó e avô, que viram avo.'),
    ('limpeza-textual-final', 'caixa', 7, 'Quando preservar maiúsculas na cópia de análise?', '["Ao estudar siglas e nomes próprios","Ao medir apenas quebras de linha","Ao calcular o tamanho do arquivo","Ao substituir e-mails"]', 0, 'A caixa pode ajudar a distinguir siglas ou nomes em contexto.'),
    ('limpeza-textual-final', 'menu', 8, 'Qual evidência aponta texto de navegação extraído junto ao boletim?', '["O mesmo tema aparece no corpo das notas","Duas notas citam Lins","O mesmo menu aparece fora do artigo em todas as páginas","Os boletins têm datas"]', 2, 'O bloco de navegação repetido está fora do conteúdo editorial.'),
    ('limpeza-textual-final', 'limites', 9, 'Que saída evita juntar palavras ao extrair dois parágrafos HTML?', '["“vacina leitos”","“vacinaleitos”","“vacina/leitos”","“vacina”"]', 0, 'Separar blocos com espaço preserva os limites entre palavras.'),
    ('limpeza-textual-final', 'ocr', 10, 'O OCR leu “0 casos” onde a imagem pode dizer “8 casos”. O que fazer?', '["Trocar todos os zeros por oitos","Retirar os números","Escolher o valor mais frequente","Conferir no documento original"]', 3, 'A imagem original é a evidência para resolver a leitura ambígua.'),
    ('limpeza-textual-final', 'encoding', 11, 'O que investigar quando “vacinação” vira “vacinaÃ§Ã£o” na importação?', '["Distribuição de classes","Limiar de similaridade","Codificação usada na leitura","Ordem dos boletins"]', 2, 'A sequência é um indício de decodificação com codificação incompatível.'),
    ('limpeza-textual-final', 'espaco', 12, 'Qual efeito se espera ao trocar espaços consecutivos por um único espaço?', '["Fundir palavras separadas","Igualar chaves que diferem só no espaçamento","Remover sinais de pontuação","Corrigir erros de OCR"]', 1, 'A regra compacta espaços mantendo um separador entre palavras.'),
    ('limpeza-textual-final', 'vazio', 13, 'Após strip(), o corpo está vazio e o título existe. Como registrar?', '["Copiar o título para o corpo e marcar completo","Marcar corpo ausente e manter o título em campo próprio","Tratar como zero casos","Usar o corpo do boletim anterior"]', 1, 'Campos ausentes precisam ser distintos de texto observado ou contagem zero.'),
    ('limpeza-textual-final', 'negacao', 14, 'Que token distingue “houve alta” de “não houve alta”?', '["houve","alta","Os dois textos têm os mesmos tokens","não"]', 3, 'O marcador de negação muda o sentido do enunciado.'),
    ('limpeza-textual-final', 'numeric', 15, 'Ao estudar revisões de boletins, o que deve sobreviver em “12 casos, revistos para 21”?', '["Os dois valores e sua relação","Apenas a palavra casos","O menor valor","A média dos valores"]', 0, 'A mudança e sua direção fazem parte da atualização.'),
    ('limpeza-textual-final', 'hifen', 16, 'Por que manter o hífen em COVID-19 numa busca literal?', '["Todo hífen é parte de uma URL","O hífen identifica a fonte","O termo consultado inclui o hífen","Hífens removem duplicatas"]', 2, 'A forma pesquisada deve continuar recuperável.'),
    ('limpeza-textual-final', 'hashtag', 17, 'Qual regra preserva informação ao estudar campanhas por hashtag?', '["Reter o marcador e o conteúdo da hashtag","Descartar qualquer token iniciado por #","Trocar todas por um ponto","Reter somente o caractere #"]', 0, 'A hashtag completa identifica a campanha e seu uso como marcador.'),
    ('limpeza-textual-final', 'url-marker', 18, 'Para contar quantas referências há sem contar palavras dos endereços, use o quê?', '["Um marcador por documento","O domínio como única palavra do texto","Nenhum marcador","Um marcador por URL"]', 3, 'Uma substituição por endereço preserva o número de referências.'),
    ('limpeza-textual-final', 'url-origem', 19, 'Qual dado auxilia a localizar a página de origem depois de mascarar links no texto?', '["Frequência de [URL]","Tamanho do texto limpo","URL pública da fonte em metadados","Índice do primeiro token"]', 2, 'O endereço de procedência permite consultar a página original.'),
    ('limpeza-textual-final', 'query', 20, 'Uma URL contém um token de sessão. O que exportar para rastreio público?', '["URL integral","Endereço público sanitizado","Token em uma coluna de acesso público","Histórico de sessão"]', 1, 'O endereço sanitizado guarda a referência sem expor a credencial.'),
    ('limpeza-textual-final', 'versao', 21, 'A nota posterior corrige 12 casos para 21. Como tratar os registros?', '["Manter somente o primeiro texto","Preservar as duas versões com vínculo","Agrupar como cópia pela coincidência do título","Substituir os números por zeros"]', 1, 'O vínculo conserva a sequência e o conteúdo da correção.'),
    ('limpeza-textual-final', 'republicacao', 22, 'Se a pergunta é sobre canais de divulgação, como tratar cópias da mesma nota?', '["Contar apenas o texto e descartar canais","Manter só publicações mais longas","Fundir canais com nomes parecidos","Contar canais distintos vinculados à nota"]', 3, 'A republicação é evidência de circulação quando o canal é a unidade.'),
    ('limpeza-textual-final', 'metadados', 23, 'Que dado manter ao escolher um representante de A/B para contagem lexical?', '["IDs e fontes de A e B associados ao grupo","Somente o comprimento de A","Somente a média das datas","Uma cópia do título sem vínculo"]', 0, 'A associação preserva a origem das cópias e permite auditoria.'),
    ('limpeza-textual-final', 'threshold', 24, 'Como escolher um limiar para sinalizar duplicatas aproximadas?', '["Usar o mesmo número em todo corpus","Escolher o maior valor observado","Revisar pares rotulados, incluindo versões corrigidas","Usar a quantidade de fontes"]', 2, 'Pares avaliados mostram falsos agrupamentos e cópias perdidas.'),
    ('limpeza-textual-final', 'split', 25, 'Onde colocar republicações conhecidas antes de avaliar um classificador?', '["No mesmo conjunto, por grupo","Uma cópia em cada conjunto","A mais curta no teste em todo caso","A primeira no treino e as demais na validação"]', 0, 'Agrupar evita que o teste contenha cópias dos dados vistos no treino.'),
    ('limpeza-textual-final', 'hash', 26, 'Que problema tem um hash do texto bruto como única chave?', '["Toda paráfrase tem o mesmo hash","Ele apaga as fontes do banco","Ele corrige a codificação automaticamente","Variações de espaços geram chaves diferentes"]', 3, 'A mudança do conteúdo de entrada produz normalmente outro hash.'),
    ('limpeza-textual-final', 'mascara', 27, 'Qual saída minimiza exposição em “Contato aluno@example.org”?', '["Contato aluno@example.org","Contato aluno@","Contato [EMAIL]","Contato example.org e nome de usuário"]', 2, 'O marcador mantém a função textual do campo sem o endereço.'),
    ('limpeza-textual-final', 'quaseid', 28, 'Qual combinação merece revisão por risco de reidentificação?', '["Ocorrências agregadas por ano em todo o corpus","Localidade pequena, data exata e evento raro","Nome genérico da coluna","Número total de documentos"]', 1, 'A combinação de detalhes raros pode apontar para uma pessoa.'),
    ('limpeza-textual-final', 'logs', 29, 'Qual registro operacional ajuda a auditar uma máscara sem expor e-mails?', '["Lista integral dos endereços","Quantidade mascarada por execução","Texto bruto no log público","Captura da tela com contatos"]', 1, 'A contagem comprova a aplicação da regra sem registrar os identificadores.'),
    ('limpeza-textual-final', 'acesso', 30, 'Onde guardar originais sensíveis necessários à auditoria?', '["No repositório público","No navegador de todos os alunos","Em planilha aberta da turma","Em armazenamento com acesso restrito"]', 3, 'Restringir acesso limita a exposição do material necessário.'),
    ('limpeza-textual-final', 'sintetico', 31, 'Que amostra convém usar em exercício aberto de limpeza?', '["Boletins sintéticos com contatos fictícios","Relatos clínicos com nome completo","Lista de contatos de casos","URLs reais com credenciais"]', 0, 'Dados sintéticos permitem testar regras sem divulgar dados individuais.'),
    ('limpeza-textual-final', 'retenção', 32, 'Retiveram-se 10 de 20 notas municipais e 60 de 60 estaduais. Quais taxas?', '["10% e 60%","20% e 60%","50% e 100%","50% e 60%"]', 2, 'A taxa divide os registros retidos pelo total de entrada de cada grupo.'),
    ('limpeza-textual-final', 'selecao', 33, 'Que comparação sinaliza perda seletiva causada por um filtro?', '["Distribuição por fonte antes e depois","Total de letras acentuadas em um título","Ordem alfabética de URLs","Número de funções Python"]', 0, 'A mudança de composição mostra grupos afetados desproporcionalmente.'),
    ('limpeza-textual-final', 'dialeto', 34, 'Uma regra exclui relatos com grafias regionais. O que auditar?', '["Somente o tempo de execução","Quantidade de colunas no banco","Apenas os cinco maiores arquivos","Taxa de exclusão por grupo e exemplos rejeitados"]', 3, 'As taxas e exemplos mostram se variação linguística está sendo confundida com erro.'),
    ('limpeza-textual-final', 'ausencia', 35, 'O corpus não inclui boletins de municípios sem portal digital. Qual é o limite?', '["A limpeza recupera os boletins ausentes","Uma taxa de retenção alta resolve a ausência","A cobertura depende do acesso à publicação digital","A NFC corrige a falta de fontes"]', 2, 'Documentos fora da coleta seguem indisponíveis após a limpeza.'),
    ('limpeza-textual-final', 'perdas', 36, 'Qual indicador mede falso descarte na auditoria do filtro?', '["Proporção de retidos que eram relevantes","Proporção de descartados que eram relevantes","Total de cópias brutas","Média de tokens por linha"]', 1, 'Revisar descartados revela conteúdo útil removido indevidamente.'),
    ('limpeza-textual-final', 'ordem', 37, 'Quando mascarar URLs antes de deduplicar pode criar um agrupamento indevido?', '["Quando duas cópias são idênticas","Quando o endereço era a única distinção relevante","Quando nenhum texto contém link","Quando a chave inclui o vínculo original"]', 1, 'O marcador igual para endereços distintos pode provocar colisão.'),
    ('limpeza-textual-final', 'regressao', 38, 'Qual teste detecta uma regra que voltou a apagar “não”?', '["Medir a memória disponível","Contar pastas na instalação","Comparar apenas tempo de execução","Verificar a saída de uma frase negada conhecida"]', 3, 'Uma entrada com saída esperada torna a perda de negação detectável.'),
    ('limpeza-textual-final', 'faltantes', 39, 'Se falta a data de um boletim, como evitar introduzir uma tendência falsa?', '["Marcar data desconhecida e relatar a ausência","Usar a data atual como publicação","Copiar a data da próxima nota","Escolher a mediana e omitir a imputação"]', 0, 'Inventar datas pode concentrar registros em períodos errados.'),
    ('limpeza-textual-final', 'amostra', 40, 'Qual amostra ajuda a revisar erros de uma regra de limpeza em várias fontes?', '["Apenas textos longos retidos","Só os primeiros textos estaduais","Retidos e descartados de cada fonte relevante","Apenas registros sem ruído"]', 2, 'A cobertura dos dois resultados permite detectar perdas e resíduos por fonte.'),
    ('representacao-covid-final', 'unigram', 1, 'Qual é um unigrama de “dose de reforço”?', '["dose de","de reforço","reforço","dose de reforço"]', 2, 'Um unigrama contém um único token.'),
    ('representacao-covid-final', 'trigram', 2, 'Qual n preserva “dose de reforço” como uma característica única?', '["3","1","2","4"]', 0, 'A expressão tem três tokens contíguos.'),
    ('representacao-covid-final', 'ordem', 3, 'Que bigrama distingue “não houve alta” de “alta não houve”?', '["não houve","alta","houve","houve alta"]', 3, 'O par houve alta só aparece na primeira ordem.'),
    ('representacao-covid-final', 'limite', 4, 'Dois textos são “mais doses” e “novos leitos”. Qual par seria artificial?', '["mais doses","novos leitos","doses novos","Nenhum deles"]', 2, 'O par doses novos atravessa a fronteira entre textos.'),
    ('representacao-covid-final', 'janelas', 5, 'Quantos bigramas contíguos há em quatro tokens, contando ocorrências?', '["2","3","4","6"]', 1, 'Cada janela de dois tokens começa numa das três primeiras posições.'),
    ('representacao-covid-final', 'curto', 6, 'Quantos trigramas gera um título com dois tokens?', '["1","0","2","3"]', 1, 'Nenhuma janela de três tokens cabe no título.'),
    ('representacao-covid-final', 'stopword', 7, 'Qual efeito de tirar “de” antes de extrair n-gramas de “dose de reforço”?', '["Aparece o trigrama dose de reforço","Aumenta o número de tokens","Surge o bigrama reforço dose","Surge o bigrama dose reforço"]', 3, 'Remover o token intermediário altera as adjacências.'),
    ('representacao-covid-final', 'n-alto', 8, 'Qual efeito é provável ao trocar unigramas por n-gramas longos?', '["Mais características raras e uma matriz mais esparsa","Todo termo fica mais comum","Cada documento ocupa todas as colunas","A ordem de todo o texto é recuperada"]', 0, 'Sequências longas se repetem menos e geram muitas colunas pouco preenchidas.'),
    ('representacao-covid-final', 'freq-rel', 9, '“dose” ocorre 3 vezes em 12 tokens. Qual é sua frequência relativa?', '["3%","12%","25%","36%"]', 2, 'A frequência por token é 3 dividido por 12.'),
    ('representacao-covid-final', 'normalizada', 10, 'Um corpus tem 10 ocorrências em 100 tokens e outro tem 12 em 200. Qual tem taxa maior?', '["O primeiro","O segundo","As taxas são iguais","É preciso conhecer o IDF"]', 0, 'As taxas são 10% e 6%, respectivamente.'),
    ('representacao-covid-final', 'denominador', 11, 'Para medir a fração de boletins que mencionam leitos, qual denominador usar?', '["Total de tokens","Tamanho do vocabulário","Total de ocorrências de leitos","Total de boletins"]', 3, 'A unidade medida é o documento.'),
    ('representacao-covid-final', 'macro', 12, 'Um texto tem taxa de 10% e outro de 30%. Qual é a média por documento com peso igual?', '["40%","10%","20%","30%"]', 2, 'Cada documento tem o mesmo peso: (10% + 30%) / 2.'),
    ('representacao-covid-final', 'shape', 13, 'Cinco boletins e oito termos dão qual formato documentos × termos?', '["8 × 5","5 × 8","5 × 5","8 × 8"]', 1, 'As cinco linhas são boletins e as oito colunas são termos.'),
    ('representacao-covid-final', 'vetor', 14, 'Com colunas dose, leitos e reforço, como representar “dose dose reforço”?', '["(1, 0, 2)","(2, 0, 1)","(2, 1, 0)","(1, 1, 1)"]', 1, 'Dose aparece duas vezes, leitos zero e reforço uma.'),
    ('representacao-covid-final', 'binario', 15, 'O que muda ao binarizar a linha (3, 0, 2)?', '["Ela vira (3, 1, 2)","Ela vira (0, 1, 0)","Ela fica igual","Ela vira (1, 0, 1)"]', 3, 'A codificação binária guarda presença e ausência.'),
    ('representacao-covid-final', 'permutacao', 16, 'Por que “casos caíram” e “caíram casos” têm o mesmo BoW de unigramas?', '["Têm as mesmas contagens por termo","Têm os mesmos bigramas","O IDF distingue a ordem","A pontuação é preservada"]', 0, 'O BoW de unigramas perde a ordem dos termos.'),
    ('representacao-covid-final', 'esparsa', 17, 'O que uma matriz esparsa economiza quando a maioria das entradas é zero?', '["Quantidade de boletins observados","Quantidade de tokens realmente lidos","Armazenamento de zeros explícitos","Necessidade de vocabulário"]', 2, 'Uma representação esparsa guarda os não zeros e seus índices.'),
    ('representacao-covid-final', 'vocab', 18, 'Um novo texto contém “RT-PCR”, ausente do vocabulário ajustado. O que transform faz?', '["Segue usando as colunas existentes","Adiciona uma coluna automaticamente","Recalcula todos os IDFs do treino","Converte o termo em um sinônimo"]', 0, 'Transform mantém o espaço já ajustado e ignora termos fora dele.'),
    ('representacao-covid-final', 'alinhamento', 19, 'Antes de comparar dois vetores, o que verificar nas colunas?', '["Mesmo comprimento do texto original","Mesmo número de zeros","Mesma fonte jornalística","Mesmos termos na mesma ordem"]', 3, 'O produto escalar exige coordenadas equivalentes.'),
    ('representacao-covid-final', 'treino', 20, 'Em uma avaliação, em quais textos deve-se ajustar vocabulário e IDF?', '["Treino e teste juntos","Somente os de teste","Somente os de treino","Somente os mais longos"]', 2, 'Ajustar sem o teste evita usar informação da avaliação.'),
    ('representacao-covid-final', 'df', 21, '“reforço” ocorre quatro vezes em A e uma em B. Qual é seu DF?', '["5","2","4","1"]', 1, 'DF conta documentos com presença, independentemente das repetições.'),
    ('representacao-covid-final', 'df-smooth', 22, 'Com N=3 e DF=3, qual o IDF suavizado ln((1+N)/(1+DF))+1?', '["0","1","3","4"]', 1, 'A razão é 1, cujo logaritmo é 0, e soma-se 1.'),
    ('representacao-covid-final', 'idf-rare', 23, 'Com o mesmo TF, qual termo tem IDF maior no mesmo corpus?', '["O presente em todos os documentos","O com mais caracteres","O que aparece primeiro no texto","O presente em menos documentos"]', 3, 'DF menor aumenta a razão da fórmula do IDF.'),
    ('representacao-covid-final', 'idf-shift', 24, 'N e fórmula fixos. DF de dose passa de 1 para 2. O que ocorre com seu IDF?', '["Diminui","Aumenta","Fica igual","Vira sempre zero"]', 0, 'Aumentar o denominador diminui o logaritmo da razão.'),
    ('representacao-covid-final', 'idf-corpus', 25, 'Mantendo DF=1, acrescentam-se notas sem o termo. O que ocorre com seu IDF?', '["Diminui","Fica igual","Aumenta","Passa a negativo"]', 2, 'O numerador cresce enquanto o denominador fica constante.'),
    ('representacao-covid-final', 'peso', 26, 'Para TF bruto 2 e IDF 1,5, qual o peso anterior à normalização?', '["3","2","1,5","3,5"]', 0, 'O peso resulta de 2 multiplicado por 1,5.'),
    ('representacao-covid-final', 'l2', 27, 'Qual é a versão L2-normalizada de (3, 4)?', '["(3/7; 4/7)","(1; 1)","(0,8; 0,6)","(0,6; 0,8)"]', 3, 'A norma euclidiana é 5 e divide cada coordenada.'),
    ('representacao-covid-final', 'ausente', 28, 'Qual o TF-IDF de um termo ausente do documento quando TF é contagem?', '["O mesmo que IDF","1","0","O tamanho do vocabulário"]', 2, 'Sem ocorrência, TF é zero e zera o produto.'),
    ('representacao-covid-final', 'termo-raro', 29, 'Um erro de OCR tem alto TF-IDF. Qual é a conclusão adequada?', '["É a palavra mais confiável","Pode pesar por raridade e deve ser inspecionado","Foi reconhecido como entidade clínica","Comprova a qualidade do boletim"]', 1, 'O peso mede distribuição lexical, inclusive de artefatos raros.'),
    ('representacao-covid-final', 'duplicacao', 30, 'Repetir cópias de um texto no corpus pode alterar o quê no TF-IDF?', '["Só a ordem dos caracteres","N e DF dos termos presentes na cópia","Somente a grafia dos termos","Apenas a norma da consulta"]', 1, 'As cópias entram como documentos e afetam as frequências documentais.'),
    ('representacao-covid-final', 'poda', 31, 'Qual configuração descarta termos presentes em apenas um documento?', '["min_df=1","ngram_range=(1,1)","binary=True","min_df=2"]', 3, 'min_df=2 exige presença em dois ou mais documentos.'),
    ('representacao-covid-final', 'produto', 32, 'Qual é o produto escalar de (2, 1, 0) e (1, 0, 1)?', '["2","3","1","4"]', 0, 'Somam-se os produtos 2×1, 1×0 e 0×1.'),
    ('representacao-covid-final', 'cosseno', 33, 'Qual é o cosseno entre (2, 1, 0) e (1, 0, 1), aproximadamente?', '["0,200","0,894","0,632","1,000"]', 2, 'O produto é 2 e o denominador é √5 × √2.'),
    ('representacao-covid-final', 'proporcional', 34, 'Qual vetor de três termos tem cosseno 1 com (2, 1, 0)?', '["(4, 2, 0)","(2, 0, 1)","(0, 0, 2)","(1, 2, 0)"]', 0, 'O primeiro é um múltiplo positivo do vetor de consulta.'),
    ('representacao-covid-final', 'ortogonal', 35, 'Quando duas linhas de contagem não nulas têm cosseno zero?', '["Quando são proporcionais","Quando têm o mesmo comprimento","Quando vêm da mesma fonte","Quando não têm termos em comum"]', 3, 'Sem colunas simultaneamente positivas, o produto escalar é zero.'),
    ('representacao-covid-final', 'nulo', 36, 'Qual é o cosseno matemático entre um vetor zero e um vetor não nulo?', '["Sempre 0","Sempre 1","Indefinido","Igual à norma do segundo"]', 2, 'A norma zero torna o denominador zero.'),
    ('representacao-covid-final', 'simetria', 37, 'Trocar a ordem de dois vetores não nulos na fórmula do cosseno produz quê?', '["O inverso do valor","O mesmo valor","O valor ao quadrado","Sempre zero"]', 1, 'Produto escalar e produto de normas são simétricos.'),
    ('representacao-covid-final', 'ranking', 38, 'Com cossenos A=0,8, B=0,2 e C=0,6, qual é a ordem decrescente?', '["B, C, A","A, C, B","A, B, C","C, A, B"]', 1, 'Ordenar do maior para o menor coloca A em primeiro e B em último.'),
    ('representacao-covid-final', 'fatos', 39, 'Dois boletins com cosseno alto relatam totais diferentes. Qual é a próxima ação?', '["Usar a média dos totais","Escolher o texto mais longo como verdadeiro","Tratar os números como iguais","Conferir valores, datas e versões nas fontes"]', 3, 'Similaridade lexical alta pode coexistir com diferenças factuais.'),
    ('representacao-covid-final', 'parafrase', 40, 'Textos sobre leitos têm cosseno baixo após usar sinônimos diferentes. Qual explicação?', '["A representação depende de palavras compartilhadas","Os textos necessariamente tratam de temas opostos","O cosseno prova que um texto é falso","Sinônimos entram na mesma coluna por padrão"]', 0, 'BoW e TF-IDF lexical não agrupam sinônimos automaticamente.')
)
INSERT INTO questions (quiz_id, question_slug, order_index, statement, options_json, correct_option,
                       explanation, feedback_correct, feedback_incorrect)
SELECT q.id, s.question_slug, s.order_index, s.statement, s.options_json, s.correct_option,
       s.explanation, s.explanation, s.explanation
FROM question_seed s JOIN quizzes q ON q.slug = s.quiz_slug
ON CONFLICT (quiz_id, question_slug) DO NOTHING;
