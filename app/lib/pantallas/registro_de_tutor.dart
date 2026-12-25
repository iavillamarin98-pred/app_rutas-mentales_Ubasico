import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../widgets/formulario.dart';
import '../widgets/opciones.dart';
import 'registro.dart';

/// Los roles que acepta el backend, con su nombre para mostrar.
Map<String, String> get rolesDeTutor => {
  'docente': tr('Docente'),
  'familiar': tr('Familiar'),
  'especialista': tr('Especialista'),
};

/// Cuenta para quien acompaña a estudiantes. Entra con su correo: no tiene apodo.
class PantallaDeRegistroDeTutor extends StatefulWidget {
  const PantallaDeRegistroDeTutor(this.sesion, {super.key});

  final Sesion sesion;

  @override
  State<PantallaDeRegistroDeTutor> createState() => _PantallaDeRegistroDeTutorState();
}

class _PantallaDeRegistroDeTutorState extends State<PantallaDeRegistroDeTutor> {
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();
  String _rol = 'docente';

  /// Correo al que ya le enviamos un código: si vuelve atrás, el mismo sigue sirviendo.
  String? _correoConCodigo;

  Future<void> _continuar() async {
    final correo = _correo.text.trim();
    if (correo != _correoConCodigo) {
      await widget.sesion.api.pedirCodigoDeRegistro(correo);
      _correoConCodigo = correo;
    }
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PantallaParaConfirmarCorreo(
          widget.sesion,
          correo: correo,
          alConfirmar: (codigo) => widget.sesion.registrarTutor(
            rol: _rol,
            correo: correo,
            contrasena: _contrasena.text,
            codigo: codigo,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PantallaDeFormulario(
    titulo: tr('Cuenta de tutor'),
    instruccion: tr('Crea cursos, invita a tus estudiantes y mira su progreso.'),
    boton: tr('Continuar'),
    alEnviar: _continuar,
    campos: [
      Lista(
        nombre: tr('Soy'),
        valor: _rol,
        opciones: rolesDeTutor,
        alCambiar: (rol) => setState(() => _rol = rol),
      ),
      Campo(
        nombre: tr('Correo de Gmail'),
        control: _correo,
        ayuda: tr('Es privado. Te enviaremos un código.'),
        teclado: TextInputType.emailAddress,
        sugerencias: const [AutofillHints.email],
        revisar: revisarCorreo,
      ),
      CampoDeContrasena(control: _contrasena, nueva: true),
    ],
  );
}
