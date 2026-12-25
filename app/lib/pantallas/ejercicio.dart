import 'package:material_ui/material_ui.dart';

import '../servicios/avance.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../widgets/carga.dart';
import '../widgets/celebracion.dart';
import '../widgets/fichas.dart';
import '../widgets/resolver_ejercicio.dart';

/// Practica una isla: un ejercicio tras otro.
class PantallaDeEjercicio extends StatefulWidget {
  const PantallaDeEjercicio(this.sesion, this.isla, {super.key, this.cursoId});

  final Sesion sesion;
  final Isla isla;

  /// null = practica por su cuenta, con el banco general.
  final int? cursoId;

  @override
  State<PantallaDeEjercicio> createState() => _PantallaDeEjercicioState();
}

class _PantallaDeEjercicioState extends State<PantallaDeEjercicio> {
  late Future<Map<String, dynamic>> _ejercicio = _pedir();
  late int _resueltos = widget.isla.resueltos;

  Future<Map<String, dynamic>> _pedir() =>
      widget.sesion.api.pedirEjercicio(widget.isla.tema, cursoId: widget.cursoId);

  /// Cambia de ejercicio solo cuando el nuevo ya llegó. Si falla, queda el resultado anterior.
  Future<void> _siguiente() async {
    final nuevo = await _pedir();
    if (!mounted) return;
    setState(() {
      _ejercicio = Future.value(nuevo);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.isla.nombre)),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FichasDeSaldo(widget.sesion),
            // Las medallas son de la ruta propia, no de los cursos.
            if (widget.cursoId == null) ...[
              const SizedBox(height: 14),
              CaminoALaMedalla(_resueltos),
            ],
            const SizedBox(height: 20),
            Carga(
              pedido: _ejercicio,
              espera: tr('Aristóteles busca un ejercicio para ti…'),
              reintentar: () => setState(() {
                _ejercicio = _pedir();
              }),
              mostrar: (ejercicio) => ResolverEjercicio(
                widget.sesion,
                ejercicio,
                // Con otro ejercicio se empieza de cero: sin opciones probadas ni pistas.
                key: ValueKey(ejercicio['id']),
                seguir: tr('Otro ejercicio'),
                alSeguir: _siguiente,
                alResolver: () => setState(() => _resueltos++),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
