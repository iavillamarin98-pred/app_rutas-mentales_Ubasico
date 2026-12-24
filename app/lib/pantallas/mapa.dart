import 'package:material_ui/material_ui.dart';

import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/aristoteles.dart';
import '../widgets/carga.dart';
import '../widgets/dibujo_companero.dart';
import '../widgets/fichas.dart';
import '../widgets/islas.dart';
import '../widgets/tarjeta.dart';
import 'companero.dart';
import 'cursos.dart';
import 'ejercicio.dart';

class PantallaDelMapa extends StatefulWidget {
  const PantallaDelMapa(this.sesion, {super.key});

  final Sesion sesion;

  @override
  State<PantallaDelMapa> createState() => _PantallaDelMapaState();
}

class _PantallaDelMapaState extends State<PantallaDelMapa> {
  late Future<List<dynamic>> _avance = widget.sesion.api.miAvance();

  void _abrir(Widget pantalla) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => pantalla));

  void _recargar() => setState(() {
    _avance = widget.sesion.api.miAvance();
  });

  Future<void> _abrirIsla(Isla isla) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => PantallaDeEjercicio(widget.sesion, isla)),
    );
    // Al volver, el mapa muestra lo que acaba de resolver.
    if (mounted) _recargar();
  }

  @override
  Widget build(BuildContext context) {
    final cuenta = widget.sesion.cuenta;
    final companero = Companero.deCuenta(cuenta);
    final letras = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FichasDeSaldo(widget.sesion),
              const SizedBox(height: 20),
              Row(
                children: [
                  if (companero != null) ...[DibujoCompanero(companero), const SizedBox(width: 16)],
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text('¡Hola, ${cuenta['usuario']}!', style: letras.headlineMedium),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const AristotelesDice('¿Qué misterio resolvemos hoy? Elige una isla.'),
              const SizedBox(height: 16),
              Carga(
                pedido: _avance,
                reintentar: _recargar,
                mostrar: (avance) {
                  final resueltos = {
                    for (final fila in avance) fila['tema']: fila['resueltos'] as int,
                  };
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Ruta(resueltos.values.where((cuantos) => cuantos > 0).length),
                      const SizedBox(height: 20),
                      for (final isla in Isla.values)
                        TarjetaDeIsla(
                          isla,
                          avance: _resueltos(resueltos[isla.tema] ?? 0),
                          alTocar: () => _abrirIsla(isla),
                        ),
                      const IslaCerrada(),
                    ],
                  );
                },
              ),
              const SizedBox(height: 28),
              OutlinedButton(
                onPressed: () => _abrir(PantallaDeCursos(widget.sesion)),
                child: const Text('Mis cursos'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => _abrir(PantallaDeCompanero(widget.sesion)),
                child: const Text('Cambiar compañero'),
              ),
              const SizedBox(height: 12),
              TextButton(onPressed: widget.sesion.salir, child: const Text('Cerrar sesión')),
            ],
          ),
        ),
      ),
    );
  }

  static String _resueltos(int cuantos) => switch (cuantos) {
    0 => 'Aún no empiezas',
    1 => '1 ejercicio resuelto',
    _ => '$cuantos ejercicios resueltos',
  };
}

/// Cuántas islas ya empezó. Es solo su progreso: no se compara con nadie.
class _Ruta extends StatelessWidget {
  const _Ruta(this.empezadas);

  final int empezadas;

  @override
  Widget build(BuildContext context) => Tarjeta(
    color: Colores.lila,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tu ruta: $empezadas de ${Isla.values.length} islas visitadas',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 10),
        ExcludeSemantics(
          child: Container(
            height: 16,
            decoration: BoxDecoration(
              color: Colores.tarjeta,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colores.marino, width: 2),
            ),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: empezadas / Isla.values.length,
              child: const ColoredBox(color: Colores.azul, child: SizedBox.expand()),
            ),
          ),
        ),
      ],
    ),
  );
}
