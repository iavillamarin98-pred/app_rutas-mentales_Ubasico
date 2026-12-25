import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../widgets/codigo.dart';
import '../widgets/formulario.dart';
import 'ingreso.dart';

/// Paso 1, después de elegir el grado: apodo, correo y contraseña.
class PantallaDeRegistro extends StatefulWidget {
  const PantallaDeRegistro(this.sesion, this.grado, {super.key});

  final Sesion sesion;
  final String grado;

  @override
  State<PantallaDeRegistro> createState() => _PantallaDeRegistroState();
}

class _PantallaDeRegistroState extends State<PantallaDeRegistro> {
  final _apodo = TextEditingController();
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();

  /// Correo al que ya le enviamos un código. Si la persona vuelve atrás solo para
  /// cambiar el apodo, el mismo código sigue sirviendo.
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
          alConfirmar: (codigo) => widget.sesion.registrar(
            apodo: _apodo.text.trim(),
            correo: correo,
            contrasena: _contrasena.text,
            grado: widget.grado,
            codigo: codigo,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _apodo.dispose();
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PantallaDeFormulario(
    titulo: tr('Crea tu cuenta'),
    instruccion: tr('Llena estos tres datos.'),
    boton: tr('Continuar'),
    alEnviar: _continuar,
    campos: [
      Campo(
        nombre: tr('Apodo'),
        control: _apodo,
        ayuda: tr('Los demás verán este nombre. No uses tu nombre completo.'),
        sugerencias: const [AutofillHints.newUsername],
        revisar: revisarApodo,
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

/// Paso 2: escribir el código que llegó al correo. También lo usa el registro del tutor.
class PantallaParaConfirmarCorreo extends StatefulWidget {
  const PantallaParaConfirmarCorreo(
    this.sesion, {
    super.key,
    required this.correo,
    required this.alConfirmar,
  });

  final Sesion sesion;
  final String correo;

  /// Crea la cuenta con el código escrito.
  final Future<void> Function(String codigo) alConfirmar;

  @override
  State<PantallaParaConfirmarCorreo> createState() => _PantallaParaConfirmarCorreoState();
}

class _PantallaParaConfirmarCorreoState extends State<PantallaParaConfirmarCorreo> {
  final _codigo = TextEditingController();

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PantallaDeFormulario(
    titulo: tr('Revisa tu correo'),
    instruccion: tr('Enviamos un código de 6 números a {}. Si no lo ves, busca en Spam.', [
      widget.correo,
    ]),
    boton: tr('Crear mi cuenta'),
    alEnviar: () => widget.alConfirmar(_codigo.text.trim()),
    extra: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BotonDeReenvio(() => widget.sesion.api.pedirCodigoDeRegistro(widget.correo)),
        const SizedBox(height: 16),
        // El backend no dice en la app si un correo tiene cuenta: solo se lo escribe a su dueño.
        Text(tr('¿Ya tenías cuenta con este correo? Entonces no te llega un código.')),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => PantallaDeIngreso(widget.sesion, correo: widget.correo),
            ),
          ),
          child: Text(tr('Entrar con mi contraseña')),
        ),
      ],
    ),
    campos: [CampoDeCodigo(_codigo)],
  );
}
