import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../widgets/formulario.dart';
import 'recuperacion.dart';

class PantallaDeIngreso extends StatefulWidget {
  const PantallaDeIngreso(this.sesion, {super.key, this.correo});

  final Sesion sesion;

  /// Si ya lo escribió al registrarse, no lo escribe otra vez.
  final String? correo;

  @override
  State<PantallaDeIngreso> createState() => _PantallaDeIngresoState();
}

class _PantallaDeIngresoState extends State<PantallaDeIngreso> {
  late final _usuario = TextEditingController(text: widget.correo);
  final _contrasena = TextEditingController();

  @override
  void dispose() {
    _usuario.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PantallaDeFormulario(
    titulo: tr('¡Hola otra vez!'),
    instruccion: tr('Escribe tus datos para entrar.'),
    boton: tr('Entrar'),
    alEnviar: () => widget.sesion.iniciar(_usuario.text.trim(), _contrasena.text),
    extra: TextButton(
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => PantallaParaPedirCodigo(widget.sesion)),
      ),
      child: Text(tr('Olvidé mi contraseña')),
    ),
    campos: [
      Campo(
        nombre: tr('Apodo o correo'),
        control: _usuario,
        teclado: TextInputType.emailAddress,
        sugerencias: const [AutofillHints.username],
        revisar: (texto) => texto.trim().isEmpty ? tr('Escribe tu apodo o tu correo.') : null,
      ),
      CampoDeContrasena(control: _contrasena),
    ],
  );
}
