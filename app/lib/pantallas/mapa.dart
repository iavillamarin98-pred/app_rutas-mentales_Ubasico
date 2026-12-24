import 'package:material_ui/material_ui.dart';

import '../servicios/sesion.dart';
import '../widgets/carga.dart';
import '../widgets/dibujo_companero.dart';
import '../widgets/fichas.dart';
import '../widgets/islas.dart';
import 'companero.dart';
import 'cursos.dart';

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

  void _abrirIsla(Isla isla) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(isla.nombre),
      content: const Text('Muy pronto podrás practicar en esta isla.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Entendido')),
      ],
    ),
  );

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
              const Text('Elige una isla para empezar.'),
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
