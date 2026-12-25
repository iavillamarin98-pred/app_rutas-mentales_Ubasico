import 'package:material_ui/material_ui.dart';

import '../servicios/api.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/articulos.dart';
import '../widgets/avatar_propio.dart';
import '../widgets/dibujo_companero.dart';
import '../widgets/formulario.dart';

/// Armar el avatar propio. El dibujo queda siempre a la vista mientras se elige.
class PantallaDeAvatar extends StatefulWidget {
  const PantallaDeAvatar(this.sesion, {super.key});

  final Sesion sesion;

  @override
  State<PantallaDeAvatar> createState() => _PantallaDeAvatarState();
}

class _PantallaDeAvatarState extends State<PantallaDeAvatar> {
  late AvatarPropio _avatar = AvatarPropio.guardado(widget.sesion.cuenta) ?? const AvatarPropio();
  bool _guardando = false;
  String? _aviso;

  Future<void> _guardar() async {
    final navegador = Navigator.of(context);
    setState(() {
      _guardando = true;
      _aviso = null;
    });
    try {
      await widget.sesion.usarAvatarPropio(_avatar.partes);
      // Vuelve a donde estaba antes de elegir compañero.
      if (navegador.mounted) navegador.popUntil((ruta) => ruta.isFirst);
    } on ErrorDeApi catch (error) {
      if (mounted) setState(() => _aviso = error.mensaje);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  void _cambiar(AvatarPropio nuevo) => setState(() => _avatar = nuevo);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('Tu avatar'))),
    body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: Colores.lila,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colores.tinta, width: 2),
            ),
            child: Center(
              child: DibujoCompanero(
                _avatar,
                tamano: 140,
                accesorio: Articulo.puesto(widget.sesion.cuenta, TipoDeArticulo.accesorio),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _cambiar(AvatarPropio.alAzar()),
                    icon: const Icon(Icons.shuffle),
                    label: Text(tr('Sorpréndeme')),
                  ),
                  const SizedBox(height: 20),
                  _Opciones(
                    titulo: tr('Piel'),
                    opciones: [
                      for (final (i, piel) in Piel.values.indexed)
                        _Opcion(
                          nombre: tr('Tono {}', [i + 1]),
                          color: piel.color,
                          elegida: piel == _avatar.piel,
                          alTocar: () => _cambiar(_avatar.con(piel: piel)),
                        ),
                    ],
                  ),
                  _Opciones(
                    titulo: tr('Peinado'),
                    opciones: [
                      for (final peinado in Peinado.values)
                        _Opcion(
                          nombre: tr(peinado.nombre),
                          dibujo: _avatar.con(peinado: peinado),
                          elegida: peinado == _avatar.peinado,
                          alTocar: () => _cambiar(_avatar.con(peinado: peinado)),
                        ),
                    ],
                  ),
                  _Opciones(
                    titulo: _avatar.peinado == Peinado.panuelo
                        ? tr('Color del pañuelo')
                        : tr('Color del cabello'),
                    opciones: [
                      for (final cabello in ColorDeCabello.values)
                        _Opcion(
                          nombre: tr(cabello.nombre),
                          color: cabello.color,
                          elegida: cabello == _avatar.cabello,
                          alTocar: () => _cambiar(_avatar.con(cabello: cabello)),
                        ),
                    ],
                  ),
                  _Opciones(
                    titulo: tr('Ropa'),
                    opciones: [
                      for (final ropa in Ropa.values)
                        _Opcion(
                          nombre: tr(ropa.nombre),
                          color: ropa.color,
                          elegida: ropa == _avatar.ropa,
                          alTocar: () => _cambiar(_avatar.con(ropa: ropa)),
                        ),
                    ],
                  ),
                  Text(tr('En la tienda hay gafas, broches y bufandas para tu avatar.')),
                  const SizedBox(height: 20),
                  if (_aviso != null) ...[Aviso(_aviso!), const SizedBox(height: 16)],
                  FilledButton(
                    onPressed: _guardando ? null : _guardar,
                    child: Text(_guardando ? tr('Un momento…') : tr('Usar este avatar')),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Opciones extends StatelessWidget {
  const _Opciones({required this.titulo, required this.opciones});

  final String titulo;
  final List<Widget> opciones;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(titulo, style: Theme.of(context).textTheme.titleLarge)),
        const SizedBox(height: 10),
        Wrap(spacing: 12, runSpacing: 12, children: opciones),
      ],
    ),
  );
}

/// Un cuadro de color, o un avatar pequeño, con su nombre debajo.
class _Opcion extends StatelessWidget {
  const _Opcion({
    required this.nombre,
    required this.elegida,
    required this.alTocar,
    this.color,
    this.dibujo,
  });

  final String nombre;
  final bool elegida;
  final VoidCallback alTocar;
  final Color? color;
  final AvatarPropio? dibujo;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: elegida,
    child: InkWell(
      onTap: alTocar,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color ?? Colores.lila,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: elegida ? Colores.azul : Colores.tinta,
                width: elegida ? 4 : 2,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (dibujo case final dibujo?) DibujoCompanero(dibujo, tamano: 58),
                // La marca acompaña al borde, para quien no distingue el azul.
                if (elegida)
                  Align(
                    alignment: dibujo == null ? Alignment.center : Alignment.bottomRight,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(color: Pinturas.blanco, shape: BoxShape.circle),
                      child: Icon(Icons.check_circle, size: 26, color: Pinturas.marino),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(nombre, style: Theme.of(context).textTheme.labelLarge),
        ],
      ),
    ),
  );
}
