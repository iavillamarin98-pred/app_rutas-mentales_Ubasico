"""Revisión de historias y problemas del banco general, en la terminal.

SymPy comprueba el cálculo; tú, que tenga sentido. Lo de cada curso lo revisa su tutor.

    docker compose exec backend python -m app.revisar
"""

import random

import psycopg

from app import aventura
from app.base_de_datos import abrir_conexion


def preguntar() -> str:
    return input("  ¿Tiene sentido? [s/n/Enter/q] ").strip().lower()


def ejemplo_de(historia: dict) -> str:
    """La historia con unos números de ejemplo. Cada estudiante recibirá otros."""
    lineas = [f"\n=== {historia['titulo']} ({historia['tema']}) ==="]
    for n, escena in enumerate(historia["escenas"], start=1):
        expresion = random.choice(aventura.PASOS[escena["paso"]].expresiones())
        vista = aventura.mostrar_escena(escena, expresion)
        ejercicio = aventura.crear_ejercicio(escena["paso"], escena["objeto"], expresion)
        lineas += [
            f"\n{n}. {vista['titulo']}", f"   {vista['texto']}",
            f"   {ejercicio['enunciado']}  [{ejercicio['respuesta']}]",
            f"   Dibujo: {vista['dibujo']['descripcion']}",
        ]
    return "\n".join(lineas)


def revisar_historias(conexion: psycopg.Connection) -> bool:
    """Devuelve False si la persona quiere salir."""
    pendientes = conexion.execute(
        """SELECT h.id, h.tema, h.titulo, jsonb_agg(p.parametros ORDER BY p.escena) AS escenas
             FROM historias h JOIN plantillas p ON p.historia_id = h.id
            WHERE h.estado = 'por_revisar' GROUP BY h.id ORDER BY h.id"""
    ).fetchall()
    print(f"\nHistorias por revisar: {len(pendientes)}. Los números son un ejemplo: "
          "cambian para cada estudiante.")
    for historia in pendientes:
        print(ejemplo_de(historia))
        decision = preguntar()
        if decision == "q":
            return False
        if decision in ("s", "n"):
            conexion.execute(
                "UPDATE historias SET estado = %s WHERE id = %s",
                ("disponible" if decision == "s" else "descartada", historia["id"]),
            )
            conexion.commit()
    return True


def revisar_ejercicios(conexion: psycopg.Connection) -> None:
    pendientes = conexion.execute(
        """SELECT e.id, e.expresion, e.enunciado, e.respuesta
             FROM ejercicios e JOIN plantillas p ON p.id = e.plantilla_id
            WHERE e.estado = 'por_revisar' AND p.curso_id IS NULL ORDER BY e.id"""
    ).fetchall()
    print(f"\nProblemas por revisar: {len(pendientes)}.")
    for e in pendientes:
        print(f"\n{e['enunciado']}\n  Operación: {e['expresion']} = {e['respuesta']}")
        decision = preguntar()
        if decision == "q":
            return
        if decision in ("s", "n"):
            conexion.execute(
                "UPDATE ejercicios SET estado = %s WHERE id = %s",
                ("disponible" if decision == "s" else "descartado", e["id"]),
            )
            conexion.commit()


def main() -> None:
    print("s = aprobar, n = descartar, Enter = dejar para después, q = salir.")
    with abrir_conexion() as conexion:
        if revisar_historias(conexion):
            revisar_ejercicios(conexion)


if __name__ == "__main__":
    main()
