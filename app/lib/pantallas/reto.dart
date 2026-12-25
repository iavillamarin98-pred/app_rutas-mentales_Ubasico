import 'package:material_ui/material_ui.dart';

import '../servicios/api.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/aristoteles.dart';
import '../widgets/dracmas.dart';
import '../widgets/formulario.dart';
import '../widgets/tarjeta.dart';

void abrirReto(BuildContext context, Sesion sesion) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => PantallaDelReto(sesion)));

/// Cada 5 ejercicios, el estudiante resuelve la cuenta de sus dracmas.
///
/// La app no sabe el resultado ni calcula el premio: de eso se encarga el backend.
class PantallaDelReto extends StatefulWidget {
  const PantallaDelReto(this.sesion, {super.key});

  final Sesion sesion;

  @override
  State<PantallaDelReto> createState() => _PantallaDelRetoState();
}

class _PantallaDelRetoState extends State<PantallaDelReto> {
  final _numero = TextEditingController();

  // Se guarda aquí porque, al responder, la sesión ya no lo tiene.
  late final Map<String, dynamic> _reto = widget.sesion.reto!;
  Map<String, dynamic>? _resultado;

  @override
  void dispose() {
    _numero.dispose();
    super.dispose();
  }

  Future<void> _responder() async {
    Map<String, dynamic> resultado;
    try {
      resultado = await widget.sesion.responderReto(int.parse(_numero.text.trim()));
    } on ErrorDeApi catch (error) {
      if (error.codigo != 409) rethrow;
      // Se cortó internet justo después de responder: la respuesta sí se guardó.
      await widget.sesion.refrescar();
      resultado = {'correcto': true, 'mensaje': error.mensaje, 'cambio_de_dracmas': 0};
    }
    if (mounted) setState(() => _resultado = resultado);
  }

  @override
  Widget build(BuildContext context) {
    final resultado = _resultado;
    final premio = _reto['premio'] as int;
    if (resultado != null) return _pantallaDelResultado(resultado);
    // Aquí no va la ficha de dracmas: mostraría la respuesta.
    return PantallaDeFormulario(
      titulo: tr('Reto de dracmas'),
      instruccion: tr('Si aciertas, ganas {}. Si no, pierdes {}.', [dracmas(premio), premio]),
      campos: [
        AristotelesDice(tr('¿Cuántos dracmas son?')),
        Tarjeta(
          color: Colores.amarillo,
          child: Text(
            '${_reto['cuenta']} = ?',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
          ),
        ),
        Campo(
          nombre: tr('Tu respuesta'),
          control: _numero,
          teclado: TextInputType.number,
          revisar: (texto) => RegExp(r'^\d{1,6}$').hasMatch(texto.trim())
              ? null
              : tr('Escribe solo el número. Ejemplo: 20'),
        ),
      ],
      boton: tr('Responder'),
      alEnviar: _responder,
    );
  }

  Widget _pantallaDelResultado(Map<String, dynamic> resultado) => Scaffold(
    appBar: AppBar(),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              child: Tarjeta(
                color: resultado['correcto'] == true ? Colores.acierto : Colores.aviso,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${resultado['mensaje']}', style: Theme.of(context).textTheme.titleLarge),
                    if (resultado['cambio_de_dracmas'] != 0) ...[
                      const SizedBox(height: 8),
                      CambioDeDracmas(resultado['cambio_de_dracmas'] as int),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: () => Navigator.pop(context), child: Text(tr('Seguir'))),
          ],
        ),
      ),
    ),
  );
}
