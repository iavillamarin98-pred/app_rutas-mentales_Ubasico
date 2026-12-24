"""Revisión de historias en la terminal. SymPy comprueba el cálculo; tú, que tenga sentido.

    docker compose exec backend python -m app.revisar
"""

from app.base_de_datos import abrir_conexion


def main() -> None:
    with abrir_conexion() as conexion:
        pendientes = conexion.execute(
            """SELECT id, expresion, enunciado, respuesta FROM ejercicios
                WHERE estado = 'por_revisar' ORDER BY id"""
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
