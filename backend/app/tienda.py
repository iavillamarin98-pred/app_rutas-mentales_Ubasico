"""Tienda: ver los artículos y comprarlos con dracmas."""

from fastapi import APIRouter, HTTPException

from app.base_de_datos import Conexion
from app.idiomas import Idioma, traducir
from app.seguridad import EstudianteActual

rutas = APIRouter(tags=["tienda"])


@rutas.get("/tienda")
def ver_tienda(estudiante: EstudianteActual, conexion: Conexion, idioma: Idioma) -> dict:
    articulos = conexion.execute(
        """SELECT a.id, a.nombre, a.tipo, a.precio, c.articulo_id IS NOT NULL AS es_mio
             FROM articulos a
             LEFT JOIN compras c ON c.articulo_id = a.id AND c.estudiante_id = %s
            WHERE a.activo OR c.articulo_id IS NOT NULL
            ORDER BY a.tipo, a.precio, a.id""",
        (estudiante["id"],),
    ).fetchall()
    dracmas = conexion.execute(
        "SELECT dracmas FROM estudiantes WHERE usuario_id = %s", (estudiante["id"],)
    ).fetchone()["dracmas"]
    return {"dracmas": dracmas, "articulos": [
        a | {"nombre": traducir(a["nombre"], idioma)} for a in articulos
    ]}


@rutas.post("/tienda/{articulo_id}/compra", status_code=201)
def comprar(
    articulo_id: str, estudiante: EstudianteActual, conexion: Conexion, idioma: Idioma
) -> dict:
    # FOR UPDATE: dos toques seguidos no gastan dos veces.
    saldo = conexion.execute(
        "SELECT dracmas FROM estudiantes WHERE usuario_id = %s FOR UPDATE", (estudiante["id"],)
    ).fetchone()["dracmas"]
    articulo = conexion.execute(
        "SELECT precio FROM articulos WHERE id = %s AND activo", (articulo_id,)
    ).fetchone()
    if articulo is None:
        raise HTTPException(404, "Ese artículo no está en la tienda.")
    comprado = conexion.execute(
        """INSERT INTO compras (estudiante_id, articulo_id, precio) VALUES (%s, %s, %s)
           ON CONFLICT DO NOTHING""",
        (estudiante["id"], articulo_id, articulo["precio"]),
    ).rowcount
    if not comprado:
        raise HTTPException(409, "Ya tienes este artículo.")
    if saldo < articulo["precio"]:
        # El error deshace también la compra que se acaba de anotar.
        raise HTTPException(409, traducir(
            "Te faltan {faltan} dracmas.", idioma, faltan=articulo["precio"] - saldo
        ))
    dracmas = conexion.execute(
        "UPDATE estudiantes SET dracmas = dracmas - %s WHERE usuario_id = %s RETURNING dracmas",
        (articulo["precio"], estudiante["id"]),
    ).fetchone()["dracmas"]
    return {"dracmas": dracmas}
