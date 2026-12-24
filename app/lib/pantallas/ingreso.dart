import 'package:material_ui/material_ui.dart';

import '../servicios/sesion.dart';
import '../widgets/formulario.dart';
import 'recuperacion.dart';

class PantallaDeIngreso extends StatefulWidget {
  const PantallaDeIngreso(this.sesion, {super.key});

  final Sesion sesion;

  @override
  State<PantallaDeIngreso> createState() => _PantallaDeIngresoState();
}

class _PantallaDeIngresoState extends State<PantallaDeIngreso> {
  final _usuario = TextEditingController();
  final _contrasena = TextEditingController();

  @override
  void dispose() {
    _usuario.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PantallaDeFormulario(
    titulo: '¡Hola otra vez!',
    instruccion: 'Escribe tus datos para entrar.',
    boton: 'Entrar',
    alEnviar: () => widget.sesion.iniciar(_usuario.text.trim(), _contrasena.text),
    extra: TextButton(
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => PantallaParaPedirCodigo(widget.sesion)),
      ),
      child: const Text('Olvidé mi contraseña'),
    ),
    campos: [
      Campo(
        nombre: 'Apodo o correo',
        control: _usuario,
        teclado: TextInputType.emailAddress,
        sugerencias: const [AutofillHints.username],
        revisar: (texto) => texto.trim().isEmpty ? 'Escribe tu apodo o tu correo.' : null,
      ),
      CampoDeContrasena(control: _contrasena),
    ],
  );
}
