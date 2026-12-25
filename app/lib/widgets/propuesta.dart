import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../servicios/reporte.dart';
import 'tarjeta.dart';
import 'texto_con_x.dart';

/// Un grupo de ejercicios que la IA preparó para un curso, con ejemplos ya comprobados.
class TarjetaDePropuesta extends StatelessWidget {
  const TarjetaDePropuesta(this.propuesta, {super.key, this.color, required this.botones});

  /// {nombre_del_tema, tipo, maximo, ejercicios_posibles, ejemplos}
  final Map<String, dynamic> propuesta;
  final Color? color;
  final List<Widget> botones;

  /// La cantidad que cabe leer de un vistazo.
  String get _alcanza {
    final n = propuesta['ejercicios_posibles'] as int;
    return n > 1000 ? tr('Más de 1000 ejercicios distintos') : tr('{} ejercicios distintos', [n]);
  }

  @override
  Widget build(BuildContext context) {
    final letras = Theme.of(context).textTheme;
    return Tarjeta(
      color: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${propuesta['nombre_del_tema']}'),
          Text(conMayuscula('${propuesta['tipo']}'), style: letras.titleLarge),
          Text(tr('Números hasta {}', [propuesta['maximo']])),
          Text(_alcanza),
          const SizedBox(height: 12),
          Text(tr('Ejemplos'), style: letras.labelLarge),
          for (final ejemplo in propuesta['ejemplos'] as List)
            Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: TextoConX('$ejemplo')),
          for (final boton in botones) ...[const SizedBox(height: 12), boton],
        ],
      ),
    );
  }
}
