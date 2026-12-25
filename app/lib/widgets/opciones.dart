import 'package:material_ui/material_ui.dart';

import '../tema.dart';

/// Una lista desplegable con su nombre siempre visible encima.
class Lista<T extends Object> extends StatelessWidget {
  const Lista({
    super.key,
    required this.nombre,
    required this.valor,
    required this.opciones,
    required this.alCambiar,
  });

  final String nombre;
  final T valor;
  final Map<T, String> opciones;
  final void Function(T valor) alCambiar;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(child: Text(nombre, style: Theme.of(context).textTheme.labelLarge)),
      const SizedBox(height: 8),
      Semantics(
        label: nombre,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colores.fondo,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colores.tinta, width: 2),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: valor,
              isExpanded: true,
              // Sin altura fija: así cabe la letra muy grande.
              itemHeight: null,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              borderRadius: BorderRadius.circular(14),
              dropdownColor: Colores.tarjeta,
              iconEnabledColor: Colores.tinta,
              style: Theme.of(context).textTheme.bodyLarge,
              items: [
                for (final MapEntry(:key, :value) in opciones.entries)
                  DropdownMenuItem(value: key, child: Text(value)),
              ],
              onChanged: (nuevo) {
                if (nuevo != null) alCambiar(nuevo);
              },
            ),
          ),
        ),
      ),
    ],
  );
}

/// Un ajuste que se prende o se apaga. Se puede tocar toda la fila.
class Interruptor extends StatelessWidget {
  const Interruptor({
    super.key,
    required this.nombre,
    required this.valor,
    required this.alCambiar,
    this.detalle,
  });

  final String nombre;
  final String? detalle;
  final bool valor;
  final void Function(bool valor) alCambiar;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: InkWell(
      onTap: () => alCambiar(!valor),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nombre, style: Theme.of(context).textTheme.labelLarge),
                if (detalle != null) Text(detalle!),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch(value: valor, onChanged: alCambiar),
        ],
      ),
    ),
  );
}
