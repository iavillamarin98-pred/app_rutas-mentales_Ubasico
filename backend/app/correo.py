"""Envía correos. Es el único archivo que conoce la cuenta remitente."""

import logging
import smtplib
import ssl
from email.message import EmailMessage

from app.config import configuracion

registro = logging.getLogger("uvicorn.error")


def enviar(destino: str, asunto: str, texto: str) -> None:
    """Si falla, queda en los registros: quien lo pidió no recibe el detalle."""
    if not (configuracion.smtp_usuario and configuracion.smtp_clave):
        # MODO DE PRUEBA: sin cuenta remitente en el .env, el correo se muestra aquí.
        registro.warning("CORREO DE PRUEBA (no se envió) para %s:\n%s", destino, texto)
        return

    mensaje = EmailMessage()
    mensaje["From"] = f"Aristóteles <{configuracion.smtp_usuario}>"
    mensaje["To"] = destino
    mensaje["Subject"] = asunto
    mensaje.set_content(texto)
    try:
        with smtplib.SMTP(
            configuracion.smtp_servidor, configuracion.smtp_puerto, timeout=20
        ) as servidor:
            servidor.starttls(context=ssl.create_default_context())  # conexión cifrada
            # Google muestra la clave con espacios, pero no forman parte de ella.
            servidor.login(
                configuracion.smtp_usuario, configuracion.smtp_clave.replace(" ", "")
            )
            servidor.send_message(mensaje)
        registro.info("Correo enviado.")  # sin la dirección: es un dato privado
    except (OSError, smtplib.SMTPException) as error:
        registro.error("No se pudo enviar un correo: %s", type(error).__name__)
