import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../servicios/reporte.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/carga.dart';
import '../widgets/formulario.dart';
import '../widgets/opciones.dart';
import '../widgets/pagina.dart';
import '../widgets/tarjeta.dart';

/// El progreso de un estudiante en un curso y las adaptaciones que le pone su tutor.
class PantallaDelEstudiante extends StatefulWidget {
  const PantallaDelEstudiante(
    this.sesion, {
    super.key,
    required this.cursoId,
    required this.estudianteId,
  });

  final Sesion sesion;
  final int cursoId;
  final int estudianteId;

  @override
  State<PantallaDelEstudiante> createState() => _PantallaDelEstudianteState();
}

class _PantallaDelEstudianteState extends State<PantallaDelEstudiante> with ConAcciones {
  late Future<Map<String, dynamic>> _reporte = _pedir();
  String _apodo = '';

  Future<Map<String, dynamic>> _pedir() async {
    final reporte = await widget.sesion.api.reporteDelEstudiante(
      widget.cursoId,
      widget.estudianteId,
    );
    // El título está fuera de Carga: hay que redibujarlo.
    if (mounted) setState(() => _apodo = '${reporte['apodo']}');
    return reporte;
  }

  Future<void> _sacar() async {
    final acepta = await confirmar(
      context,
      titulo: tr('¿Sacar a {} del curso?', [_apodo]),
      texto: tr('Su cuenta y su progreso no se borran. Con el código puede volver a entrar.'),
      si: tr('Sacar'),
    );
    if (!acepta) return;
    final salio = await hacer(
      () => widget.sesion.api.sacarEstudiante(widget.cursoId, widget.estudianteId),
    );
    if (salio && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Pagina(
    titulo: _apodo,
    detalle: tr('Solo ves lo que practica en este curso.'),
    hijos: [
      Carga(
        pedido: _reporte,
        reintentar: () => setState(() {
          _reporte = _pedir();
        }),
        mostrar: (reporte) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ..._progreso(reporte),
            Subtitulo(tr('Adaptaciones')),
            _Adaptaciones(
              reporte['adaptaciones'] as Map<String, dynamic>,
              alGuardar: (dificultad, maxPistas, sinTiempo) =>
                  widget.sesion.api.cambiarAdaptaciones(
                    widget.cursoId,
                    widget.estudianteId,
                    dificultad: dificultad,
                    maxPistas: maxPistas,
                    sinTiempo: sinTiempo,
                  ),
            ),
            const SizedBox(height: 20),
            if (aviso != null) Aviso(aviso!),
            TextButton(onPressed: ocupada ? null : _sacar, child: Text(tr('Sacar del curso'))),
          ],
        ),
      ),
    ],
  );

  List<Widget> _progreso(Map<String, dynamic> reporte) {
    final temas = (reporte['por_tema'] as List).cast<Map<String, dynamic>>();
    final tipos = (reporte['por_tipo'] as List).cast<Map<String, dynamic>>();
    final total = Totales.suma(temas.map(Totales.new));
    if (total.sinPractica) return [Text(tr('Aún no practica en este curso'))];
    return [
      Tarjeta(color: Colores.lila, child: _Datos(total)),
      Subtitulo(tr('Avance por tema')),
      for (final tema in temas) ...[
        _Tema(tema, [
          for (final tipo in tipos)
            if (tipo['tema'] == tema['tema']) tipo,
        ]),
        const SizedBox(height: 16),
      ],
    ];
  }
}

/// Todos los números del documento: aciertos, errores, intentos, pistas y tiempo.
class _Datos extends StatelessWidget {
  const _Datos(this.totales);

  final Totales totales;

  @override
  Widget build(BuildContext context) {
    final negrita = Theme.of(context).textTheme.labelLarge;
    return Column(
      children: [
        for (final (icono, nombre, valor) in [
          (Icons.check_circle_outline, tr('Ejercicios resueltos'), '${totales.resueltos}'),
          (Icons.star_outline, tr('Bien al primer intento'), '${totales.alPrimerIntento}'),
          (Icons.replay, tr('Respuestas dadas'), '${totales.intentos}'),
          (Icons.edit_outlined, tr('Errores'), '${totales.errores}'),
          (Icons.lightbulb_outline, tr('Pistas usadas'), '${totales.pistas}'),
          (Icons.timer_outlined, tr('Tiempo'), totales.tiempo),
        ])
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Icon(icono, size: 24),
                  const SizedBox(width: 12),
                  Expanded(child: Text(nombre)),
                  const SizedBox(width: 12),
                  Text(valor, style: negrita),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Un tema con su barra. Al tocarlo muestra el detalle y cada tipo de ejercicio.
class _Tema extends StatefulWidget {
  const _Tema(this.tema, this.tipos);

  final Map<String, dynamic> tema;
  final List<Map<String, dynamic>> tipos;

  @override
  State<_Tema> createState() => _TemaState();
}

class _TemaState extends State<_Tema> {
  bool _abierto = false;

  @override
  Widget build(BuildContext context) {
    final letras = Theme.of(context).textTheme;
    final totales = Totales(widget.tema);
    return Tarjeta(
      alTocar: () => setState(() => _abierto = !_abierto),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('${widget.tema['nombre_del_tema']}', style: letras.titleLarge)),
              Icon(
                _abierto ? Icons.expand_less : Icons.expand_more,
                semanticLabel: _abierto ? tr('Ver menos') : tr('Ver más'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: totales.parteAlPrimero,
                minHeight: 14,
                color: Colores.azul,
                backgroundColor: Colores.apagado,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tr('{} de {} resueltos al primer intento', [
              totales.alPrimerIntento,
              totales.resueltos,
            ]),
          ),
          if (_abierto) ...[
            const SizedBox(height: 12),
            _Datos(totales),
            const Divider(height: 28),
            for (final tipo in widget.tipos)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(conMayuscula('${tipo['tipo']}'), style: letras.labelLarge),
                    Text(
                      tr('Resueltos: {} · Errores: {} · Pistas: {}', [
                        tipo['resueltos'],
                        tipo['errores'],
                        tipo['pistas_usadas'],
                      ]),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Dificultad, pistas y tiempo. Nada cambia hasta tocar "Guardar".
class _Adaptaciones extends StatefulWidget {
  const _Adaptaciones(this.actuales, {required this.alGuardar});

  final Map<String, dynamic> actuales;
  final Future<void> Function(String dificultad, int? maxPistas, bool sinTiempo) alGuardar;

  @override
  State<_Adaptaciones> createState() => _AdaptacionesState();
}

class _AdaptacionesState extends State<_Adaptaciones> with ConAcciones {
  /// La lista no acepta null: este número significa "todas las pistas".
  static const _todas = -1;

  late String _dificultad = widget.actuales['dificultad'];
  late int _pistas = widget.actuales['max_pistas'] ?? _todas;
  late bool _sinTiempo = widget.actuales['sin_tiempo'];
  bool _guardado = false;

  void _cambiar(VoidCallback cambio) => setState(() {
    cambio();
    _guardado = false;
  });

  Future<void> _guardar() async {
    final bien = await hacer(
      () => widget.alGuardar(_dificultad, _pistas == _todas ? null : _pistas, _sinTiempo),
    );
    if (bien && mounted) setState(() => _guardado = true);
  }

  @override
  Widget build(BuildContext context) => Tarjeta(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Lista(
          nombre: tr('Dificultad'),
          valor: _dificultad,
          opciones: {
            'facil': tr('Fácil: números pequeños'),
            'normal': tr('Normal: de todo'),
            'dificil': tr('Difícil: números grandes'),
          },
          alCambiar: (valor) => _cambiar(() => _dificultad = valor),
        ),
        const SizedBox(height: 16),
        Lista(
          nombre: tr('Pistas por ejercicio'),
          valor: _pistas,
          opciones: {
            _todas: tr('Todas'),
            for (final n in {0, 1, 2, 3, if (_pistas > 3) _pistas})
              n: n == 0 ? tr('Ninguna') : tr('Hasta {}', [n]),
          },
          alCambiar: (valor) => _cambiar(() => _pistas = valor),
        ),
        const SizedBox(height: 16),
        Interruptor(
          nombre: tr('Modo sin tiempo'),
          detalle: tr('No se mide cuánto tarda.'),
          valor: _sinTiempo,
          alCambiar: (valor) => _cambiar(() => _sinTiempo = valor),
        ),
        const SizedBox(height: 16),
        if (aviso != null) ...[Aviso(aviso!), const SizedBox(height: 16)],
        FilledButton(
          onPressed: ocupada || _guardado ? null : _guardar,
          child: Text(_guardado ? tr('Guardado') : tr('Guardar adaptaciones')),
        ),
      ],
    ),
  );
}
