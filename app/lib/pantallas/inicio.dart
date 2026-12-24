import 'package:material_ui/material_ui.dart';

import '../servicios/sesion.dart';
import '../tema.dart';

/// Pantalla provisional después de entrar. En la parte 2 será el mapa de islas.
class PantallaDeInicio extends StatelessWidget {
  const PantallaDeInicio(this.sesion, {super.key});

  final Sesion sesion;

  @override
  Widget build(BuildContext context) {
    final cuenta = sesion.cuenta;
    final esEstudiante = cuenta['tipo'] == 'estudiante';
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  '¡Hola, ${cuenta['usuario']}!',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: 20),
              if (esEstudiante) ...[
                _Dato(Icons.paid, 'Dracmas', '${cuenta['dracmas']}', Colores.amarillo),
                const SizedBox(height: 16),
                _Dato(Icons.local_fire_department, 'Racha', '${cuenta['racha']}', Colores.coral),
                const SizedBox(height: 20),
                const Text('Muy pronto verás aquí el mapa de las islas.'),
              ] else
                const Text('Muy pronto verás aquí el panel del tutor.'),
              const SizedBox(height: 24),
              OutlinedButton(onPressed: sesion.salir, child: const Text('Cerrar sesión')),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato(this.icono, this.nombre, this.valor, this.color);

  final IconData icono;
  final String nombre;
  final String valor;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colores.marino, width: 2),
      boxShadow: const [BoxShadow(color: Colores.marino, offset: Offset(0, 4))],
    ),
    child: MergeSemantics(
      child: Row(
        children: [
          Icon(icono, color: Colores.marino, size: 32),
          const SizedBox(width: 12),
          Expanded(child: Text(nombre, style: Theme.of(context).textTheme.titleLarge)),
          Text(valor, style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
    ),
  );
}
