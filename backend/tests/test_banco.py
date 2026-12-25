"""Pruebas del banco. La IA es falsa: aquí se prueba nuestro código, no el modelo."""

from concurrent.futures import ThreadPoolExecutor

import httpx
import pytest

from app import banco, enteros, ia, lenguaje_algebraico
from app.verificador import calcular, evaluar, resolver_ecuacion
from ayudas import abrir_islas, con_token, crear_estudiante, crear_tutor, resolver


TRADUCCIONES = {
    lenguaje_algebraico.frase(e): e
    for parametros in ({"pasos": 1, "maximo": 50}, {"pasos": 2, "maximo": 20})
    for e in lenguaje_algebraico.expresiones_posibles(parametros)
}


def ia_buena(instrucciones, mensaje, esquema):
    if "Frase: " in mensaje:
        frase = mensaje.split("Frase: ")[1].splitlines()[0]
        return {"enunciado": f"¿Cómo se escribe «{frase}»?", "respuesta": TRADUCCIONES[frase]}
    if "Ecuación: " in mensaje:
        ecuacion = mensaje.split("Ecuación: ")[1].splitlines()[0]
        return {"enunciado": f"¿Cuánto vale x en {ecuacion}?", "respuesta": resolver_ecuacion(ecuacion)}
    if "[E]" in mensaje:
        return {"enunciado": mensaje.split("Por ejemplo: ")[1]}
    if "Expresión: " in mensaje:
        expresion = mensaje.split("Expresión: ")[1].splitlines()[0]
        if "Valor: x = " in mensaje:
            x = int(mensaje.split("Valor: x = ")[1].splitlines()[0])
            return {"enunciado": f"Si x = {x}, ¿cuánto es {expresion}?",
                    "respuesta": evaluar(expresion, x)}
        numero = evaluar(expresion, 0)
        coeficiente = evaluar(expresion, 1) - numero
        return {"enunciado": f"¿Cómo se simplifica {expresion}?",
                "respuesta": f"{coeficiente}x + {numero}"}
    operacion = mensaje.split("Operación: ")[1].splitlines()[0]
    expresion = operacion.replace("×", "*").replace("÷", "/")
    return {"enunciado": f"¿Cuánto es {operacion}?", "respuesta": calcular(expresion)}


@pytest.fixture
def ia_falsa(monkeypatch):
    monkeypatch.setattr(ia, "pedir_json", ia_buena)


def plantilla(bd, nombre):
    return bd.execute(
        "SELECT * FROM plantillas WHERE nombre = %s AND curso_id IS NULL", (nombre,)
    ).fetchone()


def llenar(bd, nombre="suma", cantidad=1):
    for _ in range(cantidad):
        assert banco.generar_uno(plantilla(bd, nombre)) == "guardado"


def crear_curso_con(cliente, *apodos):
    tutor = con_token(crear_tutor(cliente))
    curso = cliente.post("/cursos", json={"nombre": "8.º A"}, headers=tutor).json()
    abrir_islas(cliente, tutor, curso["id"], "enteros")
    alumnos = []
    for apodo in apodos:
        alumno = con_token(crear_estudiante(cliente, apodo))
        datos = {"codigo": curso["codigo"], "acepto_permiso": True}
        assert cliente.post("/inscripciones", json=datos, headers=alumno).status_code == 201
        alumnos.append(alumno)
    return curso["id"], alumnos


def pedir(cliente, alumno, curso_id=None):
    datos = {"tema": "enteros", "curso_id": curso_id}
    return cliente.post("/ejercicios/siguiente", json=datos, headers=alumno)


# ---------- Números y verificación ----------


def test_todas_las_expresiones_y_opciones_son_validas(cliente, bd):
    filas = bd.execute("SELECT * FROM plantillas WHERE tema = 'enteros'").fetchall()
    assert len(filas) == 9  # 5 del banco general y 4 del curso abierto
    for fila in filas:
        expresiones = enteros.expresiones_posibles(fila["parametros"])
        assert len(expresiones) == len(set(expresiones)) >= 200
        for expresion in expresiones:
            assert "-" in expresion.replace(" - ", " ")  # hay un negativo
            respuesta = str(calcular(expresion))  # falla si no es entero
            opciones = enteros.crear_opciones(expresion, respuesta)
            assert len(set(opciones)) == 4 and respuesta in opciones


@pytest.mark.parametrize(
    ("enunciado", "respuesta", "formato", "sirve"),
    [
        ("¿Cuánto es 3 + (-5)?", -2, "calculo", True),
        ("¿Cuánto es 3 + (−5)?", -2, "calculo", True),
        ("¿Cuánto es 3 + (-5)?", 2, "calculo", False),   # respuesta mala
        ("3 + (-5)", -2, "calculo", False),              # no es una pregunta
        ("¿Cuánto es 3 + 5?", -2, "calculo", False),     # perdió el signo
        ("¿Cuánto es 3 más menos 5?", -2, "calculo", False),
        ("Hace 3 grados y baja 5. ¿Cuántos grados hay?", -2, "historia", True),
        ("Hace 3 grados y baja cinco. ¿Cuántos hay?", -2, "historia", True),
        ("Hace 3 grados y baja 6. ¿Cuántos hay?", -2, "historia", False),
        ("Hace 3 grados y baja 5. ¿Quedan 2 bajo cero?", -2, "historia", False),
    ],
)
def test_verificar(enunciado, respuesta, formato, sirve):
    propuesta = {"enunciado": enunciado, "respuesta": respuesta}
    correcta, errores = enteros.verificar(propuesta, "3 + (-5)", {"formato": formato})
    assert correcta == "-2"
    assert (errores == []) is sirve


@pytest.mark.parametrize("texto", ["__import__('os')", "2**9", "7/2", "1/0", "x + 1", "3 +"])
def test_calcular_rechaza_lo_que_no_sirve(texto):
    with pytest.raises(ValueError):
        calcular(texto)


# ---------- Generación ----------


def test_lo_que_no_pasa_sympy_no_se_guarda(cliente, bd, monkeypatch):
    for mala in (
        {"enunciado": "¿Cuánto es 1 + 1?", "respuesta": 999},
        {"enunciado": "falta la respuesta"},
        {"enunciado": None, "respuesta": 1},
    ):
        monkeypatch.setattr(ia, "pedir_json", lambda *_, r=mala: r)
        assert banco.generar_uno(plantilla(bd, "suma")) == "rechazado"
    assert bd.execute("SELECT count(*) AS n FROM ejercicios").fetchone()["n"] == 0


def test_no_repite_expresiones_y_avisa_al_agotarse(cliente, bd, ia_falsa):
    corta = plantilla(bd, "suma")
    corta["parametros"] = corta["parametros"] | {"maximo": 1}  # solo hay 3 sumas posibles
    resultados = [banco.generar_uno(corta) for _ in range(4)]
    assert resultados == ["guardado"] * 3 + ["agotada"]


def test_generador_llena_hasta_la_reserva_y_descansa(cliente, bd, ia_falsa, monkeypatch):
    monkeypatch.setattr(banco.configuracion, "reserva_por_plantilla", 2)
    hilo = banco.Generador()  # no se arranca: se avanza paso a paso
    for _ in range(114):
        assert hilo._un_paso() == 0
    assert hilo._un_paso() > 0
    assert [p["reserva"] for p in banco.plantillas_con_reserva()] == [2] * 57
    # Un pedido urgente genera uno más aunque la reserva esté llena.
    hilo.pedir_mas([plantilla(bd, "resta")["id"]])
    assert hilo._un_paso() == 0
    assert hilo._un_paso() > 0


def test_si_ollama_falla_el_generador_sigue_vivo(cliente, monkeypatch):
    hilo = banco.Generador()
    esperas = []

    def sin_ollama():
        raise httpx.ConnectError("apagado")

    def esperar(segundos):
        esperas.append(segundos)
        if len(esperas) == 2:
            hilo.detener()

    monkeypatch.setattr(hilo, "_un_paso", sin_ollama)
    monkeypatch.setattr(hilo._despertar, "wait", esperar)
    hilo.run()
    assert esperas == [banco.SEGUNDOS_TRAS_UN_ERROR] * 2


# ---------- Reparto ----------


def test_no_se_envia_la_respuesta(cliente, bd, ia_falsa):
    llenar(bd)
    respuesta = pedir(cliente, con_token(crear_estudiante(cliente)))
    assert respuesta.status_code == 201
    assert set(respuesta.json()) == {
        "id", "tema", "enunciado", "opciones", "pistas_usadas",
        "pistas_vistas", "pistas_en_total", "sin_tiempo", "dibujo",
    }


def test_dos_companeros_nunca_reciben_el_mismo(cliente, bd, ia_falsa):
    llenar(bd, cantidad=3)
    curso, (luna, sol) = crear_curso_con(cliente, "Luna", "Sol")
    vistos = []
    for alumno in (luna, sol, luna):
        ejercicio = pedir(cliente, alumno, curso).json()
        vistos.append(ejercicio["enunciado"])
        resolver(cliente, bd, alumno, ejercicio)
    assert len(set(vistos)) == 3
    agotado = pedir(cliente, sol, curso)
    assert agotado.status_code == 503 and agotado.headers["Retry-After"]
    # Tampoco si lo pide "por su cuenta" estando en el curso.
    assert pedir(cliente, sol).status_code == 503


def test_pedidos_a_la_vez_no_se_repiten(cliente, bd, ia_falsa):
    llenar(bd, cantidad=6)
    curso, alumnos = crear_curso_con(cliente, *(f"Alumno{n}" for n in range(6)))
    with ThreadPoolExecutor(8) as grupo:
        respuestas = list(grupo.map(lambda a: pedir(cliente, a, curso), alumnos))
    assert [r.status_code for r in respuestas] == [201] * 6
    assert len({r.json()["enunciado"] for r in respuestas}) == 6


def test_personas_sin_curso_en_comun_pueden_compartir(cliente, bd, ia_falsa):
    llenar(bd)
    for apodo in ("Luna", "Sol"):
        assert pedir(cliente, con_token(crear_estudiante(cliente, apodo))).status_code == 201


def test_sin_curso_se_reparten_primero_los_que_nadie_vio(cliente, bd, ia_falsa, monkeypatch):
    avisos = []
    monkeypatch.setattr(banco.generador, "pedir_mas", lambda *datos: avisos.append(datos))
    llenar(bd, cantidad=5)
    alumnos = [con_token(crear_estudiante(cliente, f"Solo{n}")) for n in range(6)]
    vistos = [pedir(cliente, alumno).json()["enunciado"] for alumno in alumnos[:5]]
    assert len(set(vistos)) == 5 and not avisos
    # Ya no queda ninguno sin estrenar: repite el de otra persona y pide más.
    assert pedir(cliente, alumnos[5]).json()["enunciado"] in vistos
    assert avisos


def test_las_historias_esperan_revision(cliente, bd, ia_falsa):
    llenar(bd, "problema")
    alumno = con_token(crear_estudiante(cliente))
    assert pedir(cliente, alumno).status_code == 503
    bd.execute("UPDATE ejercicios SET estado = 'disponible'")
    bd.commit()
    assert pedir(cliente, alumno).status_code == 201


def test_lo_propio_del_curso_va_primero_y_mientras_falta_usa_la_base(cliente, bd, ia_falsa):
    llenar(bd)
    curso, (luna,) = crear_curso_con(cliente, "Luna")
    propia = bd.execute(
        """INSERT INTO plantillas (curso_id, tema, nombre, parametros, instrucciones,
                                   pistas, explicacion, requiere_revision, provisional)
           SELECT %s, tema, 'propia', parametros, instrucciones,
                  pistas, explicacion, false, false
             FROM plantillas WHERE nombre = 'resta' AND curso_id IS NULL RETURNING *""",
        (curso,),
    ).fetchone()
    bd.commit()

    def pedir_y_resolver():
        ejercicio = pedir(cliente, luna, curso)
        bd.execute("UPDATE asignaciones SET resuelta_en = now()")
        bd.commit()
        return ejercicio
    # Lo del tutor aún se escribe, o espera su aprobación: practica con el banco general.
    assert " + " in pedir_y_resolver().json()["enunciado"]
    assert banco.generar_uno(propia) == "guardado"
    bd.execute("UPDATE ejercicios SET estado = 'por_revisar' WHERE plantilla_id = %s", (propia["id"],))
    bd.commit()
    llenar(bd)
    assert " + " in pedir_y_resolver().json()["enunciado"]
    bd.execute("UPDATE ejercicios SET estado = 'disponible'")
    bd.commit()
    llenar(bd)
    assert " - " in pedir_y_resolver().json()["enunciado"]
    # Cuando se acaba lo del tutor, sigue con el banco general.
    assert " + " in pedir_y_resolver().json()["enunciado"]
    assert pedir_y_resolver().status_code == 503


def test_no_se_piden_ejercicios_de_un_curso_ajeno(cliente, bd, ia_falsa):
    llenar(bd)
    curso, _ = crear_curso_con(cliente)
    assert pedir(cliente, con_token(crear_estudiante(cliente)), curso).status_code == 404


def test_curso_abierto_usa_su_banco_mas_dificil(cliente, bd, ia_falsa):
    llenar(bd)  # el banco general tiene uno, pero no es de este curso
    luna = con_token(crear_estudiante(cliente))
    curso = cliente.get("/cursos-abiertos", headers=luna).json()["cursos"][0]["id"]
    datos = {"acepto_permiso": True}
    cliente.post(f"/cursos-abiertos/{curso}/inscripcion", json=datos, headers=luna)
    assert pedir(cliente, luna, curso).status_code == 503
    reto = bd.execute("SELECT * FROM plantillas WHERE nombre = 'suma (reto)'").fetchone()
    assert reto["parametros"]["maximo"] == 30
    assert banco.generar_uno(reto) == "guardado"
    assert pedir(cliente, luna, curso).status_code == 201


def test_compartir_curso_abierto_no_limita_el_banco_general(cliente, bd, ia_falsa):
    llenar(bd)
    alumnos = [con_token(crear_estudiante(cliente, a)) for a in ("Luna", "Sol")]
    curso = cliente.get("/cursos-abiertos", headers=alumnos[0]).json()["cursos"][0]["id"]
    for alumno in alumnos:
        datos = {"acepto_permiso": True}
        cliente.post(f"/cursos-abiertos/{curso}/inscripcion", json=datos, headers=alumno)
        assert pedir(cliente, alumno).status_code == 201
