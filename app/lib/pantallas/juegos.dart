import 'package:material_ui/material_ui.dart';

import '../servicios/api.dart';
import '../servicios/avance.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/aristoteles.dart';
import '../widgets/carga.dart';
import '../widgets/celebracion.dart';
import '../widgets/dracmas.dart';
import '../widgets/fichas.dart';
import '../widgets/formulario.dart';
import '../widgets/islas.dart';
import '../widgets/tarjeta.dart';
import 'laberinto.dart';
import 'memoria.dart';
import 'rompecabezas.dart';

/// Los juegos que la app sabe mostrar. El nombre de cada valor es el que usa el backend.
enum Juego {
  memoria('Memoria', 'Une cada operación con su resultado.'),
  rompecabezas('Rompecabezas', 'Resuelve y descubre el dibujo.'),
  laberinto('Laberinto', 'Elige el camino que vale lo mismo.');

  const Juego(this.nombre, this.frase);

  final String nombre;
  final String frase;

  List<Isla> islasDe(Avance avance) => [
    for (final isla in avance.abiertas)
      if (isla.juegos.contains(name)) isla,
  ];
}

/// Elegir con qué tema se juega. Solo salen las islas que tienen este juego.
class IslasConJuego extends StatelessWidget {
  const IslasConJuego(this.sesion, this.juego, this.islas, {super.key});

  final Sesion sesion;
  final Juego juego;
  final List<Isla> islas;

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
              child: Text(tr(juego.nombre), style: Theme.of(context).textTheme.headlineMedium),
            ),
            const SizedBox(height: 16),
            AristotelesDice(tr('Elige una isla para jugar.'), ajustes: sesion.ajustes),
            const SizedBox(height: 20),
            for (final isla in islas)
              TarjetaDeIsla(
                isla,
                alTocar: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => PantallaDeJuego(sesion, juego, isla)),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Pide una partida al backend y muestra su tablero.
class PantallaDeJuego extends StatefulWidget {
  const PantallaDeJuego(this.sesion, this.juego, this.isla, {super.key});

  final Sesion sesion;
  final Juego juego;
  final Isla isla;

  @override
  State<PantallaDeJuego> createState() => _PantallaDeJuegoState();
}

class _PantallaDeJuegoState extends State<PantallaDeJuego> {
  late Future<Map<String, dynamic>> _partida = _pedir();

  /// Solo en Memoria. Se recuerda de una partida a otra.
  bool _aLaVista = false;

  Future<Map<String, dynamic>> _pedir() =>
      widget.sesion.api.pedirJuego(widget.juego.name, widget.isla.tema);

  /// Cambia de partida solo cuando la nueva ya llegó.
  Future<void> _otra() async {
    final nueva = await _pedir();
    if (!mounted) return;
    setState(() {
      _partida = Future.value(nueva);
    });
  }

  Widget _tablero(Map<String, dynamic> partida) {
    final fin = FinDeJuego(widget.sesion, widget.juego, partida['id'] as int, alSeguir: _otra);
    // Con otra partida se empieza de cero.
    final clave = ValueKey(partida['id']);
    return switch (widget.juego) {
      Juego.memoria => TableroDeMemoria(
        widget.sesion,
        partida,
        key: clave,
        fin: fin,
        aLaVista: _aLaVista,
        alCambiarVista: (valor) => setState(() => _aLaVista = valor),
      ),
      Juego.rompecabezas => TableroDeRompecabezas(widget.sesion, partida, key: clave, fin: fin),
      Juego.laberinto => TableroDeLaberinto(widget.sesion, partida, key: clave, fin: fin),
    };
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
            const SizedBox(height: 20),
            Semantics(
              header: true,
              child: Text(
                tr(widget.juego.nombre),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: 8),
            Carga(
              pedido: _partida,
              espera: tr('Aristóteles prepara el juego…'),
              reintentar: () => setState(() {
                _partida = _pedir();
              }),
              mostrar: _tablero,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Aparece al terminar: celebra, pide el premio al backend y ofrece jugar otra vez.
class FinDeJuego extends StatefulWidget {
  const FinDeJuego(this.sesion, this.juego, this.partida, {super.key, required this.alSeguir});

  final Sesion sesion;
  final Juego juego;
  final int partida;
  final Future<void> Function() alSeguir;

  @override
  State<FinDeJuego> createState() => _FinDeJuegoState();
}

class _FinDeJuegoState extends State<FinDeJuego> {
  /// Dracmas ganados. 0 si hoy ya ganó los que se pueden ganar jugando.
  int _premio = 0;
  bool _guardada = false;
  bool _ocupada = false;
  String? _aviso;

  @override
  void initState() {
    super.initState();
    // Cuando ya se dibujó: antes no se puede poner nada encima de la pantalla.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      celebrar(context);
      Scrollable.ensureVisible(context, alignment: 1);
      _guardar();
    });
  }

  Future<void> _hacer(Future<void> Function() pedido) async {
    if (_ocupada) return;
    setState(() {
      _ocupada = true;
      _aviso = null;
    });
    try {
      await pedido();
    } on ErrorDeApi catch (error) {
      _aviso = error.mensaje;
    } finally {
      if (mounted) setState(() => _ocupada = false);
    }
  }

  Future<void> _guardar() => _hacer(() async {
    try {
      final resultado = await widget.sesion.terminarJuego(widget.juego.name, widget.partida);
      _premio = resultado['cambio_de_dracmas'] as int;
    } on ErrorDeApi catch (error) {
      if (error.codigo != 409) rethrow;
      // Se cortó internet después de guardarla: el premio ya estaba dado.
      await widget.sesion.refrescar();
    }
    _guardada = true;
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        liveRegion: true,
        child: Tarjeta(
          color: Colores.acierto,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('¡Muy bien! Terminaste el juego.'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (_premio != 0) ...[const SizedBox(height: 8), CambioDeDracmas(_premio)],
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      if (_aviso != null) ...[Aviso(_aviso!), const SizedBox(height: 16)],
      FilledButton(
        onPressed: _ocupada ? null : () => _guardada ? _hacer(widget.alSeguir) : _guardar(),
        child: Text(_guardada || _ocupada ? tr('Jugar otra vez') : tr('Volver a probar')),
      ),
      const SizedBox(height: 12),
      OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(tr('Volver'))),
    ],
  );
}

/// El botón de pistas de los juegos. Sin pistas, no aparece.
class BotonDePista extends StatelessWidget {
  const BotonDePista(this.quedan, {super.key, required this.alPedir});

  static const porPartida = 3;

  final int quedan;
  final VoidCallback alPedir;

  @override
  Widget build(BuildContext context) => quedan == 0
      ? const SizedBox.shrink()
      : OutlinedButton(
          onPressed: alPedir,
          child: Text(quedan == 1 ? tr('Pista (queda 1)') : tr('Pista (quedan {})', [quedan])),
        );
}
