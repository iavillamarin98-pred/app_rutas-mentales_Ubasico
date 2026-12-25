import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../widgets/codigo.dart';
import '../widgets/formulario.dart';

/// Paso 1: escribir el correo para recibir el código.
class PantallaParaPedirCodigo extends StatefulWidget {
  const PantallaParaPedirCodigo(this.sesion, {super.key});

  final Sesion sesion;

  @override
  State<PantallaParaPedirCodigo> createState() => _PantallaParaPedirCodigoState();
}

class _PantallaParaPedirCodigoState extends State<PantallaParaPedirCodigo> {
  final _correo = TextEditingController();

  @override
  void dispose() {
    _correo.dispose();
    super.dispose();
  }

  Future<void> _pedir() async {
    final correo = _correo.text.trim();
    await widget.sesion.api.pedirCodigo(correo);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => PantallaDeContrasenaNueva(widget.sesion, correo)),
    );
  }

  @override
  Widget build(BuildContext context) => PantallaDeFormulario(
    titulo: tr('Recupera tu cuenta'),
    instruccion: tr('Te enviaremos un código a tu correo.'),
    boton: tr('Enviar código'),
    alEnviar: _pedir,
    campos: [
      Campo(
        nombre: tr('Correo de tu cuenta'),
        control: _correo,
        teclado: TextInputType.emailAddress,
        sugerencias: const [AutofillHints.email],
        revisar: revisarCorreo,
      ),
    ],
  );
}

/// Paso 2: escribir el código y una contraseña nueva.
class PantallaDeContrasenaNueva extends StatefulWidget {
  const PantallaDeContrasenaNueva(this.sesion, this.correo, {super.key});

  final Sesion sesion;
  final String correo;

  @override
  State<PantallaDeContrasenaNueva> createState() => _PantallaDeContrasenaNuevaState();
}

class _PantallaDeContrasenaNuevaState extends State<PantallaDeContrasenaNueva> {
  final _codigo = TextEditingController();
  final _contrasena = TextEditingController();

  @override
  void dispose() {
    _codigo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PantallaDeFormulario(
    titulo: tr('Escribe el código'),
    // No dice si el correo tiene cuenta: eso es privado.
    instruccion: tr(
      'Si {} tiene una cuenta, recibirá un código de 6 números. Si no lo ves, busca en Spam.',
      [widget.correo],
    ),
    boton: tr('Guardar y entrar'),
    alEnviar: () =>
        widget.sesion.cambiarContrasena(widget.correo, _codigo.text.trim(), _contrasena.text),
    extra: BotonDeReenvio(() => widget.sesion.api.pedirCodigo(widget.correo)),
    campos: [
      CampoDeCodigo(_codigo),
      CampoDeContrasena(control: _contrasena, nombre: tr('Contraseña nueva'), nueva: true),
    ],
  );
}
