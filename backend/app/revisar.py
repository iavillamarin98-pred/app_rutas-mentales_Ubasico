"""Revisión de los problemas del banco general, en la terminal.

SymPy comprueba el cálculo; tú, que tenga sentido. Lo de cada curso lo revisa su tutor.

    docker compose exec backend python -m app.revisar
"""

import psycopg

from app.base_de_datos import abrir_conexion


def preguntar() -> str:
    return input("  ¿Tiene sentido? [s/n/Enter/q] ").strip().lower()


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
        revisar_ejercicios(conexion)


if __name__ == "__main__":
    main()
