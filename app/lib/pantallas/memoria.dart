import 'package:material_ui/material_ui.dart';

import '../servicios/api.dart';
import '../servicios/avance.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/aristoteles.dart';
import '../widgets/boton_de_voz.dart';
import '../widgets/carga.dart';
import '../widgets/celebracion.dart';
import '../widgets/dracmas.dart';
import '../widgets/fichas.dart';
import '../widgets/formulario.dart';
import '../widgets/islas.dart';
import '../widgets/tarjeta.dart';
import '../widgets/texto_con_x.dart';

/// Elegir con qué tema se juega. Solo salen las islas que tienen este juego.
class IslasConMemoria extends StatelessWidget {
  const IslasConMemoria(this.sesion, this.islas, {super.key});

  final Sesion sesion;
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
              child: Text(tr('Memoria'), style: Theme.of(context).textTheme.headlineMedium),
            ),
            const SizedBox(height: 16),
            AristotelesDice(tr('Elige una isla para jugar.'), ajustes: sesion.ajustes),
            const SizedBox(height: 20),
            for (final isla in islas)
              TarjetaDeIsla(
                isla,
                alTocar: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => PantallaDeMemoria(sesion, isla)),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Pide una partida al backend y la muestra.
class PantallaDeMemoria extends StatefulWidget {
  const PantallaDeMemoria(this.sesion, this.isla, {super.key});

  final Sesion sesion;
  final Isla isla;

  @override
  State<PantallaDeMemoria> createState() => _PantallaDeMemoriaState();
}

class _PantallaDeMemoriaState extends State<PantallaDeMemoria> {
  late Future<Map<String, dynamic>> _partida = _pedir();

  /// Se recuerda de una partida a otra.
  bool _aLaVista = false;

  Future<Map<String, dynamic>> _pedir() => widget.sesion.api.pedirMemoria(widget.isla.tema);

  /// Cambia de partida solo cuando la nueva ya llegó.
  Future<void> _otra() async {
    final nueva = await _pedir();
    if (!mounted) return;
    setState(() {
      _partida = Future.value(nueva);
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
            const SizedBox(height: 20),
            Semantics(
              header: true,
              child: Text(tr('Memoria'), style: Theme.of(context).textTheme.headlineMedium),
            ),
            const SizedBox(height: 8),
            Carga(
              pedido: _partida,
              espera: tr('Aristóteles prepara las cartas…'),
              reintentar: () => setState(() {
                _partida = _pedir();
              }),
              mostrar: (partida) => TableroDeMemoria(
                widget.sesion,
                partida,
                key: ValueKey(partida['id']),
                aLaVista: _aLaVista,
                alCambiarVista: (valor) => setState(() => _aLaVista = valor),
                alSeguir: _otra,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Las operaciones a la izquierda y los resultados a la derecha, tapados.
///
/// No hay reloj ni castigo: dos cartas que no son pareja quedan a la vista hasta que
/// la persona toca otra.
class TableroDeMemoria extends StatefulWidget {
  const TableroDeMemoria(
    this.sesion,
    this.partida, {
    super.key,
    required this.aLaVista,
    required this.alCambiarVista,
    required this.alSeguir,
  });

  final Sesion sesion;

  /// {id, parejas: [{pregunta, respuesta}]}. El backend ya comprobó cada pareja con SymPy.
  final Map<String, dynamic> partida;

  /// true = las cartas no se tapan: solo hay que unirlas, sin recordar dónde estaban.
  final bool aLaVista;
  final ValueChanged<bool> alCambiarVista;
  final Future<void> Function() alSeguir;

  @override
  State<TableroDeMemoria> createState() => _TableroDeMemoriaState();
}

class _TableroDeMemoriaState extends State<TableroDeMemoria> {
  static const _pistasPorPartida = 3;

  late final List<Map<String, dynamic>> _parejas = (widget.partida['parejas'] as List).cast();

  /// Qué pareja está en cada sitio de cada columna.
  late final List<int> _operaciones = _mezclar();
  late final List<int> _resultados = _mezclar();

  final Set<int> _encontradas = {};

  /// La pareja a la que pertenece la carta volteada de cada columna.
  int? _operacion;
  int? _resultado;

  /// El resultado que señala la pista.
  int? _senalado;
  int _pistas = _pistasPorPartida;

  /// Lo que respondió el backend al terminar.
  Map<String, dynamic>? _premio;
  bool _guardada = false;
  bool _ocupada = false;
  String? _aviso;

  List<int> _mezclar() => [for (var i = 0; i < _parejas.length; i++) i]..shuffle();

  bool get _terminada => _encontradas.length == _parejas.length;
  bool get _fallo => _operacion != null && _resultado != null;

  void _voltear(int pareja, {required bool esOperacion}) {
    setState(() {
      // Recién al tocar otra carta se tapan las dos que no eran pareja.
      if (_fallo) _operacion = _resultado = null;
      if (esOperacion) {
        _operacion = pareja;
        _senalado = null;
      } else {
        _resultado = pareja;
      }
      if (_operacion != null && _operacion == _resultado) {
        _encontradas.add(pareja);
        _operacion = _resultado = _senalado = null;
      }
    });
    if (_terminada) {
      celebrar(context);
      _guardar();
    }
  }

  /// Voltea una operación, si no hay ninguna, y señala dónde está su resultado.
  void _pedirPista() => setState(() {
    if (_fallo) _operacion = _resultado = null;
    _operacion ??= _operaciones.firstWhere((pareja) => !_encontradas.contains(pareja));
    _resultado = null;
    _senalado = _operacion;
    _pistas--;
  });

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
      _premio = await widget.sesion.terminarMemoria(widget.partida['id'] as int);
    } on ErrorDeApi catch (error) {
      if (error.codigo != 409) rethrow;
      // Se cortó internet después de guardarla: el premio ya estaba dado.
      await widget.sesion.refrescar();
    }
    _guardada = true;
  });

  @override
  Widget build(BuildContext context) {
    final instruccion = widget.aLaVista
        ? tr('Toca una operación y después su resultado.')
        : tr('Voltea una operación y busca su resultado.');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(instruccion)),
            const SizedBox(width: 12),
            BotonDeVoz(instruccion, ajustes: widget.sesion.ajustes),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _titulo(tr('Operación'))),
            const SizedBox(width: 12),
            Expanded(child: _titulo(tr('Resultado'))),
          ],
        ),
        const SizedBox(height: 8),
        for (var fila = 0; fila < _parejas.length; fila++)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            // Las dos cartas de una fila miden lo mismo.
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _carta(fila, esOperacion: true)),
                  const SizedBox(width: 12),
                  Expanded(child: _carta(fila, esOperacion: false)),
                ],
              ),
            ),
          ),
        _estado(),
        if (_aviso != null) ...[Aviso(_aviso!), const SizedBox(height: 16)],
        ..._botones(),
      ],
    );
  }

  Widget _titulo(String texto) =>
      Text(texto, textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelLarge);

  Widget _carta(int fila, {required bool esOperacion}) {
    final pareja = (esOperacion ? _operaciones : _resultados)[fila];
    final encontrada = _encontradas.contains(pareja);
    final elegida = pareja == (esOperacion ? _operacion : _resultado);
    final senalada = !esOperacion && pareja == _senalado;
    final visible = encontrada || elegida || widget.aLaVista;
    final texto = '${_parejas[pareja][esOperacion ? 'pregunta' : 'respuesta']}';
    final tapada = esOperacion
        ? tr('Operación {}, tapada', [fila + 1])
        : tr('Resultado {}, tapado', [fila + 1]);
    return Tarjeta(
      color: encontrada
          ? Colores.acierto
          : visible
          ? Colores.tarjeta
          : esOperacion
          ? Colores.lila
          : Colores.amarillo,
      elegida: elegida || senalada,
      alTocar: encontrada || (elegida && !_fallo)
          ? null
          : () => _voltear(pareja, esOperacion: esOperacion),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (visible)
              TextoConX(
                texto,
                alineacion: TextAlign.center,
                estilo: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
              )
            else
              Icon(
                Icons.diamond_outlined,
                size: 26,
                // Sobre el lila y el amarillo de cada tema.
                color: esOperacion ? Colores.tinta : Pinturas.marino,
                semanticLabel: tapada,
              ),
            // Un ícono acompaña siempre al color, para quien no lo distingue.
            if (encontrada) Icon(Icons.check_circle, size: 22, semanticLabel: tr('Encontrada')),
            if (senalada && !encontrada)
              Text(
                tr('Aquí'),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: visible ? Colores.tinta : Pinturas.marino,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _estado() {
    final total = _parejas.length;
    final premio = _premio?['cambio_de_dracmas'] as int? ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Semantics(
        liveRegion: true,
        child: _terminada
            ? Tarjeta(
                color: Colores.acierto,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('¡Muy bien! Encontraste todas las parejas.'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (premio != 0) ...[const SizedBox(height: 8), CambioDeDracmas(premio)],
                  ],
                ),
              )
            : _fallo
            ? Tarjeta(
                color: Colores.aviso,
                child: Text(tr('No son pareja. Míralas con calma y toca otra carta.')),
              )
            : Text(
                tr('Parejas encontradas: {} de {}', [_encontradas.length, total]),
                style: Theme.of(context).textTheme.labelLarge,
              ),
      ),
    );
  }

  List<Widget> _botones() {
    if (_terminada) {
      return [
        FilledButton(
          onPressed: _ocupada ? null : () => _guardada ? _hacer(widget.alSeguir) : _guardar(),
          child: Text(_guardada || _ocupada ? tr('Jugar otra vez') : tr('Volver a probar')),
        ),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(tr('Volver'))),
      ];
    }
    return [
      if (_pistas > 0) ...[
        OutlinedButton(
          onPressed: _pedirPista,
          child: Text(_pistas == 1 ? tr('Pista (queda 1)') : tr('Pista (quedan {})', [_pistas])),
        ),
        const SizedBox(height: 8),
      ],
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: widget.aLaVista,
        onChanged: widget.alCambiarVista,
        title: Text(tr('Jugar con las cartas a la vista')),
      ),
    ];
  }
}
