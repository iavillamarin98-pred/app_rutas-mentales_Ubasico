"""Revisión de las historias del banco general, en la terminal.

SymPy comprueba el cálculo; tú, que tenga sentido. Las de cada curso las revisa su tutor.

    docker compose exec backend python -m app.revisar
"""

from app.base_de_datos import abrir_conexion


def main() -> None:
    with abrir_conexion() as conexion:
        pendientes = conexion.execute(
            """SELECT e.id, e.expresion, e.enunciado, e.respuesta
                 FROM ejercicios e JOIN plantillas p ON p.id = e.plantilla_id
                WHERE e.estado = 'por_revisar' AND p.curso_id IS NULL ORDER BY e.id"""
        ).fetchall()
        print(f"Hay {len(pendientes)} por revisar. s = aprobar, n = descartar, "
              "Enter = dejar para después, q = salir.")
        for e in pendientes:
            print(f"\n{e['enunciado']}\n  Operación: {e['expresion']} = {e['respuesta']}")
            decision = input("  ¿Tiene sentido? [s/n/Enter/q] ").strip().lower()
            if decision == "q":
                break
            if decision in ("s", "n"):
                conexion.execute(
                    "UPDATE ejercicios SET estado = %s WHERE id = %s",
                    ("disponible" if decision == "s" else "descartado", e["id"]),
                )
                conexion.commit()


if __name__ == "__main__":
    main()
