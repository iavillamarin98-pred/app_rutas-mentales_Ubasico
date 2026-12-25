import 'package:material_ui/material_ui.dart';

import '../servicios/api.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../widgets/carga.dart';
import '../widgets/formulario.dart';
import '../widgets/pagina.dart';
import '../widgets/propuesta.dart';
import '../widgets/tarjeta.dart';
import '../widgets/texto_con_x.dart';

/// Lo que reciben los estudiantes de un curso y lo que espera la respuesta del tutor.
class PantallaDeEjerciciosDelCurso extends StatefulWidget {
  const PantallaDeEjerciciosDelCurso(this.sesion, this.cursoId, this.curso, {super.key});

  final Sesion sesion;
  final int cursoId;
  final String curso;

  @override
  State<PantallaDeEjerciciosDelCurso> createState() => _PantallaDeEjerciciosDelCursoState();
}

typedef _Datos = ({List<dynamic> plantillas, List<dynamic> historias});

class _PantallaDeEjerciciosDelCursoState extends State<PantallaDeEjerciciosDelCurso>
    with ConAcciones {
  Api get _api => widget.sesion.api;
  late Future<_Datos> _datos = _leer();

  Future<_Datos> _leer() async => (
    plantillas: await _api.plantillasDelCurso(widget.cursoId),
    historias: await _api.historiasPorRevisar(widget.cursoId),
  );

  void _recargar() => setState(() {
    _datos = _leer();
  });

  Future<void> _cambiar(Future<void> Function() accion) async {
    await hacer(accion);
    if (mounted) _recargar();
  }

  Future<void> _dejarDeUsar(int id) async {
    final acepta = await confirmar(
      context,
      titulo: tr('¿Dejar de usarlos?'),
      texto: tr('Tus estudiantes ya no los recibirán. Lo que respondieron se conserva.'),
      si: tr('Dejar de usar'),
    );
    if (acepta) await _cambiar(() => _api.retirarPlantilla(widget.cursoId, id));
  }

  @override
  Widget build(BuildContext context) => Pagina(
    titulo: tr('Ejercicios del curso'),
    detalle: widget.curso,
    acciones: [
      IconButton(onPressed: _recargar, tooltip: tr('Actualizar'), icon: const Icon(Icons.refresh)),
    ],
    hijos: [
      if (aviso != null) ...[Aviso(aviso!), const SizedBox(height: 16)],
      Carga(
        pedido: _datos,
        reintentar: _recargar,
        mostrar: (datos) {
          final plantillas = datos.plantillas.cast<Map<String, dynamic>>();
          final activas = plantillas.where((p) => p['estado'] == 'activa');
          final pendientes = plantillas.where((p) => p['estado'] == 'propuesta');
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                activas.isEmpty
                    ? tr('Tus estudiantes reciben los ejercicios generales de cada tema.')
                    : tr(
                        'En estos temas reciben solo lo que elegiste. En los demás, los ejercicios generales.',
                      ),
              ),
              if (datos.historias.isNotEmpty) ...[
                Subtitulo(tr('Historias por leer')),
                Text(
                  tr(
                    'La cuenta ya está comprobada. Revisa si se entienden: tus estudiantes no las reciben hasta que las aceptes.',
                  ),
                ),
                const SizedBox(height: 12),
                for (final historia in datos.historias) ...[
                  _historia(historia as Map<String, dynamic>),
                  const SizedBox(height: 16),
                ],
              ],
              if (pendientes.isNotEmpty) Subtitulo(tr('Esperan tu respuesta')),
              for (final p in pendientes) ...[
                TarjetaDePropuesta(
                  p,
                  botones: [
                    FilledButton(
                      onPressed: ocupada
                          ? null
                          : () => _cambiar(() => _api.aprobarPlantilla(widget.cursoId, p['id'])),
                      child: Text(tr('Aprobar')),
                    ),
                    OutlinedButton(
                      onPressed: ocupada
                          ? null
                          : () => _cambiar(() => _api.retirarPlantilla(widget.cursoId, p['id'])),
                      child: Text(tr('No usar')),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              if (activas.isNotEmpty) Subtitulo(tr('En uso')),
              for (final p in activas) ...[
                TarjetaDePropuesta(
                  p,
                  botones: [
                    OutlinedButton(
                      onPressed: ocupada ? null : () => _dejarDeUsar(p['id'] as int),
                      child: Text(tr('Dejar de usar')),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ],
          );
        },
      ),
    ],
  );

  Widget _historia(Map<String, dynamic> historia) {
    void revisar(bool aprobada) => _cambiar(
      () => _api.revisarHistoria(widget.cursoId, historia['id'] as int, aprobada: aprobada),
    );
    return Tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextoConX('${historia['enunciado']}'),
          const SizedBox(height: 8),
          TextoConX(
            tr('Respuesta: {}', [historia['respuesta']]),
            estilo: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: ocupada ? null : () => revisar(true),
            child: Text(tr('Se entiende, usarla')),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: ocupada ? null : () => revisar(false),
            child: Text(tr('Descartar')),
          ),
        ],
      ),
    );
  }
}
