import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../widgets/formulario.dart';
import '../widgets/opciones.dart';
import 'ingreso.dart';
import 'registro.dart';

/// Los roles que acepta el backend, con su nombre para mostrar.
Map<String, String> get rolesDeTutor => {
  'docente': tr('Docente'),
  'familiar': tr('Familiar'),
  'especialista': tr('Especialista'),
};

/// Pregunta si ya tiene cuenta: solo quien crea una nueva necesita un código.
class PuertaDelTutor extends StatelessWidget {
  const PuertaDelTutor(this.sesion, {super.key});

  final Sesion sesion;

  @override
  Widget build(BuildContext context) {
    void abrir(Widget pantalla) =>
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => pantalla));

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  tr('Docente o familiar'),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: 8),
              Text(tr('Si ya tienes cuenta, entras con tu correo y tu contraseña, sin código.')),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => abrir(PantallaDeIngreso(sesion)),
                child: Text(tr('Ya tengo cuenta')),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => abrir(PantallaDeRegistroDeTutor(sesion)),
                child: Text(tr('Crear una cuenta')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
