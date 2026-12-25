"""Los textos fijos de Aventura en inglés y portugués: español -> (inglés, portugués).

Aquí también está lo que se le pide a la IA: escribe mejor en un idioma si se le habla en él.
"""

PIEZAS = {
    "el puerto": ("the port", "o porto"),
    "el mar": ("the sea", "o mar"),
    "la playa": ("the beach", "a praia"),
    "el templo": ("the temple", "o templo"),
    "el bosque": ("the forest", "a floresta"),
    "la montaña": ("the mountain", "a montanha"),
    "de día": ("by day", "de dia"),
    "al atardecer": ("at sunset", "ao entardecer"),
    "de noche": ("at night", "de noite"),
    "Aristóteles": ("Aristotle", "Aristóteles"),
    "su compañero": ("his companion", "seu companheiro"),
    "un pescador": ("a fisherman", "um pescador"),
    "un buzo": ("a diver", "um mergulhador"),
    "un barco": ("a boat", "um barco"),
    "un templo": ("a temple", "um templo"),
    "una palmera": ("a palm tree", "uma palmeira"),
    "un faro": ("a lighthouse", "um farol"),
    "un árbol": ("a tree", "uma árvore"),
    "una nube": ("a cloud", "uma nuvem"),
    "una gaviota": ("a seagull", "uma gaivota"),
    "monedas": ("coins", "moedas"),
    "llaves": ("keys", "chaves"),
    "conchas": ("shells", "conchas"),
    "manzanas": ("apples", "maçãs"),
    "un cofre": ("a chest", "um baú"),
    "cofres": ("chests", "baús"),
    "metros": ("meters", "metros"),
    "grados": ("degrees", "graus"),
    "arriba": ("up", "cima"),
    "abajo": ("down", "baixo"),
    " y ": (" and ", " e "),
}

DESCRIPCION = {
    " que se quitan": (" being taken away", " que são retirados"),
    "Está {quienes}.": ("You can see {quienes}.", "Aparece {quienes}."),
    "Están {quienes}.": ("You can see {quienes}.", "Aparecem {quienes}."),
    "Se ve {cosas}.": ("There is also {cosas}.", "Também se vê {cosas}."),
    "Una escala marca {inicio} {medida} y una flecha señala hacia {sentido}.": (
        "A scale shows {inicio} {medida} and an arrow points {sentido}.",
        "Uma escala marca {inicio} {medida} e uma seta aponta para {sentido}."),
    "Hay {cosas}.": ("There are: {cosas}.", "Há {cosas}."),
    "Una balanza en equilibrio. A la izquierda, {izquierda}. A la derecha, {derecha}.": (
        "A balanced scale. On the left, {izquierda}. On the right, {derecha}.",
        "Uma balança em equilíbrio. À esquerda, {izquierda}. À direita, {derecha}."),
}

HECHOS = {
    "El buzo está a -{a} metros. Sube {b} metros.": (
        "The diver is at -{a} meters. The diver goes up {b} meters.",
        "O mergulhador está a -{a} metros. Ele sobe {b} metros."),
    "El buzo está a -{a} metros. Baja {b} metros.": (
        "The diver is at -{a} meters. The diver goes down {b} meters.",
        "O mergulhador está a -{a} metros. Ele desce {b} metros."),
    "¿A cuántos metros queda el buzo?": (
        "At how many meters is the diver now?", "A quantos metros fica o mergulhador?"),
    "La temperatura es de {a} grados. Baja {b} grados.": (
        "The temperature is {a} degrees. It goes down {b} degrees.",
        "A temperatura é de {a} graus. Ela desce {b} graus."),
    "La temperatura es de -{a} grados. Sube {b} grados.": (
        "The temperature is -{a} degrees. It goes up {b} degrees.",
        "A temperatura é de -{a} graus. Ela sobe {b} graus."),
    "¿Cuántos grados hay ahora?": ("How many degrees is it now?", "Quantos graus faz agora?"),
    "En el cofre hay x {ps}. Aristóteles pone {b} {ps} más.": (
        "There are x {ps} in the chest. Aristotle puts in {b} more {ps}.",
        "No baú há x {ps}. Aristóteles coloca mais {b} {ps}."),
    "En el cofre hay x {ps}. Aristóteles saca {b} {ps}.": (
        "There are x {ps} in the chest. Aristotle takes out {b} {ps}.",
        "No baú há x {ps}. Aristóteles tira {b} {ps}."),
    "Hay {a} cofres. En cada cofre hay x {ps}.": (
        "There are {a} chests. There are x {ps} in each chest.",
        "Há {a} baús. Em cada baú há x {ps}."),
    "Hay {a} cofres. En cada cofre hay x {ps}. Fuera hay {b} {ps}.": (
        "There are {a} chests. There are x {ps} in each chest. There are {b} {ps} outside.",
        "Há {a} baús. Em cada baú há x {ps}. Fora há {b} {ps}."),
    "¿Qué expresión dice cuántas {ps} hay ahora?": (
        "Which expression says how many {ps} there are now?",
        "Qual expressão diz quantas {ps} há agora?"),
    "¿Qué expresión dice cuántas {ps} hay ahora en el cofre?": (
        "Which expression says how many {ps} are in the chest now?",
        "Qual expressão diz quantas {ps} há agora no baú?"),
    "¿Qué expresión dice cuántas {ps} hay en total?": (
        "Which expression says how many {ps} there are in total?",
        "Qual expressão diz quantas {ps} há no total?"),
    "Hay {a} cofres. Llegan {b} cofres más. En cada cofre hay x {ps}.": (
        "There are {a} chests. {b} more chests arrive. There are x {ps} in each chest.",
        "Há {a} baús. Chegam mais {b} baús. Em cada baú há x {ps}."),
    "Hay {a} cofres. Se llevan {b} cofres. En cada cofre hay x {ps}.": (
        "There are {a} chests. {b} chests are taken away. There are x {ps} in each chest.",
        "Há {a} baús. Levam {b} baús. Em cada baú há x {ps}."),
    "Hay {a} cofres y {c} {ps} fuera. Llegan {b} cofres más. En cada cofre hay x {ps}.": (
        "There are {a} chests and {c} {ps} outside. {b} more chests arrive. "
        "There are x {ps} in each chest.",
        "Há {a} baús e {c} {ps} fora. Chegam mais {b} baús. Em cada baú há x {ps}."),
    "¿Cómo se simplifica {e}?": ("How do you simplify {e}?", "Como se simplifica {e}?"),
    "En el cofre hay {x} {ps}. Fuera hay {b} {ps}.": (
        "There are {x} {ps} in the chest. There are {b} {ps} outside.",
        "No baú há {x} {ps}. Fora há {b} {ps}."),
    "Hay {a} cofres. En cada cofre hay {x} {ps}.": (
        "There are {a} chests. There are {x} {ps} in each chest.",
        "Há {a} baús. Em cada baú há {x} {ps}."),
    "Hay {a} cofres. En cada cofre hay {x} {ps}. Fuera hay {b} {ps}.": (
        "There are {a} chests. There are {x} {ps} in each chest. There are {b} {ps} outside.",
        "Há {a} baús. Em cada baú há {x} {ps}. Fora há {b} {ps}."),
    "Si x = {x}, ¿cuánto es {e}?": ("If x = {x}, what is {e}?", "Se x = {x}, quanto é {e}?"),
    "La balanza está en equilibrio. A un lado hay un cofre y {b} {ps}. Al otro lado hay {c} {ps}.": (
        "The scale is balanced. On one side there is a chest and {b} {ps}. "
        "On the other side there are {c} {ps}.",
        "A balança está em equilíbrio. De um lado há um baú e {b} {ps}. Do outro lado há {c} {ps}."),
    "La balanza está en equilibrio. A un lado hay {a} cofres. Al otro lado hay {c} {ps}.": (
        "The scale is balanced. On one side there are {a} chests. "
        "On the other side there are {c} {ps}.",
        "A balança está em equilíbrio. De um lado há {a} baús. Do outro lado há {c} {ps}."),
    "La balanza está en equilibrio. A un lado hay {a} cofres y {b} {ps}. Al otro lado hay {c} {ps}.": (
        "The scale is balanced. On one side there are {a} chests and {b} {ps}. "
        "On the other side there are {c} {ps}.",
        "A balança está em equilíbrio. De um lado há {a} baús e {b} {ps}. Do outro lado há {c} {ps}."),
    "En el cofre hay x {ps}. ¿Cuánto vale x en {e}?": (
        "There are x {ps} in the chest. What is the value of x in {e}?",
        "No baú há x {ps}. Quanto vale x em {e}?"),
    "En cada cofre hay x {ps}. ¿Cuánto vale x en {e}?": (
        "There are x {ps} in each chest. What is the value of x in {e}?",
        "Em cada baú há x {ps}. Quanto vale x em {e}?"),
}

RESERVA = {
    "Un viaje con Aristóteles": ("A trip with Aristotle", "Uma viagem com Aristóteles"),
    "Aristóteles quiere conocer un lugar nuevo con su compañero.": (
        "Aristotle wants to visit a new place with his companion.",
        "Aristóteles quer conhecer um lugar novo com seu companheiro."),
    "En camino": ("On the way", "A caminho"),
    "Fin del viaje": ("End of the trip", "Fim da viagem"),
    "Aristóteles y su compañero empiezan un viaje. Miran el camino con alegría.": (
        "Aristotle and his companion start a trip. They look at the path with joy.",
        "Aristóteles e seu companheiro começam uma viagem. Olham o caminho com alegria."),
    "Aristóteles sigue el camino y saluda a su compañero.": (
        "Aristotle follows the path and waves to his companion.",
        "Aristóteles segue o caminho e cumprimenta seu companheiro."),
    "Aristóteles y su compañero descansan un momento. Luego siguen con calma.": (
        "Aristotle and his companion rest for a while. Then they go on calmly.",
        "Aristóteles e seu companheiro descansam um momento. Depois seguem com calma."),
    "Aristóteles mira a lo lejos. Ya falta poco para llegar.": (
        "Aristotle looks into the distance. They are almost there.",
        "Aristóteles olha para longe. Já falta pouco para chegar."),
    "Aristóteles y su compañero llegan al final del viaje. Están muy contentos.": (
        "Aristotle and his companion reach the end of the trip. They are very happy.",
        "Aristóteles e seu companheiro chegam ao fim da viagem. Estão muito contentes."),
}

# ---------- Lo que lee la IA ----------

IDEAS = {
    "Un buzo está bajo el agua y sube un poco.": (
        "A diver is under the water and goes up a little.",
        "Um mergulhador está debaixo da água e sobe um pouco."),
    "Un buzo está bajo el agua y baja más.": (
        "A diver is under the water and goes deeper.",
        "Um mergulhador está debaixo da água e desce mais."),
    "La temperatura baja y hace frío.": (
        "The temperature goes down and it is cold.", "A temperatura desce e faz frio."),
    "Hace mucho frío y la temperatura sube.": (
        "It is very cold and the temperature goes up.", "Faz muito frio e a temperatura sobe."),
    "Hay un cofre cerrado con {ps}. Aristóteles pone más {ps}.": (
        "There is a closed chest with {ps}. Aristotle puts in more {ps}.",
        "Há um baú fechado com {ps}. Aristóteles coloca mais {ps}."),
    "Hay un cofre cerrado con {ps}. Aristóteles saca algunas {ps}.": (
        "There is a closed chest with {ps}. Aristotle takes out some {ps}.",
        "Há um baú fechado com {ps}. Aristóteles tira algumas {ps}."),
    "Hay varios cofres iguales con {ps}.": (
        "There are several equal chests with {ps}.", "Há vários baús iguais com {ps}."),
    "Hay varios cofres iguales con {ps}. También hay {ps} fuera.": (
        "There are several equal chests with {ps}. There are also {ps} outside.",
        "Há vários baús iguais com {ps}. Também há {ps} fora."),
    "Hay cofres iguales con {ps}. Llegan más cofres iguales.": (
        "There are equal chests with {ps}. More equal chests arrive.",
        "Há baús iguais com {ps}. Chegam mais baús iguais."),
    "Hay cofres iguales con {ps}. Se llevan algunos cofres.": (
        "There are equal chests with {ps}. Some chests are taken away.",
        "Há baús iguais com {ps}. Levam alguns baús."),
    "Hay cofres iguales con {ps} y también {ps} fuera. Llegan más cofres iguales.": (
        "There are equal chests with {ps} and also {ps} outside. More equal chests arrive.",
        "Há baús iguais com {ps} e também {ps} fora. Chegam mais baús iguais."),
    "Aristóteles abre un cofre con {ps}. También hay {ps} fuera.": (
        "Aristotle opens a chest with {ps}. There are also {ps} outside.",
        "Aristóteles abre um baú com {ps}. Também há {ps} fora."),
    "Aristóteles abre varios cofres iguales con {ps}.": (
        "Aristotle opens several equal chests with {ps}.",
        "Aristóteles abre vários baús iguais com {ps}."),
    "Aristóteles abre varios cofres iguales con {ps}. También hay {ps} fuera.": (
        "Aristotle opens several equal chests with {ps}. There are also {ps} outside.",
        "Aristóteles abre vários baús iguais com {ps}. Também há {ps} fora."),
    "Una balanza está en equilibrio: a un lado un cofre y {ps}, al otro solo {ps}.": (
        "A scale is balanced: on one side a chest and {ps}, on the other only {ps}.",
        "Uma balança está em equilíbrio: de um lado um baú e {ps}, do outro só {ps}."),
    "Una balanza está en equilibrio: a un lado varios cofres iguales, al otro {ps}.": (
        "A scale is balanced: on one side several equal chests, on the other {ps}.",
        "Uma balança está em equilíbrio: de um lado vários baús iguais, do outro {ps}."),
    "Una balanza está en equilibrio: a un lado varios cofres iguales y {ps}, al otro solo {ps}.": (
        "A scale is balanced: on one side several equal chests and {ps}, on the other only {ps}.",
        "Uma balança está em equilíbrio: de um lado vários baús iguais e {ps}, do outro só {ps}."),
}

MOTIVOS = {
    "preparar una fiesta para un amigo": (
        "preparing a party for a friend", "preparar uma festa para um amigo"),
    "encontrar un mapa perdido": ("finding a lost map", "encontrar um mapa perdido"),
    "llevar un regalo muy lejos": ("taking a gift far away", "levar um presente para muito longe"),
    "ayudar a un pescador": ("helping a fisherman", "ajudar um pescador"),
    "buscar una planta rara": ("looking for a rare plant", "procurar uma planta rara"),
    "devolver algo que alguien perdió": (
        "giving back something that someone lost", "devolver algo que alguém perdeu"),
    "conocer una isla nueva": ("visiting a new island", "conhecer uma ilha nova"),
    "arreglar un barco": ("fixing a boat", "consertar um barco"),
    "ver las estrellas desde un lugar alto": (
        "seeing the stars from a high place", "ver as estrelas de um lugar alto"),
    "encontrar un libro antiguo": ("finding an old book", "encontrar um livro antigo"),
    "seguir unas huellas en la arena": (
        "following footprints in the sand", "seguir umas pegadas na areia"),
    "buscar una campana": ("looking for a bell", "procurar um sino"),
    "visitar a una amiga de Aristóteles": (
        "visiting a friend of Aristotle", "visitar uma amiga de Aristóteles"),
    "encontrar el origen de una música": (
        "finding where some music comes from", "encontrar a origem de uma música"),
    "limpiar una playa": ("cleaning a beach", "limpar uma praia"),
    "encender un faro": ("lighting a lighthouse", "acender um farol"),
    "juntar cosas para un museo": (
        "collecting things for a museum", "juntar coisas para um museu"),
    "seguir a una gaviota curiosa": (
        "following a curious seagull", "seguir uma gaivota curiosa"),
}

PEDIDOS = {
    """Eres un escritor de cuentos para estudiantes de 8.º EGB en Ecuador con discapacidad intelectual leve.
Escribes una aventura corta de Aristóteles, dividida en 5 escenas seguidas.
Reglas:
- Español, frases cortas y palabras fáciles. Tono alegre, sin peligros ni violencia.
- No escribas números, ni en cifras ni en palabras. No digas cantidades. No hagas preguntas ni hables de matemáticas.
- Los únicos personajes son Aristóteles, "su compañero", un pescador y un buzo.
""": (
        """You write stories for 12-year-old students with a mild intellectual disability.
You write a short adventure about Aristotle, divided into 5 scenes in a row.
Rules:
- English only, short sentences and easy words. Cheerful tone, no danger and no violence.
- Do not write numbers, neither digits nor words. Do not say amounts. Do not ask questions or talk about math.
- The only characters are Aristotle, "his companion", a fisherman and a diver. Do not give them other names.
""",
        """Você escreve contos para estudantes de 12 anos com deficiência intelectual leve.
Você escreve uma aventura curta de Aristóteles, dividida em 5 cenas seguidas.
Regras:
- Só português do Brasil, frases curtas e palavras fáceis. Tom alegre, sem perigos nem violência.
- Não escreva números, nem em algarismos nem em palavras. Não diga quantidades. Não faça perguntas nem fale de matemática.
- Os únicos personagens são Aristóteles, "seu companheiro", um pescador e um mergulhador. Não dê outros nomes a eles.
"""),
    """Esta aventura trata de {motivo}.
En ella ocurrirá esto: {ocurre}
"titulo": un título de 2 a 5 palabras.
"objetivo": en una frase, qué quiere conseguir Aristóteles. Por ejemplo: Aristóteles quiere llevar un regalo a su amigo del templo.""": (
        """This adventure is about {motivo}.
This will happen in it: {ocurre}
"titulo": a title of 2 to 5 words, in English.
"objetivo": in one sentence, what Aristotle wants to achieve. For example: Aristotle wants to take a gift to his friend at the temple.""",
        """Esta aventura trata de {motivo}.
Nela vai acontecer isto: {ocurre}
"titulo": um título de 2 a 5 palavras, em português.
"objetivo": em uma frase, o que Aristóteles quer conseguir. Por exemplo: Aristóteles quer levar um presente ao seu amigo do templo."""),
    "nada, esta es la primera escena.": (
        "nothing, this is the opening scene.", "nada, esta é a primeira cena."),
    "Aristóteles y su compañero empiezan la aventura. Cuenta por qué salen.": (
        "Aristotle and his companion start the adventure. Say why they set out.",
        "Aristóteles e seu companheiro começam a aventura. Conte por que eles saem."),
    "Encuentran una pista o a alguien que los ayuda.": (
        "They find a clue or someone who helps them.",
        "Eles encontram uma pista ou alguém que os ajuda."),
    "Pasa algo inesperado y simpático que los retrasa un poco.": (
        "Something unexpected and funny happens and delays them a little.",
        "Acontece algo inesperado e divertido que os atrasa um pouco."),
    "Ya están muy cerca de conseguirlo. Están emocionados.": (
        "They are very close to their goal. They are excited.",
        "Eles já estão muito perto de conseguir. Estão animados."),
    "ES EL FINAL. Aristóteles ya consiguió su objetivo y lo celebra. No busca nada más.": (
        "THIS IS THE END. Aristotle has reached his goal and celebrates. He looks for nothing else.",
        "É O FINAL. Aristóteles já conseguiu seu objetivo e comemora. Não procura mais nada."),
    """Objetivo de la aventura: {objetivo}
Lo que ya se contó: {antes}
Escribe la escena {numero} de {total}. {avance}
Ahora están en {lugar}. No nombres ningún otro lugar.
En esta escena solo pueden salir {elenco}.
Justo después de tu narración ocurre esto, no lo cuentes tú: {idea}
"titulo": de 2 a 4 palabras.
"narracion": una o dos frases nuevas que siguen la historia. No repitas lo ya contado.
"decorado": qué más se ve en ese lugar.""": (
        """Goal of the adventure: {objetivo}
Already told: {antes}
Write scene {numero} of {total}. {avance}
They are now at this place: {lugar}. Do not name any other place.
Only these can appear in this scene: {elenco}.
Right after your narration this happens, do not tell it yourself: {idea}
"titulo": 2 to 4 words, in English.
"narracion": one or two new sentences in English that continue the story. Do not repeat what was already told.
"decorado": what else can be seen there.""",
        """Objetivo da aventura: {objetivo}
O que já foi contado: {antes}
Escreva a cena {numero} de {total}. {avance}
Agora eles estão neste lugar: {lugar}. Não nomeie nenhum outro lugar.
Nesta cena só podem aparecer {elenco}.
Logo depois da sua narração acontece isto, não conte você: {idea}
"titulo": de 2 a 4 palavras, em português.
"narracion": uma ou duas frases novas em português que continuam a história. Não repita o que já foi contado.
"decorado": o que mais se vê nesse lugar."""),
}

DE_HISTORIAS = PIEZAS | DESCRIPCION | HECHOS | RESERVA | IDEAS | MOTIVOS | PEDIDOS
