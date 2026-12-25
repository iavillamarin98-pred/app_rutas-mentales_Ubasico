import 'package:material_ui/material_ui.dart';

import '../servicios/ajustes.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/tarjeta.dart';

void abrirConfiguracion(BuildContext context, Sesion sesion) => Navigator.push(
  context,
  MaterialPageRoute<void>(builder: (_) => PantallaDeConfiguracion(sesion)),
);

/// Elegir cómo ver y usar la app. Cada cambio se ve y se guarda al momento.
class PantallaDeConfiguracion extends StatelessWidget {
  const PantallaDeConfiguracion(this.sesion, {super.key});

  final Sesion sesion;

  void _cambiar(String llave, Object valor) {
    sesion.ajustes.cambiar(llave, valor);
    sesion.enviarAjustes();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: ListenableBuilder(
          listenable: sesion.ajustes,
          builder: (context, _) => _contenido(context, sesion.ajustes),
        ),
      ),
    ),
  );

  Widget _contenido(BuildContext context, Ajustes ajustes) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        header: true,
        child: Text(tr('Configuración'), style: Theme.of(context).textTheme.headlineMedium),
      ),
      const SizedBox(height: 8),
      Text(tr('Elige cómo quieres ver y usar la app.')),
      const SizedBox(height: 20),
      _Seccion(Icons.translate, tr('Idioma'), [
        _Lista(
          nombre: tr('Idioma de la app'),
          valor: ajustes.idioma,
          opciones: {for (final idioma in Idioma.values) idioma: idioma.nombre},
          alCambiar: (valor) => _cambiar('idioma', valor),
        ),
      ]),
      _Seccion(Icons.palette_outlined, tr('Apariencia'), [
        _Lista(
          nombre: tr('Tema'),
          valor: ajustes.tema,
          opciones: {
            Tema.claro: tr('Claro'),
            Tema.oscuro: tr('Oscuro'),
            Tema.celular: tr('Igual que el celular'),
          },
          alCambiar: (valor) => _cambiar('tema', valor),
        ),
        _Lista(
          nombre: tr('Modo daltónico'),
          valor: ajustes.daltonismo,
          opciones: {
            Daltonismo.ninguno: tr('Ninguno'),
            Daltonismo.rojoVerde: tr('Confundo rojo y verde'),
            Daltonismo.azulAmarillo: tr('Confundo azul y amarillo'),
          },
          alCambiar: (valor) => _cambiar('daltonismo', valor),
        ),
        _Interruptor(
          nombre: tr('Alto contraste'),
          valor: ajustes.contraste,
          alCambiar: (valor) => _cambiar('alto_contraste', valor),
        ),
        _Interruptor(
          nombre: tr('Reducir movimiento'),
          valor: ajustes.menosMovimiento,
          alCambiar: (valor) => _cambiar('reducir_movimiento', valor),
        ),
      ]),
      _Seccion(Icons.text_fields, tr('Lectura'), [
        _Lista(
          nombre: tr('Tamaño de letra'),
          valor: ajustes.tamano,
          opciones: {
            Tamano.normal: tr('Normal'),
            Tamano.grande: tr('Grande'),
            Tamano.muyGrande: tr('Muy grande'),
          },
          alCambiar: (valor) => _cambiar('tamano_letra', valor),
        ),
        // El modo dislexia siempre usa Lexend.
        if (!ajustes.dislexia)
          _Lista(
            nombre: tr('Estilo de letra'),
            valor: ajustes.letra,
            opciones: {
              Letra.lexend: tr('Lexend, fácil de leer'),
              Letra.celular: tr('La letra del celular'),
            },
            alCambiar: (valor) => _cambiar('letra', valor),
          ),
        _Interruptor(
          nombre: tr('Modo dislexia'),
          detalle: tr('Más espacio entre letras y líneas.'),
          valor: ajustes.dislexia,
          alCambiar: (valor) => _cambiar('modo_dislexia', valor),
        ),
        _Lista(
          nombre: tr('Escuchar los textos'),
          valor: ajustes.lectura,
          opciones: {
            Lectura.normal: tr('Voz normal'),
            Lectura.lenta: tr('Voz lenta'),
            Lectura.apagada: tr('Sin botones de voz'),
          },
          alCambiar: (valor) => _cambiar('voz', valor),
        ),
      ]),
      _Seccion(Icons.timer_off_outlined, tr('Ejercicios'), [
        _Interruptor(
          nombre: tr('Modo sin tiempo'),
          detalle: tr('La app no mide cuánto tardas.'),
          valor: ajustes.sinTiempo,
          alCambiar: (valor) => _cambiar('sin_tiempo', valor),
        ),
      ]),
      OutlinedButton(
        onPressed: () {
          ajustes.restablecer();
          sesion.enviarAjustes();
        },
        child: Text(tr('Volver a lo normal')),
      ),
    ],
  );
}

class _Seccion extends StatelessWidget {
  const _Seccion(this.icono, this.titulo, this.opciones);

  final IconData icono;
  final String titulo;
  final List<Widget> opciones;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icono, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(titulo, style: Theme.of(context).textTheme.titleLarge),
                ),
              ),
            ],
          ),
          for (final opcion in opciones) ...[const SizedBox(height: 16), opcion],
        ],
      ),
    ),
  );
}

/// Una lista desplegable con su nombre siempre visible encima.
class _Lista<T extends Object> extends StatelessWidget {
  const _Lista({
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

class _Interruptor extends StatelessWidget {
  const _Interruptor({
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
