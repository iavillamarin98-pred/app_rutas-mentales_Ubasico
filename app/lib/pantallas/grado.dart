import 'package:material_ui/material_ui.dart';

import '../servicios/api.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../widgets/carga.dart';
import '../widgets/formulario.dart';
import '../widgets/tarjeta.dart';

/// Elegir el grado escolar. Se usa al registrarse y desde el perfil.
class PantallaDeGrado extends StatefulWidget {
  const PantallaDeGrado(this.sesion, {super.key, this.actual, required this.alElegir});

  final Sesion sesion;

  /// El grado que ya tiene. null al registrarse.
  final String? actual;

  /// Si lanza un ErrorDeApi, se muestra el aviso.
  final Future<void> Function(String grado) alElegir;

  @override
  State<PantallaDeGrado> createState() => _PantallaDeGradoState();
}

class _PantallaDeGradoState extends State<PantallaDeGrado> {
  late Future<List<dynamic>> _grados = widget.sesion.api.grados();
  bool _ocupada = false;
  String? _aviso;

  Future<void> _elegir(String grado) async {
    setState(() {
      _ocupada = true;
      _aviso = null;
    });
    try {
      await widget.alElegir(grado);
    } on ErrorDeApi catch (error) {
      _aviso = error.mensaje;
    } finally {
      if (mounted) setState(() => _ocupada = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final letras = Theme.of(context).textTheme;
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
                child: Text(tr('¿En qué grado estás?'), style: letras.headlineMedium),
              ),
              const SizedBox(height: 8),
              Text(tr('Puedes cambiarlo después en tu perfil.')),
              const SizedBox(height: 20),
              if (_aviso != null) ...[Aviso(_aviso!), const SizedBox(height: 16)],
              Carga(
                pedido: _grados,
                reintentar: () => setState(() {
                  _grados = widget.sesion.api.grados();
                }),
                mostrar: (grados) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final grado in grados) ...[
                      Tarjeta(
                        elegida: grado['id'] == widget.actual,
                        alTocar: _ocupada ? null : () => _elegir(grado['id'] as String),
                        child: Row(
                          children: [
                            Expanded(child: Text('${grado['nombre']}', style: letras.titleLarge)),
                            if (grado['id'] == widget.actual)
                              Icon(Icons.check_circle, size: 30, semanticLabel: tr('Tu grado'))
                            else
                              const Icon(Icons.arrow_forward),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
