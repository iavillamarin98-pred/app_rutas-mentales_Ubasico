import 'package:material_ui/material_ui.dart';

import '../servicios/api.dart';
import '../servicios/idioma.dart';
import '../tema.dart';

/// Pantalla con título, una instrucción, campos y un botón principal.
/// La usan registro, ingreso y recuperación, para que todas se vean igual.
class PantallaDeFormulario extends StatefulWidget {
  const PantallaDeFormulario({
    super.key,
    required this.titulo,
    required this.instruccion,
    required this.campos,
    required this.boton,
    required this.alEnviar,
    this.extra,
  });

  final String titulo;
  final String instruccion;
  final List<Widget> campos;
  final String boton;

  /// Lo que hace el botón. Si lanza un ErrorDeApi, se muestra el aviso.
  final Future<void> Function() alEnviar;
  final Widget? extra;

  @override
  State<PantallaDeFormulario> createState() => _PantallaDeFormularioState();
}

class _PantallaDeFormularioState extends State<PantallaDeFormulario> {
  final _formulario = GlobalKey<FormState>();
  bool _enviando = false;
  String? _aviso;

  Future<void> _enviar() async {
    if (_enviando) return;
    setState(() => _aviso = null);
    if (!_formulario.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _enviando = true);
    try {
      await widget.alEnviar();
    } on ErrorDeApi catch (error) {
      if (mounted) setState(() => _aviso = error.mensaje);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final letras = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Form(
          key: _formulario,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(header: true, child: Text(widget.titulo, style: letras.headlineMedium)),
                const SizedBox(height: 8),
                Text(widget.instruccion),
                const SizedBox(height: 24),
                for (final campo in widget.campos) ...[campo, const SizedBox(height: 20)],
                if (_aviso != null) ...[Aviso(_aviso!), const SizedBox(height: 20)],
                FilledButton(
                  onPressed: _enviando ? null : _enviar,
                  child: Text(_enviando ? tr('Un momento…') : widget.boton),
                ),
                if (widget.extra != null) ...[const SizedBox(height: 12), widget.extra!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Aviso amable en color coral. El lector de pantalla lo lee al aparecer.
class Aviso extends StatelessWidget {
  const Aviso(this.mensaje, {super.key});

  final String mensaje;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colores.aviso,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colores.tinta, width: 2),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Colores.tinta),
          const SizedBox(width: 12),
          Expanded(child: Text(mensaje)),
        ],
      ),
    ),
  );
}

/// Campo con su nombre siempre visible encima.
class Campo extends StatelessWidget {
  const Campo({
    super.key,
    required this.nombre,
    required this.control,
    this.ayuda,
    this.revisar,
    this.teclado,
    this.sugerencias,
    this.oculto = false,
    this.boton,
  });

  final String nombre;
  final TextEditingController control;
  final String? ayuda;
  final String? Function(String texto)? revisar;
  final TextInputType? teclado;

  /// Permite que el celular ofrezca los datos que ya tiene guardados.
  final Iterable<String>? sugerencias;
  final bool oculto;
  final Widget? boton;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ExcludeSemantics(child: Text(nombre, style: Theme.of(context).textTheme.labelLarge)),
      const SizedBox(height: 8),
      Semantics(
        label: nombre,
        child: TextFormField(
          controller: control,
          obscureText: oculto,
          keyboardType: teclado,
          autofillHints: sugerencias,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.next,
          style: TextStyle(fontSize: 20, color: Colores.tinta),
          decoration: InputDecoration(helperText: ayuda, suffixIcon: boton),
          validator: (texto) => revisar?.call(texto ?? ''),
        ),
      ),
    ],
  );
}

/// Campo de contraseña con un botón para verla. Así no hace falta escribirla dos veces.
class CampoDeContrasena extends StatefulWidget {
  const CampoDeContrasena({super.key, required this.control, this.nombre, this.nueva = false});

  final TextEditingController control;

  /// null = "Contraseña".
  final String? nombre;

  /// true al crear una contraseña; false al iniciar sesión.
  final bool nueva;

  @override
  State<CampoDeContrasena> createState() => _CampoDeContrasenaState();
}

class _CampoDeContrasenaState extends State<CampoDeContrasena> {
  bool _oculta = true;

  @override
  Widget build(BuildContext context) => Campo(
    nombre: widget.nombre ?? tr('Contraseña'),
    control: widget.control,
    oculto: _oculta,
    ayuda: widget.nueva ? tr('Usa 8 letras o números, o más.') : null,
    sugerencias: [widget.nueva ? AutofillHints.newPassword : AutofillHints.password],
    revisar: widget.nueva
        ? revisarContrasenaNueva
        : (texto) => texto.isEmpty ? tr('Escribe tu contraseña.') : null,
    boton: IconButton(
      onPressed: () => setState(() => _oculta = !_oculta),
      tooltip: _oculta ? tr('Ver la contraseña') : tr('Ocultar la contraseña'),
      icon: Icon(_oculta ? Icons.visibility : Icons.visibility_off, color: Colores.tinta),
    ),
  );
}

// ---------- Revisiones antes de enviar. El backend siempre vuelve a revisar. ----------

String? revisarContrasenaNueva(String texto) =>
    texto.length < 8 ? tr('Escribe 8 letras o números, o más.') : null;

String? revisarApodo(String texto) {
  // Letras de cualquier idioma, números y guion bajo: la misma regla del backend.
  final valido = RegExp(r'^[\p{L}\p{N}_]{3,20}$', unicode: true).hasMatch(texto.trim());
  return valido ? null : tr('Usa de 3 a 20 letras o números, sin espacios.');
}

String? revisarCorreo(String texto) {
  final valido = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(texto.trim());
  return valido ? null : tr('Escribe tu correo completo. Ejemplo: nombre@gmail.com');
}
