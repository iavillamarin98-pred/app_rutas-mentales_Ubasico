import 'package:material_ui/material_ui.dart';

import '../tema.dart';
import 'tarjeta.dart';

/// Las cinco islas de 8.º, en el orden del mapa. El tema es el nombre que usa el backend.
enum Isla {
  enteros('enteros', 'Enteros', 'Colina de los signos', '±', Color(0xFFBFDCC3)),
  lenguaje(
    'lenguaje_algebraico',
    'Lenguaje algebraico',
    'Bahía de las letras',
    'x',
    Color(0xFFD9CCF3),
  ),
  terminos(
    'terminos_semejantes',
    'Términos semejantes',
    'Valle de las parejas',
    '2x',
    Color(0xFFF7DE9A),
  ),
  valores('valores', 'Valores', 'Mirador de los valores', '#', Color(0xFFF6C8B8)),
  balanza('balanza', 'Balanza', 'La balanza mágica', '=', Color(0xFFBBD8F0));

  const Isla(this.tema, this.nombre, this.lugar, this.simbolo, this.color);

  final String tema;
  final String nombre;
  final String lugar;
  final String simbolo;
  final Color color;
}

/// Una isla que se puede tocar. El avance es opcional.
class TarjetaDeIsla extends StatelessWidget {
  const TarjetaDeIsla(this.isla, {super.key, required this.alTocar, this.avance});

  final Isla isla;
  final VoidCallback alTocar;
  final String? avance;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Tarjeta(
      alTocar: alTocar,
      child: _Contenido(
        nombre: isla.nombre,
        detalle: avance == null ? isla.lugar : '${isla.lugar}\n$avance',
        simbolo: isla.simbolo,
        color: isla.color,
        icono: Icons.arrow_forward,
      ),
    ),
  );
}

/// Polinomios se ve en el mapa, pero queda para 9.º.
class IslaCerrada extends StatelessWidget {
  const IslaCerrada({super.key});

  @override
  Widget build(BuildContext context) => const Tarjeta(
    color: Color(0xFFEDE8DC),
    child: _Contenido(
      nombre: 'Polinomios',
      detalle: 'Se abre en 9.º',
      simbolo: 'x²',
      color: Color(0xFFDDD6C8),
      icono: Icons.lock,
    ),
  );
}

class _Contenido extends StatelessWidget {
  const _Contenido({
    required this.nombre,
    required this.detalle,
    required this.simbolo,
    required this.color,
    required this.icono,
  });

  final String nombre;
  final String detalle;
  final String simbolo;
  final Color color;
  final IconData icono;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: 60,
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colores.marino, width: 2),
            ),
            // El símbolo es un dibujo: no crece con la letra del celular.
            child: Text(
              simbolo,
              textScaler: TextScaler.noScaling,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nombre, style: Theme.of(context).textTheme.titleLarge),
              Text(detalle),
            ],
          ),
        ),
        Icon(icono),
      ],
    ),
  );
}
