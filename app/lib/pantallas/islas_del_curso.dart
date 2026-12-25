import 'package:material_ui/material_ui.dart';

import '../servicios/api.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../widgets/carga.dart';
import '../widgets/formulario.dart';
import '../widgets/opciones.dart';
import '../widgets/pagina.dart';
import '../widgets/tarjeta.dart';

typedef IslaDelCurso = ({String tema, String nombre, bool abierta});

/// Lo que responde GET /cursos/{id}/islas, separado en lo que está en el curso y lo que no.
class IslasDelCurso {
  IslasDelCurso(Map<String, dynamic> datos)
    : elegidas = datos['elegidas'],
      delCurso = [
        for (final grado in datos['grados'] as List)
          for (final isla in grado['islas'] as List)
            if (isla['desbloqueada'] != null) _leer(isla),
      ],
      porAgregar = [
        for (final grado in datos['grados'] as List)
          (
            grado: '${grado['nombre']}',
            islas: [
              for (final isla in grado['islas'] as List)
                if (isla['desbloqueada'] == null) _leer(isla),
            ],
          ),
      ];

  static IslaDelCurso _leer(dynamic isla) => (
    tema: isla['tema'] as String,
    nombre: '${isla['nombre']}',
    abierta: isla['desbloqueada'] == true,
  );

  /// false = curso antiguo: cada estudiante ve las islas de su grado.
  final bool elegidas;
  final List<IslaDelCurso> delCurso;
  final List<({String grado, List<IslaDelCurso> islas})> porAgregar;
}

/// El tutor agrega o quita islas y decide cuáles ven ya sus estudiantes.
class PantallaDeIslasDelCurso extends StatefulWidget {
  const PantallaDeIslasDelCurso(this.sesion, this.cursoId, this.curso, {super.key});

  final Sesion sesion;
  final int cursoId;
  final String curso;

  @override
  State<PantallaDeIslasDelCurso> createState() => _PantallaDeIslasDelCursoState();
}

class _PantallaDeIslasDelCursoState extends State<PantallaDeIslasDelCurso> with ConAcciones {
  Api get _api => widget.sesion.api;

  late Future<void> _primera = _leer();
  late IslasDelCurso _islas;

  Future<void> _leer() async => _islas = IslasDelCurso(await _api.islasDelCurso(widget.cursoId));

  /// Guarda y vuelve a leer sin mostrar la espera, para que la lista no salte.
  Future<void> _cambiar(Future<void> Function() accion) => hacer(() async {
    try {
      await accion();
    } finally {
      await _leer();
    }
  });

  Future<void> _agregar(List<IslaDelCurso> islas) async {
    if (!_islas.elegidas) {
      final acepta = await confirmar(
        context,
        titulo: tr('¿Elegir tú las islas?'),
        texto: tr(
          'Tus estudiantes ya no verán las islas de su grado: solo las que abras aquí. No pierden su progreso.',
        ),
        si: tr('Elegir'),
      );
      if (!acepta) return;
    }
    await _cambiar(() async {
      for (final isla in islas) {
        await _api.ponerIsla(widget.cursoId, isla.tema, desbloqueada: false);
      }
    });
  }

  Future<void> _quitar(IslaDelCurso isla) async {
    final acepta = await confirmar(
      context,
      titulo: tr('¿Quitar {}?', [isla.nombre]),
      texto: tr('Tus estudiantes no pierden su progreso. Puedes agregarla otra vez.'),
      si: tr('Quitar'),
    );
    if (acepta) await _cambiar(() => _api.quitarIsla(widget.cursoId, isla.tema));
  }

  @override
  Widget build(BuildContext context) => Pagina(
    titulo: tr('Islas del curso'),
    detalle: widget.curso,
    hijos: [
      Carga(
        pedido: _primera,
        reintentar: () => setState(() {
          _primera = _leer();
        }),
        mostrar: (_) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _islas.elegidas
                  ? tr('Tus estudiantes solo ven las islas abiertas.')
                  : tr('Ahora cada estudiante ve las islas de su grado.'),
            ),
            if (aviso != null) ...[const SizedBox(height: 16), Aviso(aviso!)],
            if (_islas.delCurso.isNotEmpty) Subtitulo(tr('En el curso')),
            for (final isla in _islas.delCurso) ...[_delCurso(isla), const SizedBox(height: 16)],
            if (_islas.porAgregar.any((g) => g.islas.isNotEmpty)) ...[
              Subtitulo(tr('Agregar islas')),
              Text(tr('Se agregan cerradas. Ábrelas cuando quieras.')),
            ],
            for (final (:grado, :islas) in _islas.porAgregar)
              if (islas.isNotEmpty) ...[const SizedBox(height: 16), _porAgregar(grado, islas)],
          ],
        ),
      ),
    ],
  );

  Widget _delCurso(IslaDelCurso isla) => Tarjeta(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(isla.abierta ? Icons.lock_open : Icons.lock_outline),
            const SizedBox(width: 12),
            Expanded(child: Text(isla.nombre, style: Theme.of(context).textTheme.titleLarge)),
          ],
        ),
        const SizedBox(height: 8),
        Interruptor(
          nombre: isla.abierta ? tr('Abierta') : tr('Cerrada'),
          detalle: isla.abierta ? tr('Ya pueden practicar.') : tr('Todavía no la ven.'),
          valor: isla.abierta,
          alCambiar: (abrir) =>
              _cambiar(() => _api.ponerIsla(widget.cursoId, isla.tema, desbloqueada: abrir)),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: ocupada ? null : () => _quitar(isla),
            child: Text(tr('Quitar')),
          ),
        ),
      ],
    ),
  );

  Widget _porAgregar(String grado, List<IslaDelCurso> islas) => Tarjeta(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(grado, style: Theme.of(context).textTheme.titleLarge),
        for (final isla in islas)
          Row(
            children: [
              Expanded(child: Text(isla.nombre)),
              const SizedBox(width: 8),
              IconButton(
                onPressed: ocupada ? null : () => _agregar([isla]),
                tooltip: tr('Agregar {}', [isla.nombre]),
                iconSize: 32,
                constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        if (islas.length > 1)
          TextButton(
            onPressed: ocupada ? null : () => _agregar(islas),
            child: Text(tr('Agregar todas')),
          ),
      ],
    ),
  );
}
