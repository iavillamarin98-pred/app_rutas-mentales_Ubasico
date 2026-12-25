import 'package:material_ui/material_ui.dart';

import '../servicios/avance.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/aristoteles.dart';
import '../widgets/cantidades.dart';
import '../widgets/carga.dart';
import '../widgets/escena_de_historia.dart';
import '../widgets/fichas.dart';
import '../widgets/islas.dart';
import '../widgets/resolver_ejercicio.dart';

/// Elegir en qué isla ocurre la historia.
class PantallaDeAventuras extends StatefulWidget {
  const PantallaDeAventuras(this.sesion, {super.key});

  final Sesion sesion;

  @override
  State<PantallaDeAventuras> createState() => _PantallaDeAventurasState();
}

class _PantallaDeAventurasState extends State<PantallaDeAventuras> {
  late Future<List<dynamic>> _avance = widget.sesion.api.miAvance();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(tr('Aventura'), style: Theme.of(context).textTheme.headlineMedium),
            ),
            const SizedBox(height: 16),
            AristotelesDice(tr('Elige una isla y vive una historia.')),
            const SizedBox(height: 20),
            Carga(
              pedido: _avance,
              reintentar: () => setState(() {
                _avance = widget.sesion.api.miAvance();
              }),
              mostrar: (filas) => Column(
                children: [
                  for (final isla in Avance(filas).abiertas)
                    TarjetaDeIsla(
                      isla,
                      alTocar: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => PantallaDeHistoria(widget.sesion, isla),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Las cinco escenas de una historia, una por una. Cada una tiene un ejercicio.
class PantallaDeHistoria extends StatefulWidget {
  const PantallaDeHistoria(this.sesion, this.isla, {super.key});

  final Sesion sesion;
  final Isla isla;

  @override
  State<PantallaDeHistoria> createState() => _PantallaDeHistoriaState();
}

class _PantallaDeHistoriaState extends State<PantallaDeHistoria> {
  late Future<Map<String, dynamic>> _historia = widget.sesion.api.pedirHistoria(widget.isla.tema);
  final _desplazamiento = ScrollController();

  Future<void> _seguir(int id) async {
    final historia = await widget.sesion.api.verHistoria(id);
    if (!mounted) return;
    setState(() {
      _historia = Future.value(historia);
    });
    // La escena nueva se empieza a leer desde arriba.
    _desplazamiento.jumpTo(0);
  }

  @override
  void dispose() {
    _desplazamiento.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.isla.nombre)),
    body: SafeArea(
      child: SingleChildScrollView(
        controller: _desplazamiento,
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FichasDeSaldo(widget.sesion),
            const SizedBox(height: 20),
            Carga(
              pedido: _historia,
              espera: tr('Aristóteles prepara la historia…'),
              reintentar: () => setState(() {
                _historia = widget.sesion.api.pedirHistoria(widget.isla.tema);
              }),
              mostrar: _escena,
            ),
          ],
        ),
      ),
    ),
  );

  Widget _escena(Map<String, dynamic> historia) {
    final letras = Theme.of(context).textTheme;
    final escenas = historia['escenas'] as List;
    final actual = historia['escena_actual'] as int?;
    final escena =
        (actual == null ? escenas.last : escenas.firstWhere((e) => e['numero'] == actual))
            as Map<String, dynamic>;
    final dibujo = escena['dibujo'] as Map<String, dynamic>;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text('${historia['titulo']}', style: letras.headlineMedium)),
        const SizedBox(height: 12),
        _Progreso(
          resueltas: escenas.where((e) => e['resuelta'] == true).length,
          total: escenas.length,
          actual: actual,
        ),
        const SizedBox(height: 16),
        EscenaDeHistoria(dibujo, cuenta: widget.sesion.cuenta),
        const SizedBox(height: 16),
        if (actual == null) ...[
          AristotelesDice(tr('¡Terminaste la historia! Gracias por ayudarme.')),
          const SizedBox(height: 20),
          FilledButton(onPressed: () => Navigator.pop(context), child: Text(tr('Volver'))),
        ] else ...[
          Text('${escena['titulo']}', style: letras.titleLarge),
          const SizedBox(height: 8),
          Text('${escena['texto']}'),
          const SizedBox(height: 16),
          Cantidades(dibujo['cantidades'] as Map<String, dynamic>),
          const SizedBox(height: 24),
          ResolverEjercicio(
            widget.sesion,
            escena['ejercicio'] as Map<String, dynamic>,
            key: ValueKey(escena['ejercicio']['id']),
            seguir: actual == escenas.length ? tr('Ver el final') : tr('Seguir la historia'),
            alSeguir: () => _seguir(historia['id'] as int),
          ),
        ],
      ],
    );
  }
}

/// Un punto por escena. El texto dice lo mismo, para no depender del color.
class _Progreso extends StatelessWidget {
  const _Progreso({required this.resueltas, required this.total, required this.actual});

  final int resueltas;
  final int total;
  final int? actual;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 10,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(
        actual == null ? tr('Fin de la historia') : tr('Escena {} de {}', [actual, total]),
        style: Theme.of(context).textTheme.labelLarge,
      ),
      ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < total; i++)
              Container(
                width: 18,
                height: 18,
                margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(
                  color: i < resueltas ? Colores.acierto : Colores.tarjeta,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colores.tinta, width: 2),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}
