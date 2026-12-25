import 'package:material_ui/material_ui.dart';

import '../servicios/ajustes.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../widgets/opciones.dart';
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
        Lista(
          nombre: tr('Idioma de la app'),
          valor: ajustes.idioma,
          opciones: {for (final idioma in Idioma.values) idioma: idioma.nombre},
          alCambiar: (valor) => _cambiar('idioma', valor),
        ),
      ]),
      _Seccion(Icons.palette_outlined, tr('Apariencia'), [
        Lista(
          nombre: tr('Tema'),
          valor: ajustes.tema,
          opciones: {
            Tema.claro: tr('Claro'),
            Tema.oscuro: tr('Oscuro'),
            Tema.celular: tr('Igual que el celular'),
          },
          alCambiar: (valor) => _cambiar('tema', valor),
        ),
        Lista(
          nombre: tr('Modo daltónico'),
          valor: ajustes.daltonismo,
          opciones: {
            Daltonismo.ninguno: tr('Ninguno'),
            Daltonismo.rojoVerde: tr('Confundo rojo y verde'),
            Daltonismo.azulAmarillo: tr('Confundo azul y amarillo'),
          },
          alCambiar: (valor) => _cambiar('daltonismo', valor),
        ),
        Interruptor(
          nombre: tr('Alto contraste'),
          valor: ajustes.contraste,
          alCambiar: (valor) => _cambiar('alto_contraste', valor),
        ),
        Interruptor(
          nombre: tr('Reducir movimiento'),
          valor: ajustes.menosMovimiento,
          alCambiar: (valor) => _cambiar('reducir_movimiento', valor),
        ),
      ]),
      _Seccion(Icons.text_fields, tr('Lectura'), [
        Lista(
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
          Lista(
            nombre: tr('Estilo de letra'),
            valor: ajustes.letra,
            opciones: {
              Letra.lexend: tr('Lexend, fácil de leer'),
              Letra.celular: tr('La letra del celular'),
            },
            alCambiar: (valor) => _cambiar('letra', valor),
          ),
        Interruptor(
          nombre: tr('Modo dislexia'),
          detalle: tr('Más espacio entre letras y líneas.'),
          valor: ajustes.dislexia,
          alCambiar: (valor) => _cambiar('modo_dislexia', valor),
        ),
        Lista(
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
        Interruptor(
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
