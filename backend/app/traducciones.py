"""Cada texto en español con su versión en inglés y en portugués.

Al cambiar un texto en el código o en una migración, hay que cambiarlo también aquí:
tests/test_idiomas.py avisa si falta alguno.
"""

TRADUCCIONES: dict[str, tuple[str, str]] = {
    # ---------- Cuentas y correos ----------
    "Ese apodo o ese correo ya está registrado.": (
        "That nickname or email is already registered.",
        "Esse apelido ou esse e-mail já está cadastrado."),
    "Ese correo ya está registrado.": (
        "That email is already registered.", "Esse e-mail já está cadastrado."),
    "Demasiados intentos. Espera un momento y vuelve a probar.": (
        "Too many tries. Wait a moment and try again.",
        "Muitas tentativas. Espere um momento e tente de novo."),
    "El usuario o la contraseña no coinciden.": (
        "The username or password is not correct.", "O usuário ou a senha não está correto."),
    "La contraseña no es correcta.": ("The password is not correct.", "A senha não está correta."),
    "El código no es correcto o ya venció. Pide uno nuevo.": (
        "The code is not correct or has expired. Ask for a new one.",
        "O código não está correto ou já venceu. Peça um novo."),
    "Inicia sesión para continuar.": ("Log in to continue.", "Entre na sua conta para continuar."),
    "Esta opción es solo para tutores.": (
        "This option is only for tutors.", "Esta opção é só para tutores."),
    "Esta opción es solo para estudiantes.": (
        "This option is only for students.", "Esta opção é só para estudantes."),
    "Te enviamos un correo. Si no llega en un minuto, revisa la carpeta de spam.": (
        "We sent you an email. If it does not arrive in a minute, check your spam folder.",
        "Enviamos um e-mail para você. Se não chegar em um minuto, veja a pasta de spam."),
    "Si ese correo tiene una cuenta, te enviamos un código. Si no llega en un minuto, revisa la carpeta de spam.": (
        "If that email has an account, we sent you a code. If it does not arrive in a minute, check your spam folder.",
        "Se esse e-mail tem uma conta, enviamos um código. Se não chegar em um minuto, veja a pasta de spam."),
    "Ya tienes una cuenta en Aristóteles": (
        "You already have an Aristóteles account", "Você já tem uma conta no Aristóteles"),
    "Hola, {usuario}.\n\nEste correo ya tiene una cuenta. Entra con él o, si olvidaste la contraseña, usa la opción de recuperar la cuenta.\nSi no fuiste tú, ignora este correo.": (
        "Hello, {usuario}.\n\nThis email already has an account. Log in with it or, if you forgot your password, use the option to recover your account.\nIf this was not you, ignore this email.",
        "Olá, {usuario}.\n\nEste e-mail já tem uma conta. Entre com ele ou, se esqueceu a senha, use a opção de recuperar a conta.\nSe não foi você, ignore este e-mail."),
    "Tu código para confirmar el correo": (
        "Your code to confirm your email", "Seu código para confirmar o e-mail"),
    "Hola.\n\nTu código es: {codigo}\n\nSirve durante {minutos} minutos. No lo compartas con nadie.\nSi no lo pediste, ignora este correo.": (
        "Hello.\n\nYour code is: {codigo}\n\nIt works for {minutos} minutes. Do not share it with anyone.\nIf you did not ask for it, ignore this email.",
        "Olá.\n\nSeu código é: {codigo}\n\nEle vale por {minutos} minutos. Não compartilhe com ninguém.\nSe você não pediu, ignore este e-mail."),
    "Tu código para recuperar la cuenta": (
        "Your code to recover your account", "Seu código para recuperar a conta"),
    "Hola, {usuario}.\n\nTu código es: {codigo}\n\nSirve durante {minutos} minutos. No lo compartas con nadie.\nSi no lo pediste, ignora este correo: tu contraseña no cambia.": (
        "Hello, {usuario}.\n\nYour code is: {codigo}\n\nIt works for {minutos} minutes. Do not share it with anyone.\nIf you did not ask for it, ignore this email: your password does not change.",
        "Olá, {usuario}.\n\nSeu código é: {codigo}\n\nEle vale por {minutos} minutos. Não compartilhe com ninguém.\nSe você não pediu, ignore este e-mail: sua senha não muda."),

    # ---------- Cursos ----------
    "No encontramos ese código. Revísalo con tu tutor.": (
        "We could not find that code. Check it with your tutor.",
        "Não encontramos esse código. Confira com seu tutor."),
    "No tienes un curso con ese número.": (
        "You do not have a course with that number.", "Você não tem um curso com esse número."),
    "Ese estudiante no está en ese curso.": (
        "That student is not in that course.", "Esse estudante não está nesse curso."),
    "No encontramos ese curso abierto.": (
        "We could not find that open course.", "Não encontramos esse curso aberto."),
    "No estás en ese curso.": ("You are not in that course.", "Você não está nesse curso."),
    "Tu tutor todavía no abre esta isla.": (
        "Your tutor has not opened this island yet.", "Seu tutor ainda não abriu esta ilha."),
    "Esa isla no está en este curso.": (
        "That island is not in this course.", "Essa ilha não está neste curso."),
    "Este curso todavía no tiene ese tema.": (
        "This course does not have that topic yet.", "Este curso ainda não tem esse tema."),
    "Entra al curso para ver su tabla.": (
        "Join the course to see its leaderboard.", "Entre no curso para ver a tabela."),
    "Reto de Enteros": ("Integers Challenge", "Desafio dos Inteiros"),
    "Tu apodo": ("Your nickname", "Seu apelido"),
    "Tus aciertos y errores": ("Your right and wrong answers", "Seus acertos e erros"),
    "Cuántas veces intentas cada ejercicio": (
        "How many times you try each exercise", "Quantas vezes você tenta cada exercício"),
    "Las pistas que usas": ("The hints you use", "As dicas que você usa"),
    "El tiempo que practicas": ("How long you practice", "O tempo que você pratica"),
    "Tu avance en cada tema": ("Your progress in each topic", "Seu avanço em cada tema"),
    "Cuántos ejercicios respondes bien": (
        "How many exercises you get right", "Quantos exercícios você acerta"),
    "Tu puesto en la tabla de este curso": (
        "Your place on this course's leaderboard", "Seu lugar na tabela deste curso"),

    # ---------- Ejercicios, retos, tienda e historias ----------
    "Aristóteles está preparando más ejercicios. Prueba en un momento.": (
        "Aristóteles is preparing more exercises. Try again in a moment.",
        "Aristóteles está preparando mais exercícios. Tente daqui a pouco."),
    "No encontramos ese ejercicio.": (
        "We could not find that exercise.", "Não encontramos esse exercício."),
    "Ya resolviste este ejercicio.": (
        "You already solved this exercise.", "Você já resolveu este exercício."),
    "Esa respuesta no está entre las opciones.": (
        "That answer is not one of the options.", "Essa resposta não está entre as opções."),
    "Ya viste todas las pistas de este ejercicio.": (
        "You have seen all the hints for this exercise.",
        "Você já viu todas as dicas deste exercício."),
    "¡Muy bien!": ("Well done!", "Muito bem!"),
    "Casi. Inténtalo otra vez o pide una pista.": (
        "Almost. Try again or ask for a hint.", "Quase. Tente de novo ou peça uma dica."),
    "¡Muy bien! {cuenta}.": ("Well done! {cuenta}.", "Muito bem! {cuenta}."),
    "Casi. {cuenta}. La próxima te saldrá.": (
        "Almost. {cuenta}. You will get it next time.",
        "Quase. {cuenta}. Na próxima você consegue."),
    "No encontramos ese reto.": (
        "We could not find that challenge.", "Não encontramos esse desafio."),
    "Ya respondiste este reto.": (
        "You already answered this challenge.", "Você já respondeu este desafio."),
    "Ese artículo no está en la tienda.": (
        "That item is not in the shop.", "Esse item não está na loja."),
    "Ya tienes este artículo.": ("You already have this item.", "Você já tem este item."),
    "Te faltan {faltan} dracmas.": (
        "You need {faltan} more drachmas.", "Faltam {faltan} dracmas."),
    "Gafas": ("Glasses", "Óculos"),
    "Broche": ("Brooch", "Broche"),
    "Bufanda": ("Scarf", "Cachecol"),
    "Playa": ("Beach", "Praia"),
    "Noche": ("Night", "Noite"),
    "Templo": ("Temple", "Templo"),
    "Barco del sol": ("Sun boat", "Barco do sol"),
    "Barco de la luna": ("Moon boat", "Barco da lua"),
    "Barco de la estrella": ("Star boat", "Barco da estrela"),
    "Todavía no hay historias en esta isla.": (
        "There are no stories on this island yet.",
        "Ainda não há histórias nesta ilha."),
    "No encontramos esa historia.": (
        "We could not find that story.", "Não encontramos essa história."),

    # ---------- Chat del estudiante ----------
    "Aristóteles no pudo responder. Prueba otra vez en un momento.": (
        "Aristóteles could not answer. Try again in a moment.",
        "Aristóteles não conseguiu responder. Tente de novo daqui a pouco."),
    "Has preguntado mucho. Descansa unos minutos y seguimos.": (
        "You have asked a lot. Rest for a few minutes and we will continue.",
        "Você perguntou bastante. Descanse uns minutos e continuamos."),
    "No encontramos ese ejercicio sin resolver.": (
        "We could not find that unsolved exercise.",
        "Não encontramos esse exercício sem resolver."),
    "Gracias por contármelo. Lo que sientes es importante y no es tu culpa. Yo soy un programa y no puedo ayudarte con esto, pero una persona sí. Habla hoy con un adulto de confianza: alguien de tu familia, tu docente o el DECE de tu colegio. Si estás en peligro ahora, llama al 911.": (
        "Thank you for telling me. What you feel matters and it is not your fault. I am a computer program and I cannot help you with this, but a person can. Talk today with an adult you trust: someone in your family, your teacher or your school counselor (DECE). If you are in danger now, call 911.",
        "Obrigado por me contar. O que você sente é importante e não é sua culpa. Eu sou um programa e não posso ajudar com isso, mas uma pessoa pode. Fale hoje com um adulto de confiança: alguém da sua família, seu professor ou a orientação da sua escola (DECE). Se você está em perigo agora, ligue para o 911."),
    "Mejor no escribas aquí datos personales, como tu teléfono, tu correo o tu dirección. No los guardé. ¿Te ayudo con algo de matemáticas?": (
        "Please do not write personal information here, like your phone number, your email or your address. I did not save it. Can I help you with some math?",
        "É melhor não escrever aqui dados pessoais, como seu telefone, seu e-mail ou seu endereço. Eu não guardei. Posso ajudar com algo de matemática?"),
    "De eso no sé mucho. Yo te ayudo con las matemáticas y con la app. ¿Qué ejercicio quieres entender?": (
        "I do not know much about that. I can help you with math and with the app. Which exercise do you want to understand?",
        "Disso eu não sei muito. Eu ajudo com a matemática e com o app. Qual exercício você quer entender?"),
    "¡De nada! Me gusta aprender contigo. Aquí estoy cuando me necesites.": (
        "You are welcome! I like learning with you. I am here when you need me.",
        "De nada! Gosto de aprender com você. Estou aqui quando precisar."),
    "Es normal que cueste al principio, y pedir ayuda está muy bien. Vamos despacio: cuéntame qué ejercicio tienes o qué palabra no entiendes, y empezamos por el primer paso.": (
        "It is normal for this to be hard at first, and asking for help is great. Let us go slowly: tell me which exercise you have or which word you do not understand, and we will start with the first step.",
        "É normal ser difícil no começo, e pedir ajuda é muito bom. Vamos devagar: diga qual exercício você tem ou que palavra não entende, e começamos pelo primeiro passo."),
    "No entendí bien tu pregunta. ¿Me la escribes con otras palabras?": (
        "I did not understand your question well. Can you write it in other words?",
        "Não entendi bem sua pergunta. Pode escrever com outras palavras?"),
    "La respuesta la descubres tú, y sé que puedes. Lee el ejercicio despacio y busca la operación. Si te trabas, toca el botón Pista y vamos paso a paso.": (
        "You will find the answer yourself, and I know you can. Read the exercise slowly and look for the operation. If you get stuck, tap the Hint button and we will go step by step.",
        "Quem descobre a resposta é você, e eu sei que consegue. Leia o exercício devagar e procure a operação. Se travar, toque no botão Dica e vamos passo a passo."),

    # ---------- Chat del tutor ----------
    "La IA no pudo responder. Prueba otra vez en un momento.": (
        "The AI could not answer. Try again in a moment.",
        "A IA não conseguiu responder. Tente de novo daqui a pouco."),
    "No encontramos ese ejercicio por revisar.": (
        "We could not find that exercise to review.",
        "Não encontramos esse exercício para revisar."),
    "No encontramos esa propuesta en este curso.": (
        "We could not find that proposal in this course.",
        "Não encontramos essa proposta neste curso."),

    # ---------- Grados e islas ----------
    "8.º EGB": ("8th grade (EGB)", "8.º ano (EGB)"),
    "9.º EGB": ("9th grade (EGB)", "9.º ano (EGB)"),
    "10.º EGB": ("10th grade (EGB)", "10.º ano (EGB)"),
    "1.º de bachillerato": ("1st year of high school", "1.º ano do ensino médio"),
    "2.º de bachillerato": ("2nd year of high school", "2.º ano do ensino médio"),
    "3.º de bachillerato": ("3rd year of high school", "3.º ano do ensino médio"),
    "Enteros": ("Integers", "Inteiros"),
    "Colina de los signos": ("Hill of Signs", "Colina dos sinais"),
    "Lenguaje algebraico": ("Algebraic language", "Linguagem algébrica"),
    "Bahía de las letras": ("Bay of Letters", "Baía das letras"),
    "Términos semejantes": ("Like terms", "Termos semelhantes"),
    "Valle de las parejas": ("Valley of Pairs", "Vale dos pares"),
    "Valores": ("Values", "Valores"),
    "Mirador de los valores": ("Values Lookout", "Mirante dos valores"),
    "Balanza": ("Balance", "Balança"),
    "La balanza mágica": ("The Magic Balance", "A balança mágica"),
    "Polinomios": ("Polynomials", "Polinômios"),
    "Puerto de los términos": ("Port of Terms", "Porto dos termos"),
    "Productos notables": ("Special products", "Produtos notáveis"),
    "Plaza de los cuadrados": ("Square of Squares", "Praça dos quadrados"),
    "Factorización": ("Factoring", "Fatoração"),
    "Taller de las piezas": ("Workshop of Pieces", "Oficina das peças"),
    "Sistemas de ecuaciones": ("Systems of equations", "Sistemas de equações"),
    "Cruce de los caminos": ("The Crossroads", "Encontro dos caminhos"),
    "Ecuaciones cuadráticas": ("Quadratic equations", "Equações quadráticas"),
    "Arco del puente": ("Arch of the Bridge", "Arco da ponte"),
    "Funciones": ("Functions", "Funções"),
    "Molino de las funciones": ("Mill of Functions", "Moinho das funções"),
    "Inecuaciones": ("Inequalities", "Inequações"),
    "Orilla de los límites": ("Shore of Limits", "Margem dos limites"),
    "Exponenciales": ("Exponentials", "Exponenciais"),
    "Volcán de las potencias": ("Volcano of Powers", "Vulcão das potências"),
    "Logaritmos": ("Logarithms", "Logaritmos"),
    "Cueva de los logaritmos": ("Cave of Logarithms", "Caverna dos logaritmos"),
    "Matrices": ("Matrices", "Matrizes"),
    "Jardín de las matrices": ("Garden of Matrices", "Jardim das matrizes"),
    "Repaso general": ("General review", "Revisão geral"),
    "Faro de la universidad": ("University Lighthouse", "Farol da universidade"),

    # ---------- Pistas y explicaciones: Enteros ----------
    "Imagina una recta numérica. Empieza en el primer número.": (
        "Imagine a number line. Start at the first number.",
        "Imagine uma reta numérica. Comece no primeiro número."),
    "Si sumas un número positivo, avanza a la derecha. Si sumas uno negativo, avanza a la izquierda.": (
        "If you add a positive number, move right. If you add a negative number, move left.",
        "Se você soma um número positivo, ande para a direita. Se soma um negativo, ande para a esquerda."),
    "Cuenta los pasos de uno en uno. El número donde te detienes es la respuesta.": (
        "Count the steps one by one. The number where you stop is the answer.",
        "Conte os passos de um em um. O número onde você para é a resposta."),
    "Sumar un positivo es avanzar a la derecha en la recta. Sumar un negativo es avanzar a la izquierda.": (
        "Adding a positive number is moving right on the line. Adding a negative number is moving left.",
        "Somar um positivo é andar para a direita na reta. Somar um negativo é andar para a esquerda."),
    "Una resta se puede cambiar por una suma.": (
        "A subtraction can be changed into an addition.",
        "Uma subtração pode virar uma soma."),
    "Deja igual el primer número. Cambia la resta por suma y cambia el signo del segundo número.": (
        "Keep the first number. Change the subtraction to addition and change the sign of the second number.",
        "Deixe igual o primeiro número. Troque a subtração por soma e troque o sinal do segundo número."),
    "Ahora usa la recta numérica: positivo a la derecha, negativo a la izquierda.": (
        "Now use the number line: positive to the right, negative to the left.",
        "Agora use a reta numérica: positivo para a direita, negativo para a esquerda."),
    "Restar un número es lo mismo que sumar su opuesto.": (
        "Subtracting a number is the same as adding its opposite.",
        "Subtrair um número é o mesmo que somar o seu oposto."),
    "Primero multiplica los números sin mirar los signos.": (
        "First multiply the numbers without looking at the signs.",
        "Primeiro multiplique os números sem olhar os sinais."),
    "Primero divide los números sin mirar los signos.": (
        "First divide the numbers without looking at the signs.",
        "Primeiro divida os números sem olhar os sinais."),
    "Ahora mira los signos de los dos números. ¿Son iguales o diferentes?": (
        "Now look at the signs of the two numbers. Are they the same or different?",
        "Agora olhe os sinais dos dois números. São iguais ou diferentes?"),
    "Signos iguales: el resultado es positivo. Signos diferentes: el resultado es negativo.": (
        "Same signs: the result is positive. Different signs: the result is negative.",
        "Sinais iguais: o resultado é positivo. Sinais diferentes: o resultado é negativo."),
    "Se multiplican los números sin signo. Signos iguales dan positivo y signos diferentes dan negativo.": (
        "Multiply the numbers without signs. Same signs give a positive and different signs give a negative.",
        "Multiplicam-se os números sem sinal. Sinais iguais dão positivo e sinais diferentes dão negativo."),
    "Se dividen los números sin signo. Signos iguales dan positivo y signos diferentes dan negativo.": (
        "Divide the numbers without signs. Same signs give a positive and different signs give a negative.",
        "Dividem-se os números sem sinal. Sinais iguais dão positivo e sinais diferentes dão negativo."),
    "Busca los dos números de la historia.": (
        "Look for the two numbers in the story.", "Procure os dois números da história."),
    "Subir, ganar o recibir es positivo. Bajar, gastar o perder es negativo.": (
        "Going up, winning or receiving is positive. Going down, spending or losing is negative.",
        "Subir, ganhar ou receber é positivo. Descer, gastar ou perder é negativo."),
    "Suma los dos números con ayuda de la recta numérica.": (
        "Add the two numbers with the help of the number line.",
        "Some os dois números com a ajuda da reta numérica."),
    "Lo que sube o se gana es positivo. Lo que baja o se gasta es negativo. Después se suman.": (
        "What goes up or is won is positive. What goes down or is spent is negative. Then add them.",
        "O que sobe ou se ganha é positivo. O que desce ou se gasta é negativo. Depois se somam."),

    # ---------- Lenguaje algebraico ----------
    "La letra x representa un número que no conocemos.": (
        "The letter x stands for a number we do not know.",
        "A letra x representa um número que não conhecemos."),
    "Busca la palabra clave: más es sumar, menos es restar, doble o veces es multiplicar, mitad o parte es dividir.": (
        "Look for the key word: plus is adding, minus is subtracting, twice or times is multiplying, half or a third is dividing.",
        "Procure a palavra-chave: mais é somar, menos é subtrair, dobro ou vezes é multiplicar, metade ou parte é dividir."),
    "Fíjate en el orden: lo que se dice primero se escribe primero.": (
        "Look at the order: what is said first is written first.",
        "Preste atenção na ordem: o que se diz primeiro se escreve primeiro."),
    "La letra x representa el número que no conocemos.": (
        "The letter x stands for the number we do not know.",
        "A letra x representa o número que não conhecemos."),
    "La letra x representa un número que no conocemos. En esta frase hay dos operaciones.": (
        "The letter x stands for a number we do not know. This phrase has two operations.",
        "A letra x representa um número que não conhecemos. Nesta frase há duas operações."),
    "¿Qué se multiplica: solo el número, o toda la suma o resta?": (
        "What is multiplied: only the number, or the whole sum or difference?",
        "O que se multiplica: só o número, ou toda a soma ou diferença?"),
    "Si se multiplica toda la suma o resta, va entre paréntesis.": (
        "If the whole sum or difference is multiplied, it goes in parentheses.",
        "Se toda a soma ou diferença é multiplicada, ela vai entre parênteses."),
    "La letra x representa el número que no conocemos. Los paréntesis indican que se multiplica todo lo de adentro.": (
        "The letter x stands for the number we do not know. The parentheses show that everything inside is multiplied.",
        "A letra x representa o número que não conhecemos. Os parênteses indicam que tudo o que está dentro é multiplicado."),

    # ---------- Términos semejantes ----------
    "Imagina que x es una caja. ¿Cuántas cajas hay en total?": (
        "Imagine that x is a box. How many boxes are there in total?",
        "Imagine que x é uma caixa. Quantas caixas há no total?"),
    "Junta solo los números que acompañan a la x.": (
        "Combine only the numbers next to the x.", "Junte só os números que acompanham o x."),
    "La x no cambia: 1 caja más otra caja son 2 cajas, no una cosa distinta.": (
        "The x does not change: 1 box plus another box is 2 boxes, not something different.",
        "O x não muda: 1 caixa mais outra caixa são 2 caixas, não uma coisa diferente."),
    "Los términos con x se juntan sumando o restando sus números. La x se queda igual.": (
        "Terms with x are combined by adding or subtracting their numbers. The x stays the same.",
        "Os termos com x se juntam somando ou subtraindo seus números. O x fica igual."),
    "Busca los términos que tienen x.": (
        "Look for the terms that have x.", "Procure os termos que têm x."),
    "Junta solo los términos que tienen x.": (
        "Combine only the terms that have x.", "Junte só os termos que têm x."),
    "El número sin x no se junta con ellos: se queda aparte.": (
        "The number without x is not combined with them: it stays separate.",
        "O número sem x não se junta com eles: fica separado."),
    "Solo se juntan los términos que tienen x. El número sin x se queda aparte.": (
        "Only the terms that have x are combined. The number without x stays separate.",
        "Só se juntam os termos que têm x. O número sem x fica separado."),

    # ---------- Valores ----------
    "La x es el lugar donde va el número que te dan.": (
        "The x is the place where the given number goes.",
        "O x é o lugar onde vai o número que dão para você."),
    "Quita la x y escribe el número en su lugar.": (
        "Take out the x and write the number in its place.",
        "Tire o x e escreva o número no lugar dele."),
    "Si hay un número pegado a la x, se multiplica. Después calcula.": (
        "If there is a number right next to the x, multiply. Then calculate.",
        "Se há um número grudado no x, multiplique. Depois calcule."),
    "Se cambia la x por su valor y se calcula.": (
        "Replace the x with its value and calculate.", "Troca-se o x pelo seu valor e calcula-se."),
    "Un número pegado a la x significa multiplicar. Haz primero esa multiplicación.": (
        "A number right next to the x means multiply. Do that multiplication first.",
        "Um número grudado no x significa multiplicar. Faça primeiro essa multiplicação."),
    "Al final suma o resta el otro número.": (
        "At the end, add or subtract the other number.", "No final, some ou subtraia o outro número."),
    "Se cambia la x por su valor. Primero se multiplica y después se suma o se resta.": (
        "Replace the x with its value. First multiply and then add or subtract.",
        "Troca-se o x pelo seu valor. Primeiro se multiplica e depois se soma ou se subtrai."),

    # ---------- Balanza ----------
    "Una ecuación es como una balanza: los dos lados pesan lo mismo.": (
        "An equation is like a balance: both sides weigh the same.",
        "Uma equação é como uma balança: os dois lados pesam o mesmo."),
    "Queremos dejar la x sola. ¿Qué operación la acompaña?": (
        "We want to leave the x alone. Which operation is with it?",
        "Queremos deixar o x sozinho. Que operação está com ele?"),
    "Haz la operación contraria en los dos lados: sumar y restar son contrarias; multiplicar y dividir también.": (
        "Do the opposite operation on both sides: adding and subtracting are opposites; so are multiplying and dividing.",
        "Faça a operação contrária nos dois lados: somar e subtrair são contrárias; multiplicar e dividir também."),
    "Se hace la operación contraria en los dos lados para dejar la x sola.": (
        "Do the opposite operation on both sides to leave the x alone.",
        "Faz-se a operação contrária nos dois lados para deixar o x sozinho."),
    "Primero quita el número que está solo, con la operación contraria en los dos lados.": (
        "First remove the number that is alone, with the opposite operation on both sides.",
        "Primeiro tire o número que está sozinho, com a operação contrária nos dois lados."),
    "Después divide los dos lados para el número que multiplica a la x.": (
        "Then divide both sides by the number that multiplies the x.",
        "Depois divida os dois lados pelo número que multiplica o x."),
    "Primero se quita el número que está solo. Después se divide para el número que multiplica a la x.": (
        "First remove the number that is alone. Then divide by the number that multiplies the x.",
        "Primeiro se tira o número que está sozinho. Depois se divide pelo número que multiplica o x."),

    "Cada x es una bolsa con la misma cantidad adentro.": (
        "Each x is a bag with the same amount inside.",
        "Cada x é uma sacola com a mesma quantidade dentro."),
    "Primero junta las bolsas: ¿cuántas x hay en total?": (
        "First put the bags together: how many x are there in total?",
        "Primeiro junte as sacolas: quantos x há no total?"),
    "Después reparte el número del otro lado entre todas las bolsas.": (
        "Then share the number on the other side among all the bags.",
        "Depois reparta o número do outro lado entre todas as sacolas."),
    "Primero se juntan los términos con x. Después se divide para el número que multiplica a la x.": (
        "First combine the terms with x. Then divide by the number that multiplies the x.",
        "Primeiro se juntam os termos com x. Depois se divide pelo número que multiplica o x."),

    # ---------- Polinomios ----------
    "Al sumar, puedes quitar los paréntesis sin cambiar ningún signo.": (
        "When adding, you can remove the parentheses without changing any sign.",
        "Ao somar, você pode tirar os parênteses sem trocar nenhum sinal."),
    "Junta los términos con $x^2$. Después junta los términos con $x$.": (
        "Combine the terms with $x^2$. Then combine the terms with $x$.",
        "Junte os termos com $x^2$. Depois junte os termos com $x$."),
    "$x^2$ y $x$ son distintos: no se juntan entre ellos.": (
        "$x^2$ and $x$ are different: they are not combined with each other.",
        "$x^2$ e $x$ são diferentes: não se juntam entre si."),
    "Se suman los números que acompañan a las letras iguales. El exponente no cambia.": (
        "Add the numbers next to matching letters. The exponent does not change.",
        "Somam-se os números que acompanham as letras iguais. O expoente não muda."),
    "El signo menos cambia el signo de todo lo que está en el segundo paréntesis.": (
        "The minus sign changes the sign of everything in the second parentheses.",
        "O sinal de menos troca o sinal de tudo o que está no segundo parêntese."),
    "Escribe la expresión sin paréntesis, con los signos ya cambiados.": (
        "Write the expression without parentheses, with the signs already changed.",
        "Escreva a expressão sem parênteses, com os sinais já trocados."),
    "Junta los términos con $x^2$ y, aparte, los términos con $x$.": (
        "Combine the terms with $x^2$ and, separately, the terms with $x$.",
        "Junte os termos com $x^2$ e, separadamente, os termos com $x$."),
    "El menos cambia los signos del segundo paréntesis. Después se juntan los términos iguales.": (
        "The minus changes the signs in the second parentheses. Then combine like terms.",
        "O menos troca os sinais do segundo parêntese. Depois se juntam os termos iguais."),
    "Lo que está fuera multiplica a cada término de adentro.": (
        "What is outside multiplies each term inside.",
        "O que está fora multiplica cada termo de dentro."),
    "Multiplica primero los números.": (
        "Multiply the numbers first.", "Multiplique primeiro os números."),
    "Recuerda que $x$ por $x$ es $x^2$.": (
        "Remember that $x$ times $x$ is $x^2$.", "Lembre que $x$ vezes $x$ é $x^2$."),
    "Lo de fuera multiplica a cada término del paréntesis.": (
        "What is outside multiplies each term in the parentheses.",
        "O que está fora multiplica cada termo do parêntese."),

    # ---------- Productos notables ----------
    "Elevar al cuadrado es multiplicar el paréntesis por sí mismo.": (
        "Squaring is multiplying the parentheses by itself.",
        "Elevar ao quadrado é multiplicar o parêntese por ele mesmo."),
    "La respuesta tiene tres partes: el cuadrado del primero, el doble del primero por el segundo y el cuadrado del segundo.": (
        "The answer has three parts: the square of the first, twice the first times the second, and the square of the second.",
        "A resposta tem três partes: o quadrado do primeiro, o dobro do primeiro vezes o segundo e o quadrado do segundo."),
    "No olvides la parte del medio: dos veces el primero por el segundo.": (
        "Do not forget the middle part: two times the first times the second.",
        "Não esqueça a parte do meio: duas vezes o primeiro vezes o segundo."),
    "Es el cuadrado del primero, más el doble del primero por el segundo, más el cuadrado del segundo.": (
        "It is the square of the first, plus twice the first times the second, plus the square of the second.",
        "É o quadrado do primeiro, mais o dobro do primeiro vezes o segundo, mais o quadrado do segundo."),
    "La respuesta tiene tres partes, igual que en el cuadrado de una suma.": (
        "The answer has three parts, just like the square of a sum.",
        "A resposta tem três partes, igual ao quadrado de uma soma."),
    "La parte del medio es negativa. La última es positiva, porque menos por menos es más.": (
        "The middle part is negative. The last part is positive, because minus times minus is plus.",
        "A parte do meio é negativa. A última é positiva, porque menos vezes menos é mais."),
    "Es el cuadrado del primero, menos el doble del primero por el segundo, más el cuadrado del segundo.": (
        "It is the square of the first, minus twice the first times the second, plus the square of the second.",
        "É o quadrado do primeiro, menos o dobro do primeiro vezes o segundo, mais o quadrado do segundo."),
    "Los dos paréntesis tienen lo mismo, pero uno suma y el otro resta.": (
        "Both parentheses have the same things, but one adds and the other subtracts.",
        "Os dois parênteses têm o mesmo, mas um soma e o outro subtrai."),
    "Al multiplicar, las partes del medio se cancelan.": (
        "When you multiply, the middle parts cancel out.",
        "Ao multiplicar, as partes do meio se cancelam."),
    "Queda el cuadrado del primero menos el cuadrado del segundo.": (
        "What is left is the square of the first minus the square of the second.",
        "Fica o quadrado do primeiro menos o quadrado do segundo."),
    "Las partes del medio se cancelan. Queda el cuadrado del primero menos el cuadrado del segundo.": (
        "The middle parts cancel out. What is left is the square of the first minus the square of the second.",
        "As partes do meio se cancelam. Fica o quadrado do primeiro menos o quadrado do segundo."),

    # ---------- Factorización ----------
    "Factorizar es escribir como multiplicación.": (
        "Factoring is writing as a multiplication.", "Fatorar é escrever como multiplicação."),
    "Busca qué número divide a los dos términos. Mira también si los dos tienen $x$.": (
        "Look for a number that divides both terms. Also check if both have $x$.",
        "Procure que número divide os dois termos. Veja também se os dois têm $x$."),
    "Escribe lo común fuera y, dentro del paréntesis, lo que queda al dividir.": (
        "Write the common part outside and, inside the parentheses, what is left after dividing.",
        "Escreva o que é comum fora e, dentro do parêntese, o que sobra ao dividir."),
    "Lo que se repite en los dos términos sale fuera del paréntesis.": (
        "What repeats in both terms goes outside the parentheses.",
        "O que se repete nos dois termos sai para fora do parêntese."),
    "Hay dos cuadrados separados por un signo menos.": (
        "There are two squares separated by a minus sign.",
        "Há dois quadrados separados por um sinal de menos."),
    "Busca la raíz cuadrada de cada uno.": (
        "Find the square root of each one.", "Procure a raiz quadrada de cada um."),
    "Escribe dos paréntesis con esas raíces: en uno se suman y en el otro se restan.": (
        "Write two parentheses with those roots: add them in one and subtract them in the other.",
        "Escreva dois parênteses com essas raízes: em um elas se somam e no outro se subtraem."),
    "Una resta de cuadrados es la suma de sus raíces por la resta de sus raíces.": (
        "A difference of squares is the sum of its roots times the difference of its roots.",
        "Uma diferença de quadrados é a soma das raízes vezes a diferença das raízes."),
    "Busca dos números que multiplicados den el último número.": (
        "Look for two numbers that multiply to give the last number.",
        "Procure dois números que multiplicados deem o último número."),
    "Esos mismos dos números deben sumar el número que acompaña a la $x$.": (
        "Those same two numbers must add up to the number next to the $x$.",
        "Esses mesmos dois números devem somar o número que acompanha o $x$."),
    "Escribe un paréntesis para cada número. Si el del medio es negativo, los dos restan.": (
        "Write one set of parentheses for each number. If the middle one is negative, both subtract.",
        "Escreva um parêntese para cada número. Se o do meio é negativo, os dois subtraem."),
    "Se buscan dos números que multiplicados den el último y sumados den el del medio.": (
        "Look for two numbers that multiply to give the last one and add up to the middle one.",
        "Procuram-se dois números que multiplicados deem o último e somados deem o do meio."),

    # ---------- 10.º EGB ----------
    "Hay dos números escondidos: x e y. Deben cumplir las dos ecuaciones.": (
        "There are two hidden numbers: x and y. They must work in both equations.",
        "Há dois números escondidos: x e y. Eles devem cumprir as duas equações."),
    "Suma las dos ecuaciones: la y se cancela y queda solo x.": (
        "Add the two equations: the y cancels out and only x is left.",
        "Some as duas equações: o y se cancela e fica só x."),
    "Cuando sepas x, ponla en la primera ecuación para encontrar y.": (
        "When you know x, put it in the first equation to find y.",
        "Quando souber x, coloque-o na primeira equação para encontrar y."),
    "Al sumar las dos ecuaciones, la y se cancela. Después se busca y con el valor de x.": (
        "When you add the two equations, the y cancels out. Then find y with the value of x.",
        "Ao somar as duas equações, o y se cancela. Depois se encontra y com o valor de x."),
    "La primera ecuación ya te dice a qué es igual y.": (
        "The first equation already tells you what y equals.",
        "A primeira equação já diz a que y é igual."),
    "En la segunda ecuación, cambia la y por eso mismo. Así solo queda x.": (
        "In the second equation, replace y with that. Now only x is left.",
        "Na segunda equação, troque o y por isso. Assim só fica x."),
    "Cuando sepas x, vuelve a la primera ecuación para encontrar y.": (
        "When you know x, go back to the first equation to find y.",
        "Quando souber x, volte à primeira equação para encontrar y."),
    "Se cambia la y por lo que vale en la primera ecuación. Así queda una ecuación solo con x.": (
        "Replace y with what it equals in the first equation. That leaves an equation with only x.",
        "Troca-se o y pelo que vale na primeira equação. Assim fica uma equação só com x."),
    "Mira la parte con y en las dos ecuaciones.": (
        "Look at the part with y in both equations.",
        "Olhe a parte com y nas duas equações."),
    "Suma o resta las dos ecuaciones para que la y desaparezca.": (
        "Add or subtract the two equations to make the y disappear.",
        "Some ou subtraia as duas equações para que o y desapareça."),
    "Cuando sepas x, ponla en una ecuación para encontrar y.": (
        "When you know x, put it in one equation to find y.",
        "Quando souber x, coloque-o em uma equação para encontrar y."),
    "Se suman o se restan las ecuaciones para que la y desaparezca. Después se busca y.": (
        "Add or subtract the equations to make the y disappear. Then find y.",
        "Somam-se ou subtraem-se as equações para que o y desapareça. Depois se encontra y."),
    "Deja $x^2$ solo en un lado.": (
        "Leave $x^2$ alone on one side.",
        "Deixe $x^2$ sozinho em um lado."),
    "Busca un número que multiplicado por sí mismo dé ese resultado.": (
        "Look for a number that gives that result when multiplied by itself.",
        "Procure um número que multiplicado por ele mesmo dê esse resultado."),
    "Hay dos respuestas: una positiva y una negativa, porque menos por menos es más.": (
        "There are two answers: one positive and one negative, because minus times minus is plus.",
        "Há duas respostas: uma positiva e uma negativa, porque menos vezes menos é mais."),
    "Se busca la raíz cuadrada. Hay dos soluciones: una positiva y una negativa.": (
        "Find the square root. There are two solutions: one positive and one negative.",
        "Procura-se a raiz quadrada. Há duas soluções: uma positiva e uma negativa."),
    "Los dos términos tienen $x$. Sácala fuera de un paréntesis.": (
        "Both terms have $x$. Take it outside the parentheses.",
        "Os dois termos têm $x$. Coloque-o para fora de um parêntese."),
    "Si una multiplicación da cero, una de sus partes es cero.": (
        "If a multiplication gives zero, one of its parts is zero.",
        "Se uma multiplicação dá zero, uma das partes é zero."),
    "Una respuesta es cero. Para la otra, pregúntate cuándo el paréntesis vale cero.": (
        "One answer is zero. For the other, ask yourself when the parentheses equal zero.",
        "Uma resposta é zero. Para a outra, pergunte-se quando o parêntese vale zero."),
    "Se saca la x como factor común. Una solución es cero y la otra hace cero el paréntesis.": (
        "Take out x as a common factor. One solution is zero and the other makes the parentheses zero.",
        "Coloca-se o x como fator comum. Uma solução é zero e a outra faz o parêntese valer zero."),
    "Busca dos números que multiplicados den el último número y sumados den el del medio.": (
        "Look for two numbers that multiply to give the last number and add up to the middle one.",
        "Procure dois números que multiplicados deem o último número e somados deem o do meio."),
    "Escribe la ecuación como dos paréntesis que se multiplican.": (
        "Write the equation as two parentheses multiplied together.",
        "Escreva a equação como dois parênteses que se multiplicam."),
    "Cada respuesta hace cero un paréntesis: por eso cambia de signo.": (
        "Each answer makes one of the parentheses zero: that is why the sign changes.",
        "Cada resposta faz um parêntese valer zero: por isso o sinal muda."),
    "Se factoriza en dos paréntesis. Cada solución hace que un paréntesis valga cero.": (
        "Factor into two parentheses. Each solution makes one of the parentheses equal zero.",
        "Fatora-se em dois parênteses. Cada solução faz um parêntese valer zero."),

    # ---------- 1.º de bachillerato ----------
    "f es como una máquina: entra un número y sale otro.": (
        "f is like a machine: one number goes in and another comes out.",
        "f é como uma máquina: entra um número e sai outro."),
    "Cambia cada $x$ por el número que está dentro del paréntesis de $f$.": (
        "Replace each $x$ with the number inside the parentheses of $f$.",
        "Troque cada $x$ pelo número que está dentro do parêntese de $f$."),
    "Primero las potencias y multiplicaciones. Al final, suma o resta.": (
        "First powers and multiplications. At the end, add or subtract.",
        "Primeiro as potências e multiplicações. No final, some ou subtraia."),
    "Se cambia la x por el número que entra y se calcula.": (
        "Replace the x with the number that goes in and calculate.",
        "Troca-se o x pelo número que entra e calcula-se."),
    "Buscas qué número debe entrar para que salga cero.": (
        "You are looking for the number that must go in so that zero comes out.",
        "Você procura que número deve entrar para que saia zero."),
    "Escribe la fórmula y ponla igual a cero.": (
        "Write the formula and set it equal to zero.",
        "Escreva a fórmula e iguale a zero."),
    "Es una ecuación: deja la x sola con las operaciones contrarias.": (
        "It is an equation: leave the x alone with the opposite operations.",
        "É uma equação: deixe o x sozinho com as operações contrárias."),
    "Se iguala la fórmula a cero y se resuelve la ecuación.": (
        "Set the formula equal to zero and solve the equation.",
        "Iguala-se a fórmula a zero e resolve-se a equação."),
    "La pendiente dice cuánto sube la recta por cada paso a la derecha.": (
        "The slope says how much the line goes up for each step to the right.",
        "A inclinação diz quanto a reta sobe a cada passo para a direita."),
    "Resta los segundos números de los puntos: eso es lo que sube o baja.": (
        "Subtract the second numbers of the points: that is how much it goes up or down.",
        "Subtraia os segundos números dos pontos: é o quanto sobe ou desce."),
    "Resta los primeros números en el mismo orden y divide. Si la recta baja, la pendiente es negativa.": (
        "Subtract the first numbers in the same order and divide. If the line goes down, the slope is negative.",
        "Subtraia os primeiros números na mesma ordem e divida. Se a reta desce, a inclinação é negativa."),
    "Se divide lo que sube para lo que avanza a la derecha.": (
        "Divide how much it goes up by how much it moves to the right.",
        "Divide-se o que sobe pelo que avança para a direita."),
    "Una inecuación es como una balanza inclinada: un lado pesa más.": (
        "An inequality is like a tilted balance: one side weighs more.",
        "Uma inequação é como uma balança inclinada: um lado pesa mais."),
    "Deja la x sola con la operación contraria, igual que en una ecuación.": (
        "Leave the x alone with the opposite operation, just like in an equation.",
        "Deixe o x sozinho com a operação contrária, como em uma equação."),
    "La respuesta no es un solo número: son todos los mayores o los menores.": (
        "The answer is not just one number: it is all the greater ones or all the smaller ones.",
        "A resposta não é um só número: são todos os maiores ou todos os menores."),
    "Se deja la x sola con la operación contraria en los dos lados.": (
        "Leave the x alone with the opposite operation on both sides.",
        "Deixa-se o x sozinho com a operação contrária nos dois lados."),
    "Primero quita el número que está sin x, con la operación contraria.": (
        "First remove the number without x, using the opposite operation.",
        "Primeiro tire o número que está sem x, com a operação contrária."),
    "Después divide los dos lados para el número que acompaña a la x.": (
        "Then divide both sides by the number next to the x.",
        "Depois divida os dois lados pelo número que acompanha o x."),
    "Al dividir para un número positivo, el signo de la desigualdad no cambia.": (
        "When you divide by a positive number, the inequality sign does not change.",
        "Ao dividir por um número positivo, o sinal da desigualdade não muda."),
    "Se quita el número sin x y después se divide. El signo no cambia.": (
        "Remove the number without x and then divide. The sign does not change.",
        "Tira-se o número sem x e depois se divide. O sinal não muda."),
    "La x tiene un número negativo adelante. ¡Cuidado con el signo!": (
        "The x has a negative number in front. Watch the sign!",
        "O x tem um número negativo na frente. Cuidado com o sinal!"),
    "Si hay un número sin x, quítalo primero.": (
        "If there is a number without x, remove it first.",
        "Se há um número sem x, tire-o primeiro."),
    "Al dividir para un número negativo, la desigualdad se da la vuelta.": (
        "When you divide by a negative number, the inequality flips.",
        "Ao dividir por um número negativo, a desigualdade se inverte."),

    # ---------- 2.º de bachillerato ----------
    "La x dice cuántas veces se multiplica la base por sí misma.": (
        "The x says how many times the base is multiplied by itself.",
        "O x diz quantas vezes a base é multiplicada por ela mesma."),
    "Empieza con la base y multiplica otra vez por ella, hasta llegar al resultado.": (
        "Start with the base and keep multiplying by it until you reach the result.",
        "Comece com a base e continue multiplicando por ela até chegar ao resultado."),
    "Cuenta cuántas veces usaste la base: ese es el valor de la x.": (
        "Count how many times you used the base: that is the value of x.",
        "Conte quantas vezes você usou a base: esse é o valor do x."),
    "Se busca cuántas veces hay que multiplicar la base para llegar al resultado.": (
        "Find how many times the base must be multiplied to reach the result.",
        "Procura-se quantas vezes é preciso multiplicar a base para chegar ao resultado."),
    "Escribe el resultado como una potencia de la misma base.": (
        "Write the result as a power of the same base.",
        "Escreva o resultado como uma potência da mesma base."),
    "Si las bases son iguales, los exponentes también son iguales.": (
        "If the bases are equal, the exponents are equal too.",
        "Se as bases são iguais, os expoentes também são iguais."),
    "Te queda una ecuación pequeña con x. Resuélvela con la operación contraria.": (
        "You are left with a small equation with x. Solve it with the opposite operation.",
        "Fica uma pequena equação com x. Resolva com a operação contrária."),
    "Se escriben los dos lados con la misma base y se igualan los exponentes.": (
        "Write both sides with the same base and set the exponents equal.",
        "Escrevem-se os dois lados com a mesma base e igualam-se os expoentes."),
    "Cambia la x por el número que está dentro del paréntesis de f.": (
        "Replace the x with the number inside the parentheses of f.",
        "Troque o x pelo número que está dentro do parêntese de f."),
    "Primero calcula la potencia.": (
        "First calculate the power.",
        "Primeiro calcule a potência."),
    "Al final, multiplica por el número de adelante.": (
        "At the end, multiply by the number in front.",
        "No final, multiplique pelo número da frente."),
    "Se cambia la x, se calcula la potencia y al final se multiplica.": (
        "Replace the x, calculate the power and multiply at the end.",
        "Troca-se o x, calcula-se a potência e no final se multiplica."),
    "Un logaritmo pregunta: ¿a qué exponente elevo la base para llegar a este número?": (
        "A logarithm asks: to what exponent do I raise the base to reach this number?",
        "Um logaritmo pergunta: a que expoente elevo a base para chegar a este número?"),
    "La base es el número pequeño de abajo.": (
        "The base is the small number at the bottom.",
        "A base é o número pequeno de baixo."),
    "Pregúntate cuántas veces se multiplica la base para llegar al resultado.": (
        "Ask yourself how many times the base is multiplied to reach the result.",
        "Pergunte-se quantas vezes a base é multiplicada para chegar ao resultado."),
    "El logaritmo es el exponente que necesita la base para llegar al número.": (
        "The logarithm is the exponent the base needs to reach the number.",
        "O logaritmo é o expoente de que a base precisa para chegar ao número."),
    "El resultado del logaritmo es un exponente.": (
        "The result of the logarithm is an exponent.",
        "O resultado do logaritmo é um expoente."),
    "Escríbelo como potencia: la base elevada a ese exponente da x.": (
        "Write it as a power: the base raised to that exponent gives x.",
        "Escreva como potência: a base elevada a esse expoente dá x."),
    "Calcula la potencia multiplicando la base por sí misma.": (
        "Calculate the power by multiplying the base by itself.",
        "Calcule a potência multiplicando a base por ela mesma."),
    "Se escribe como potencia: la base elevada al resultado da x.": (
        "Write it as a power: the base raised to the result gives x.",
        "Escreve-se como potência: a base elevada ao resultado dá x."),
    "Puedes calcular cada logaritmo por separado.": (
        "You can calculate each logarithm separately.",
        "Você pode calcular cada logaritmo separadamente."),
    "Al final, suma o resta los dos exponentes.": (
        "At the end, add or subtract the two exponents.",
        "No final, some ou subtraia os dois expoentes."),
    "Se calcula cada logaritmo y después se suman o se restan.": (
        "Calculate each logarithm and then add or subtract them.",
        "Calcula-se cada logaritmo e depois se somam ou se subtraem."),
    "Una matriz es una tabla de números.": (
        "A matrix is a table of numbers.",
        "Uma matriz é uma tabela de números."),
    "Junta cada número con el que está en el mismo lugar de la otra matriz.": (
        "Pair each number with the one in the same place in the other matrix.",
        "Junte cada número com o que está no mesmo lugar da outra matriz."),
    "Haz las cuatro cuentas, una por cada casilla.": (
        "Do the four calculations, one for each box.",
        "Faça as quatro contas, uma para cada casa."),
    "Se suman o se restan los números que están en el mismo lugar.": (
        "Add or subtract the numbers that are in the same place.",
        "Somam-se ou subtraem-se os números que estão no mesmo lugar."),
    "El número de afuera multiplica a toda la matriz.": (
        "The number outside multiplies the whole matrix.",
        "O número de fora multiplica toda a matriz."),
    "Multiplica ese número por cada casilla.": (
        "Multiply that number by each box.",
        "Multiplique esse número por cada casa."),
    "Son cuatro multiplicaciones. No te olvides de la segunda fila.": (
        "There are four multiplications. Do not forget the second row.",
        "São quatro multiplicações. Não se esqueça da segunda linha."),
    "El número de afuera multiplica a cada casilla de la matriz.": (
        "The number outside multiplies each box of the matrix.",
        "O número de fora multiplica cada casa da matriz."),
    "Aquí no se multiplica casilla por casilla: se usa una fila y una columna.": (
        "Here you do not multiply box by box: you use a row and a column.",
        "Aqui não se multiplica casa por casa: usa-se uma linha e uma coluna."),
    "Para la primera casilla, usa la primera fila de la izquierda y la primera columna de la derecha.": (
        "For the first box, use the first row on the left and the first column on the right.",
        "Para a primeira casa, use a primeira linha da esquerda e a primeira coluna da direita."),
    "Multiplica por parejas y suma los dos resultados. Repite con las otras casillas.": (
        "Multiply in pairs and add the two results. Repeat with the other boxes.",
        "Multiplique em pares e some os dois resultados. Repita com as outras casas."),
    "Cada casilla sale de una fila de la primera matriz y una columna de la segunda.": (
        "Each box comes from a row of the first matrix and a column of the second.",
        "Cada casa vem de uma linha da primeira matriz e de uma coluna da segunda."),
    "El determinante es un solo número que sale de las dos diagonales.": (
        "The determinant is a single number that comes from the two diagonals.",
        "O determinante é um só número que vem das duas diagonais."),
    "Multiplica los números de la diagonal que baja hacia la derecha.": (
        "Multiply the numbers on the diagonal that goes down to the right.",
        "Multiplique os números da diagonal que desce para a direita."),
    "Multiplica la otra diagonal y réstala de la primera.": (
        "Multiply the other diagonal and subtract it from the first.",
        "Multiplique a outra diagonal e subtraia da primeira."),
    "Se multiplica cada diagonal y se resta la segunda de la primera.": (
        "Multiply each diagonal and subtract the second from the first.",
        "Multiplica-se cada diagonal e subtrai-se a segunda da primeira."),

    # ---------- Juegos ----------
    "Este juego todavía no está en esta isla.": (
        "This game is not on this island yet.", "Este jogo ainda não está nesta ilha."),
    "No encontramos ese juego.": ("We could not find that game.", "Não encontramos esse jogo."),
    "Ya terminaste este juego.": ("You already finished this game.", "Você já terminou este jogo."),
}
