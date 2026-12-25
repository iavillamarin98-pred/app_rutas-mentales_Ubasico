/// Los textos fijos de la app: español, y luego (inglés, portugués).
///
/// Los textos que vienen del backend, como ejercicios y avisos, ya llegan en el idioma elegido.
/// {} marca el lugar de un dato: en cada idioma los datos van en el mismo orden.
const textos = <String, (String, String)>{
  // Al abrir la app
  'Preparando el viaje…': ('Getting the trip ready…', 'Preparando a viagem…'),
  'No hay conexión': ('No connection', 'Sem conexão'),
  'Tu progreso está guardado. Revisa tu internet y vuelve a probar.': (
    'Your progress is saved. Check your internet and try again.',
    'Seu progresso está salvo. Verifique sua internet e tente de novo.',
  ),
  'Volver a probar': ('Try again', 'Tentar de novo'),
  'Un momento…': ('One moment…', 'Um momento…'),
  'Algo falló. Vuelve a probar.': (
    'Something went wrong. Try again.',
    'Algo falhou. Tente de novo.',
  ),
  'Aristóteles navega en su barco hacia una isla con un templo griego.': (
    'Aristotle sails his boat to an island with a Greek temple.',
    'Aristóteles navega em seu barco até uma ilha com um templo grego.',
  ),
  'Cada isla guarda un misterio. ¿Me ayudas a resolverlo?': (
    'Each island hides a mystery. Will you help me solve it?',
    'Cada ilha guarda um mistério. Você me ajuda a resolver?',
  ),
  'Empezar': ('Start', 'Começar'),
  'Ya tengo cuenta': ('I have an account', 'Já tenho conta'),

  // Cuenta
  'Crea tu cuenta': ('Create your account', 'Crie sua conta'),
  'Llena estos tres datos.': ('Fill in these three things.', 'Preencha estes três dados.'),
  'Continuar': ('Continue', 'Continuar'),
  'Apodo': ('Nickname', 'Apelido'),
  'Los demás verán este nombre. No uses tu nombre completo.': (
    'Others will see this name. Do not use your full name.',
    'Os outros verão este nome. Não use seu nome completo.',
  ),
  'Correo de Gmail': ('Gmail address', 'E-mail do Gmail'),
  'Es privado. Te enviaremos un código.': (
    'It is private. We will send you a code.',
    'É privado. Vamos enviar um código para você.',
  ),
  'Revisa tu correo': ('Check your email', 'Veja seu e-mail'),
  'Enviamos un código de 6 números a {}. Si no lo ves, busca en Spam.': (
    'We sent a 6-number code to {}. If you do not see it, look in Spam.',
    'Enviamos um código de 6 números para {}. Se não o encontrar, procure no Spam.',
  ),
  'Crear mi cuenta': ('Create my account', 'Criar minha conta'),
  '¡Hola otra vez!': ('Hello again!', 'Olá de novo!'),
  'Escribe tus datos para entrar.': (
    'Type your details to sign in.',
    'Escreva seus dados para entrar.',
  ),
  'Entrar': ('Sign in', 'Entrar'),
  'Olvidé mi contraseña': ('I forgot my password', 'Esqueci minha senha'),
  'Apodo o correo': ('Nickname or email', 'Apelido ou e-mail'),
  'Escribe tu apodo o tu correo.': (
    'Type your nickname or your email.',
    'Escreva seu apelido ou seu e-mail.',
  ),
  'Recupera tu cuenta': ('Recover your account', 'Recupere sua conta'),
  'Te enviaremos un código a tu correo.': (
    'We will send a code to your email.',
    'Vamos enviar um código para seu e-mail.',
  ),
  'Enviar código': ('Send code', 'Enviar código'),
  'Correo de tu cuenta': ('Your account email', 'E-mail da sua conta'),
  'Escribe el código': ('Type the code', 'Escreva o código'),
  'Si {} tiene una cuenta, recibirá un código de 6 números. Si no lo ves, busca en Spam.': (
    'If {} has an account, it will get a 6-number code. If you do not see it, look in Spam.',
    'Se {} tiver uma conta, receberá um código de 6 números. Se não o encontrar, procure no Spam.',
  ),
  'Guardar y entrar': ('Save and sign in', 'Salvar e entrar'),
  'Contraseña nueva': ('New password', 'Senha nova'),
  'Contraseña': ('Password', 'Senha'),
  'Código': ('Code', 'Código'),
  'Sirve durante 15 minutos.': ('It works for 15 minutes.', 'Vale por 15 minutos.'),
  'El código tiene 6 números.': ('The code has 6 numbers.', 'O código tem 6 números.'),
  'Pedir otro código en {} s': ('Get another code in {} s', 'Pedir outro código em {} s'),
  'Pedir otro código': ('Get another code', 'Pedir outro código'),
  'Usa 8 letras o números, o más.': (
    'Use 8 letters or numbers, or more.',
    'Use 8 letras ou números, ou mais.',
  ),
  'Escribe 8 letras o números, o más.': (
    'Type 8 letters or numbers, or more.',
    'Escreva 8 letras ou números, ou mais.',
  ),
  'Escribe tu contraseña.': ('Type your password.', 'Escreva sua senha.'),
  'Ver la contraseña': ('Show the password', 'Ver a senha'),
  'Ocultar la contraseña': ('Hide the password', 'Esconder a senha'),
  'Usa de 3 a 20 letras o números, sin espacios.': (
    'Use 3 to 20 letters or numbers, with no spaces.',
    'Use de 3 a 20 letras ou números, sem espaços.',
  ),
  'Escribe tu correo completo. Ejemplo: nombre@gmail.com': (
    'Type your full email. Example: name@gmail.com',
    'Escreva seu e-mail completo. Exemplo: nome@gmail.com',
  ),
  'Usa un correo de Gmail. Ejemplo: nombre@gmail.com': (
    'Use a Gmail address. Example: name@gmail.com',
    'Use um e-mail do Gmail. Exemplo: nome@gmail.com',
  ),
  'Revisa lo que escribiste y vuelve a probar.': (
    'Check what you typed and try again.',
    'Confira o que você escreveu e tente de novo.',
  ),
  'No pudimos conectarnos. Revisa tu internet y vuelve a probar.': (
    'We could not connect. Check your internet and try again.',
    'Não conseguimos conectar. Verifique sua internet e tente de novo.',
  ),
  'Está tardando mucho. Vuelve a probar en un momento.': (
    'It is taking too long. Try again in a moment.',
    'Está demorando muito. Tente de novo em um momento.',
  ),
  'Algo falló de nuestro lado. Vuelve a probar en un momento.': (
    'Something went wrong on our side. Try again in a moment.',
    'Algo falhou do nosso lado. Tente de novo em um momento.',
  ),
  '¡Hola!': ('Hello!', 'Olá!'),
  'Muy pronto verás aquí el panel del tutor.': (
    'The tutor panel will be here very soon.',
    'Muito em breve você verá aqui o painel do tutor.',
  ),
  'Cerrar sesión': ('Sign out', 'Sair da conta'),

  // Grado y compañero
  '¿En qué grado estás?': ('What grade are you in?', 'Em que ano você está?'),
  'Puedes cambiarlo después en tu perfil.': (
    'You can change it later in your profile.',
    'Você pode mudar depois no seu perfil.',
  ),
  'Tu grado': ('Your grade', 'Seu ano'),
  '¿Quién viajará contigo?': ('Who will travel with you?', 'Quem vai viajar com você?'),
  'Elige un compañero. Puedes cambiarlo después.': (
    'Choose a friend. You can change later.',
    'Escolha um companheiro. Você pode mudar depois.',
  ),
  'Un robot de colores que ordena todo.': (
    'A colorful robot that tidies everything.',
    'Um robô colorido que organiza tudo.',
  ),
  'Una búha observadora. Le gustan los acertijos.': (
    'A watchful owl. She likes riddles.',
    'Uma coruja observadora. Ela gosta de charadas.',
  ),
  'Un gato curioso. Busca patrones.': (
    'A curious cat. He looks for patterns.',
    'Um gato curioso. Ele procura padrões.',
  ),

  // Menú y mapa
  'Mapa': ('Map', 'Mapa'),
  'Práctica': ('Practice', 'Prática'),
  'Tienda': ('Shop', 'Loja'),
  'Perfil': ('Profile', 'Perfil'),
  'Racha': ('Streak', 'Sequência'),
  'Dracmas': ('Drachmas', 'Dracmas'),
  '¡Hola, {}!': ('Hello, {}!', 'Olá, {}!'),
  'Las islas de tu grado abren muy pronto. Puedes cambiar de grado en Perfil.': (
    'The islands for your grade open very soon. You can change your grade in Profile.',
    'As ilhas do seu ano abrem muito em breve. Você pode mudar de ano em Perfil.',
  ),
  '¿Qué misterio resolvemos hoy? Elige una isla.': (
    'Which mystery do we solve today? Choose an island.',
    'Que mistério vamos resolver hoje? Escolha uma ilha.',
  ),
  'Tu ruta: {} de 1 isla visitada': (
    'Your route: {} of 1 island visited',
    'Sua rota: {} de 1 ilha visitada',
  ),
  'Tu ruta: {} de {} islas visitadas': (
    'Your route: {} of {} islands visited',
    'Sua rota: {} de {} ilhas visitadas',
  ),
  'Muy pronto': ('Very soon', 'Muito em breve'),
  'Aún no empiezas': ('Not started yet', 'Ainda não começou'),
  '1 ejercicio resuelto': ('1 exercise solved', '1 exercício resolvido'),
  '{} ejercicios resueltos': ('{} exercises solved', '{} exercícios resolvidos'),
  'Sigue aquí': ('Go on here', 'Continue aqui'),
  'Medalla ganada': ('Medal won', 'Medalha ganha'),

  // Práctica y cursos
  'Te toca practicar': ('Your turn to practice', 'É hora de praticar'),
  'Las islas de tu grado abren muy pronto.': (
    'The islands for your grade open very soon.',
    'As ilhas do seu ano abrem muito em breve.',
  ),
  'Con tu curso': ('With your class', 'Com sua turma'),
  'Mis cursos': ('My classes', 'Minhas turmas'),
  '¿Salir de {}?': ('Leave {}?', 'Sair de {}?'),
  'No pierdes tu progreso. En ese curso ya no te verán.': (
    'You keep your progress. That class will no longer see you.',
    'Você não perde seu progresso. Essa turma não verá mais você.',
  ),
  'Salir': ('Leave', 'Sair'),
  'Quedarme': ('Stay', 'Ficar'),
  'No estás en un curso. Puedes practicar por tu cuenta.': (
    'You are not in a class. You can practice on your own.',
    'Você não está em uma turma. Pode praticar por conta própria.',
  ),
  'Curso abierto': ('Open class', 'Turma aberta'),
  'Con tu tutor': ('With your tutor', 'Com seu tutor'),
  'Practicar': ('Practice now', 'Praticar'),
  'Salir del curso': ('Leave the class', 'Sair da turma'),
  'Tengo un código': ('I have a code', 'Tenho um código'),
  'Elige una isla para practicar en este curso.': (
    'Choose an island to practice in this class.',
    'Escolha uma ilha para praticar nesta turma.',
  ),
  'Entra a un curso': ('Join a class', 'Entre em uma turma'),
  'Escribe el código que te dio tu tutor.': (
    'Type the code your tutor gave you.',
    'Escreva o código que seu tutor deu a você.',
  ),
  'Buscar curso': ('Find class', 'Buscar turma'),
  'Código del curso': ('Class code', 'Código da turma'),
  'Tiene 6 letras y números.': ('It has 6 letters and numbers.', 'Tem 6 letras e números.'),
  'El código tiene 6 letras y números.': (
    'The code has 6 letters and numbers.',
    'O código tem 6 letras e números.',
  ),
  'Si entras, tu tutor ({}) podrá ver:': (
    'If you join, your tutor ({}) can see:',
    'Se você entrar, seu tutor ({}) poderá ver:',
  ),
  'Acepto y entro': ('I agree and join', 'Aceito e entro'),
  'No, gracias': ('No, thanks', 'Não, obrigado'),
  'No verá tu correo ni tu contraseña. Puedes salir del curso cuando quieras.': (
    'They will not see your email or password. You can leave the class at any time.',
    'Ele não verá seu e-mail nem sua senha. Você pode sair da turma quando quiser.',
  ),

  // Ejercicios
  'Aristóteles busca un ejercicio para ti…': (
    'Aristotle is finding an exercise for you…',
    'Aristóteles procura um exercício para você…',
  ),
  'Otro ejercicio': ('Another exercise', 'Outro exercício'),
  'Ya la probaste': ('You tried this one', 'Você já tentou esta'),
  'Ir al reto': ('Go to the challenge', 'Ir ao desafio'),
  'Volver': ('Go back', 'Voltar'),
  'Responder': ('Answer', 'Responder'),
  'Pista (queda 1)': ('Hint (1 left)', 'Dica (resta 1)'),
  'Pista (quedan {})': ('Hint ({} left)', 'Dica (restam {})'),
  'Preguntar a Aristóteles': ('Ask Aristotle', 'Perguntar a Aristóteles'),
  'Ya resolviste este ejercicio.': (
    'You already solved this exercise.',
    'Você já resolveu este exercício.',
  ),
  'Si lo corriges, los recuperas.': (
    'If you fix it, you get them back.',
    'Se você corrigir, recupera os dracmas.',
  ),
  '¡Llevas {} aciertos seguidos!': ('{} right answers in a row!', '{} acertos seguidos!'),
  '{} dracma': ('{} drachma', '{} dracma'),
  '{} dracmas': ('{} drachmas', '{} dracmas'),
  'Aristóteles dice:': ('Aristotle says:', 'Aristóteles diz:'),

  // Fórmulas, para el lector de pantalla
  'al cuadrado': ('squared', 'ao quadrado'),
  'al cubo': ('cubed', 'ao cubo'),
  'elevado a {}': ('to the power of {}', 'elevado a {}'),
  'logaritmo en base {} de {}': ('logarithm base {} of {}', 'logaritmo na base {} de {}'),
  'matriz con filas: {}': ('matrix with rows: {}', 'matriz com linhas: {}'),
  'abre paréntesis': ('open parenthesis', 'abre parêntese'),
  'cierra paréntesis': ('close parenthesis', 'fecha parêntese'),
  'más': ('plus', 'mais'),
  'menos': ('minus', 'menos'),

  // Reto de dracmas
  'Reto de dracmas': ('Drachma challenge', 'Desafio de dracmas'),
  'Si aciertas, ganas {}. Si no, pierdes {}.': (
    'If you are right, you win {}. If not, you lose {}.',
    'Se acertar, você ganha {}. Se não, perde {}.',
  ),
  '¿Cuántos dracmas son?': ('How many drachmas is that?', 'Quantos dracmas são?'),
  'Tu respuesta': ('Your answer', 'Sua resposta'),
  'Escribe solo el número. Ejemplo: 20': (
    'Type only the number. Example: 20',
    'Escreva só o número. Exemplo: 20',
  ),
  'Seguir': ('Go on', 'Continuar'),

  // Tienda
  '¿Comprar {}?': ('Buy {}?', 'Comprar {}?'),
  'Cuesta {}.': ('It costs {}.', 'Custa {}.'),
  'Sí': ('Yes', 'Sim'),
  'No': ('No', 'Não'),
  'Usa tus dracmas para equipar tu viaje.': (
    'Use your drachmas to get ready for your trip.',
    'Use seus dracmas para equipar sua viagem.',
  ),
  'Primero resuelve tu reto de dracmas. Después podrás comprar.': (
    'First solve your drachma challenge. Then you can buy.',
    'Primeiro resolva seu desafio de dracmas. Depois você poderá comprar.',
  ),
  'Accesorios': ('Accessories', 'Acessórios'),
  'Fondos': ('Backgrounds', 'Fundos'),
  'Barcos': ('Boats', 'Barcos'),
  'Lo estás usando': ('You are using it', 'Você está usando'),
  'Ya es tuyo': ('It is yours', 'Já é seu'),
  'Dejar de usar': ('Stop using', 'Parar de usar'),
  'Usar': ('Use', 'Usar'),
  'Te faltan {}.': ('You need {} more.', 'Faltam {}.'),
  'Comprar': ('Buy', 'Comprar'),

  // Perfil
  'Viajas con {}': ('You travel with {}', 'Você viaja com {}'),
  'Cambiar compañero': ('Change friend', 'Mudar companheiro'),
  'Cambiar mi grado': ('Change my grade', 'Mudar meu ano'),
  'Tus logros': ('Your achievements', 'Suas conquistas'),
  'Gana una medalla en cada isla. Resuelve {} ejercicios.': (
    'Win a medal on each island. Solve {} exercises.',
    'Ganhe uma medalha em cada ilha. Resolva {} exercícios.',
  ),
  '¡Medalla ganada! {} resueltos': ('Medal won! {} solved', 'Medalha ganha! {} resolvidos'),
  '{} de {} resueltos': ('{} of {} solved', '{} de {} resolvidos'),
  'Al primer intento: {}': ('On the first try: {}', 'Na primeira tentativa: {}'),

  // Aventura
  'Aventura': ('Adventure', 'Aventura'),
  'Vivir una historia': ('Live a story', 'Viver uma história'),
  'Elige una isla y vive una historia.': (
    'Choose an island and live a story.',
    'Escolha uma ilha e viva uma história.',
  ),
  'Aristóteles prepara la historia…': (
    'Aristotle is preparing the story…',
    'Aristóteles prepara a história…',
  ),
  '¡Terminaste la historia! Gracias por ayudarme.': (
    'You finished the story! Thank you for helping me.',
    'Você terminou a história! Obrigado por me ajudar.',
  ),
  'Ver el final': ('See the ending', 'Ver o final'),
  'Seguir la historia': ('Go on with the story', 'Continuar a história'),
  'Fin de la historia': ('End of the story', 'Fim da história'),
  'Escena {} de {}': ('Scene {} of {}', 'Cena {} de {}'),
  'Se quitan': ('Taken away', 'São retirados'),
  'Sube {} {}': ('Goes up {} {}', 'Sobe {} {}'),
  'Baja {} {}': ('Goes down {} {}', 'Desce {} {}'),
  'metros': ('meters', 'metros'),
  'grados': ('degrees', 'graus'),

  // Chat
  'Aristóteles': ('Aristotle', 'Aristóteles'),
  '¿Qué es una variable?': ('What is a variable?', 'O que é uma variável?'),
  '¿Para qué sirve la balanza?': ('What is the scale for?', 'Para que serve a balança?'),
  '¿Cómo gano dracmas?': ('How do I win drachmas?', 'Como ganho dracmas?'),
  '¿Borrar la conversación?': ('Delete the conversation?', 'Apagar a conversa?'),
  'No podrás volver a leerla.': (
    'You will not be able to read it again.',
    'Você não poderá lê-la de novo.',
  ),
  'Borrar': ('Delete', 'Apagar'),
  'Borrar la conversación': ('Delete the conversation', 'Apagar a conversa'),
  'Pregúntame lo que no entiendas. La respuesta del ejercicio la descubres tú.': (
    'Ask me what you do not understand. You find the answer to the exercise yourself.',
    'Pergunte o que você não entende. A resposta do exercício, quem descobre é você.',
  ),
  'Estoy pensando…': ('I am thinking…', 'Estou pensando…'),
  'Tu pregunta': ('Your question', 'Sua pergunta'),
  'Enviar': ('Send', 'Enviar'),
  'Tú:': ('You:', 'Você:'),
  'Pide ayuda a alguien': ('Ask someone for help', 'Peça ajuda a alguém'),
  'Emergencias: 911': ('Emergencies: 911', 'Emergências: 911'),

  // Configuración
  'Configuración': ('Settings', 'Configurações'),
  'Elige cómo quieres ver y usar la app.': (
    'Choose how you want to see and use the app.',
    'Escolha como você quer ver e usar o app.',
  ),
  'Idioma': ('Language', 'Idioma'),
  'Idioma de la app': ('App language', 'Idioma do app'),
  'Apariencia': ('Appearance', 'Aparência'),
  'Tema': ('Theme', 'Tema'),
  'Claro': ('Light', 'Claro'),
  'Oscuro': ('Dark', 'Escuro'),
  'Igual que el celular': ('Same as the phone', 'Igual ao celular'),
  'Modo daltónico': ('Color-blind mode', 'Modo daltônico'),
  'Ninguno': ('None', 'Nenhum'),
  'Confundo rojo y verde': ('I mix up red and green', 'Confundo vermelho e verde'),
  'Confundo azul y amarillo': ('I mix up blue and yellow', 'Confundo azul e amarelo'),
  'Alto contraste': ('High contrast', 'Alto contraste'),
  'Reducir movimiento': ('Reduce motion', 'Reduzir movimento'),
  'Lectura': ('Reading', 'Leitura'),
  'Tamaño de letra': ('Text size', 'Tamanho da letra'),
  'Normal': ('Normal', 'Normal'),
  'Grande': ('Large', 'Grande'),
  'Muy grande': ('Very large', 'Muito grande'),
  'Estilo de letra': ('Text style', 'Estilo da letra'),
  'Lexend, fácil de leer': ('Lexend, easy to read', 'Lexend, fácil de ler'),
  'La letra del celular': ('The phone font', 'A letra do celular'),
  'Modo dislexia': ('Dyslexia mode', 'Modo dislexia'),
  'Más espacio entre letras y líneas.': (
    'More space between letters and lines.',
    'Mais espaço entre letras e linhas.',
  ),
  'Ejercicios': ('Exercises', 'Exercícios'),
  'Modo sin tiempo': ('No-time mode', 'Modo sem tempo'),
  'La app no mide cuánto tardas.': (
    'The app does not measure how long you take.',
    'O app não mede quanto você demora.',
  ),
  'Volver a lo normal': ('Back to normal', 'Voltar ao normal'),

  // Dibujos, medalla y espera de las historias
  '{}. Pesa igual que: {}': ('{}. It weighs the same as: {}', '{}. Pesa o mesmo que: {}'),
  '¿Hacia dónde vas?': ('Which way do you go?', 'Para que lado você vai?'),
  'Avanza {}': ('Go forward {}', 'Avance {}'),
  'Retrocede {}': ('Go back {}', 'Volte {}'),
  'Empieza en {}': ('Start at {}', 'Comece em {}'),
  'Multiplica los lados para llenar cada parte.': (
    'Multiply the sides to fill each part.',
    'Multiplique os lados para preencher cada parte.',
  ),
  'Busca los lados: ¿qué se repite en todas las partes?': (
    'Find the sides: what repeats in every part?',
    'Procure os lados: o que se repete em todas as partes?',
  ),
  'Un rectángulo. Lados: {} y {}.': (
    'A rectangle. Sides: {} and {}.',
    'Um retângulo. Lados: {} e {}.',
  ),
  'Un rectángulo con estas partes: {}. Faltan los lados.': (
    'A rectangle with these parts: {}. The sides are missing.',
    'Um retângulo com estas partes: {}. Faltam os lados.',
  ),
  '1 manzana': ('1 apple', '1 maçã'),
  '{} manzanas': ('{} apples', '{} maçãs'),
  '1 bolsa con {}': ('1 bag with {}', '1 sacola com {}'),
  '{} bolsas con {} cada una': ('{} bags with {} each', '{} sacolas com {} cada uma'),
  'Cada bolsa guarda x manzanas.': ('Each bag holds x apples.', 'Cada sacola guarda x maçãs.'),
  'Cada bolsa vale {}.': ('Each bag is worth {}.', 'Cada sacola vale {}.'),
  'Cada bolsa guarda 1 manzana.': ('Each bag holds 1 apple.', 'Cada sacola guarda 1 maçã.'),
  'Cada bolsa guarda {} manzanas.': ('Each bag holds {} apples.', 'Cada sacola guarda {} maçãs.'),
  '{} de {} para tu medalla': ('{} of {} for your medal', '{} de {} para sua medalha'),
  'Ayuda a Aristóteles en cinco escenas.': (
    'Help Aristotle in five scenes.',
    'Ajude Aristóteles em cinco cenas.',
  ),
  'Aristóteles está escribiendo tu historia': (
    'Aristotle is writing your story',
    'Aristóteles está escrevendo sua história',
  ),
  'Aristóteles está escribiendo lo que sigue': (
    'Aristotle is writing what comes next',
    'Aristóteles está escrevendo o que vem depois',
  ),
  'Es solo para ti. Tarda unos segundos.': (
    'It is just for you. It takes a few seconds.',
    'É só para você. Demora alguns segundos.',
  ),
  'Aristóteles no pudo escribir la historia. Tu avance está guardado.': (
    'Aristotle could not write the story. Your progress is saved.',
    'Aristóteles não conseguiu escrever a história. Seu progresso está salvo.',
  ),
  'Intentar otra vez': ('Try once more', 'Tentar outra vez'),

  // Voz
  'es igual a': ('equals', 'é igual a'),
  'por': ('times', 'vezes'),
  'Escuchar': ('Listen', 'Ouvir'),
  'Callar': ('Stop', 'Parar'),
  'Opciones: {}.': ('Choices: {}.', 'Opções: {}.'),
  'Tu celular no tiene voz para este idioma.': (
    'Your phone has no voice for this language.',
    'Seu celular não tem voz para este idioma.',
  ),
  'Escuchar los textos': ('Listen to the texts', 'Ouvir os textos'),
  'Voz normal': ('Normal voice', 'Voz normal'),
  'Voz lenta': ('Slow voice', 'Voz lenta'),
  'Sin botones de voz': ('No voice buttons', 'Sem botões de voz'),

  // Dibujos de 10.º y bachillerato
  '1 caja con {}': ('1 box with {}', '1 caixa com {}'),
  '{} cajas con {} cada una': ('{} boxes with {} each', '{} caixas com {} cada uma'),
  'Cada caja guarda y manzanas.': ('Each box holds y apples.', 'Cada caixa guarda y maçãs.'),
  'Cada caja vale {}.': ('Each box is worth {}.', 'Cada caixa vale {}.'),
  'Cada caja guarda 1 manzana.': ('Each box holds 1 apple.', 'Cada caixa guarda 1 maçã.'),
  'Cada caja guarda {} manzanas.': ('Each box holds {} apples.', 'Cada caixa guarda {} maçãs.'),
  'Un cuadrado. Cada lado mide x.': (
    'A square. Each side measures x.',
    'Um quadrado. Cada lado mede x.',
  ),
  '¿Qué número, multiplicado por sí mismo, da {}?': (
    'Which number, multiplied by itself, makes {}?',
    'Que número, multiplicado por ele mesmo, dá {}?',
  ),
  'El lado izquierdo pesa más.': ('The left side weighs more.', 'O lado esquerdo pesa mais.'),
  'El lado izquierdo pesa más, o igual.': (
    'The left side weighs more, or the same.',
    'O lado esquerdo pesa mais, ou igual.',
  ),
  'El lado izquierdo pesa menos.': ('The left side weighs less.', 'O lado esquerdo pesa menos.'),
  'El lado izquierdo pesa menos, o igual.': (
    'The left side weighs less, or the same.',
    'O lado esquerdo pesa menos, ou igual.',
  ),
  'A la izquierda: {}. A la derecha: {}.': (
    'On the left: {}. On the right: {}.',
    'À esquerda: {}. À direita: {}.',
  ),
  'Sirven el {} y todos los números mayores.': (
    '{} and all greater numbers work.',
    'Servem o {} e todos os números maiores.',
  ),
  'Sirven el {} y todos los números menores.': (
    '{} and all smaller numbers work.',
    'Servem o {} e todos os números menores.',
  ),
  'Sirven los números mayores que {}, pero no el {}.': (
    'Numbers greater than {} work, but not {}.',
    'Servem os números maiores que {}, mas não o {}.',
  ),
  'Sirven los números menores que {}, pero no el {}.': (
    'Numbers smaller than {} work, but not {}.',
    'Servem os números menores que {}, mas não o {}.',
  ),
  '¿Cuánto cambia la altura por cada paso a la derecha?': (
    'How much does the height change for each step to the right?',
    'Quanto muda a altura a cada passo para a direita?',
  ),
  'Una recta pasa por {} y {}.': ('A line goes through {} and {}.', 'Uma reta passa por {} e {}.'),
  '¿Cuántas veces multiplicas por {} para llegar a {}?': (
    'How many times do you multiply by {} to reach {}?',
    'Quantas vezes você multiplica por {} para chegar a {}?',
  ),
  'Multiplicaste 1 vez por {}.': ('You multiplied once by {}.', 'Você multiplicou 1 vez por {}.'),
  'Multiplicaste {} veces por {}.': (
    'You multiplied {} times by {}.',
    'Você multiplicou {} vezes por {}.',
  ),
  'Empieza en {} y llega a {}.': ('Start at {} and reach {}.', 'Comece em {} e chegue a {}.'),
  'mayor que': ('greater than', 'maior que'),
  'menor que': ('less than', 'menor que'),
  'mayor o igual que': ('greater than or equal to', 'maior ou igual a'),
  'menor o igual que': ('less than or equal to', 'menor ou igual a'),
  'f de {}': ('f of {}', 'f de {}'),
  'entre': ('divided by', 'dividido por'),
  'Memoria': ('Memory', 'Memória'),
  'Juegos': ('Games', 'Jogos'),
  'Une cada operación con su resultado.': (
    'Match each operation with its result.',
    'Una cada operação ao seu resultado.',
  ),
  'Elige una isla para jugar.': ('Choose an island to play.', 'Escolha uma ilha para jogar.'),
  'Aristóteles prepara las cartas…': (
    'Aristotle is preparing the cards…',
    'Aristóteles prepara as cartas…',
  ),
  'Toca una operación y después su resultado.': (
    'Tap an operation and then its result.',
    'Toque em uma operação e depois no resultado.',
  ),
  'Voltea una operación y busca su resultado.': (
    'Turn over an operation and find its result.',
    'Vire uma operação e encontre o resultado.',
  ),
  'Operación': ('Operation', 'Operação'),
  'Resultado': ('Result', 'Resultado'),
  'Operación {}, tapada': ('Operation {}, face down', 'Operação {}, virada'),
  'Resultado {}, tapado': ('Result {}, face down', 'Resultado {}, virado'),
  'Encontrada': ('Found', 'Encontrada'),
  'Aquí': ('Here', 'Aqui'),
  '¡Muy bien! Encontraste todas las parejas.': (
    'Well done! You found all the pairs.',
    'Muito bem! Você encontrou todos os pares.',
  ),
  'No son pareja. Míralas con calma y toca otra carta.': (
    'They are not a pair. Take your time and tap another card.',
    'Não são um par. Olhe com calma e toque em outra carta.',
  ),
  'Parejas encontradas: {} de {}': ('Pairs found: {} of {}', 'Pares encontrados: {} de {}'),
  'Jugar otra vez': ('Play again', 'Jogar de novo'),
  'Jugar con las cartas a la vista': ('Play with the cards face up', 'Jogar com as cartas à vista'),
};
