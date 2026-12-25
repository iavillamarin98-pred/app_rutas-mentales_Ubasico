import 'package:material_ui/material_ui.dart';

import '../servicios/api.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../widgets/avatar_propio.dart';
import '../widgets/dibujo_companero.dart';
import '../widgets/formulario.dart';
import '../widgets/tarjeta.dart';
import 'avatar.dart';

/// Muestra a todos los compañeros a la vez, y el avatar si ya lo creó: nadie tiene que buscar opciones escondidas.
class PantallaDeCompanero extends StatefulWidget {
  const PantallaDeCompanero(this.sesion, {super.key});

  final Sesion sesion;

  @override
  State<PantallaDeCompanero> createState() => _PantallaDeCompaneroState();
}

class _PantallaDeCompaneroState extends State<PantallaDeCompanero> {
  late final AvatarPropio? _mio = AvatarPropio.guardado(widget.sesion.cuenta);
  late Personaje? _elegido = Personaje.deCuenta(widget.sesion.cuenta);
  bool _guardando = false;
  String? _aviso;

  Future<void> _guardar() async {
    final navegador = Navigator.of(context);
    setState(() {
      _guardando = true;
      _aviso = null;
    });
    try {
      switch (_elegido!) {
        case final Companero companero:
          await widget.sesion.elegirCompanero(companero.name);
        case final AvatarPropio avatar:
          await widget.sesion.usarAvatarPropio(avatar.partes);
      }
      // Si se abrió desde el mapa, vuelve a él. En una cuenta nueva, el mapa aparece solo.
      if (navegador.mounted && navegador.canPop()) navegador.pop();
    } on ErrorDeApi catch (error) {
      if (mounted) setState(() => _aviso = error.mensaje);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final letras = Theme.of(context).textTheme;
    return Scaffold(
      appBar: Navigator.of(context).canPop() ? AppBar() : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(tr('¿Quién viajará contigo?'), style: letras.headlineMedium),
              ),
              const SizedBox(height: 8),
              Text(tr('Elige un compañero. Puedes cambiarlo después.')),
              const SizedBox(height: 20),
              for (final Personaje companero in [...Companero.values, ?_mio]) ...[
                Tarjeta(
                  elegida: companero == _elegido,
                  alTocar: () => setState(() => _elegido = companero),
                  child: Row(
                    children: [
                      DibujoCompanero(companero),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (companero is Companero) ...[
                              Text(companero.nombre, style: letras.titleLarge),
                              Text(tr(companero.frase)),
                            ] else
                              Text(tr('Tu avatar'), style: letras.titleLarge),
                          ],
                        ),
                      ),
                      // La marca acompaña al color, para quien no distingue el azul.
                      if (companero == _elegido) const Icon(Icons.check_circle, size: 30),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (_aviso != null) ...[Aviso(_aviso!), const SizedBox(height: 16)],
              FilledButton(
                onPressed: _elegido == null || _guardando ? null : _guardar,
                child: Text(_guardando ? tr('Un momento…') : tr('Continuar')),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _guardando
                    ? null
                    : () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(builder: (_) => PantallaDeAvatar(widget.sesion)),
                      ),
                child: Text(_mio == null ? tr('Crear mi avatar') : tr('Cambiar mi avatar')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
