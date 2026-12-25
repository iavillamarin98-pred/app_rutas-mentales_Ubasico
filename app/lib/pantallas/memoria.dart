import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/boton_de_voz.dart';
import '../widgets/tarjeta.dart';
import '../widgets/texto_con_x.dart';
import 'juegos.dart';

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
    required this.fin,
  });

  final Sesion sesion;

  /// {id, parejas: [{pregunta, respuesta}]}. El backend ya comprobó cada pareja con SymPy.
  final Map<String, dynamic> partida;

  /// true = las cartas no se tapan: solo hay que unirlas, sin recordar dónde estaban.
  final bool aLaVista;
  final ValueChanged<bool> alCambiarVista;

  /// Lo que se muestra al terminar.
  final Widget fin;

  @override
  State<TableroDeMemoria> createState() => _TableroDeMemoriaState();
}

class _TableroDeMemoriaState extends State<TableroDeMemoria> {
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
  int _pistas = BotonDePista.porPartida;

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
  }

  /// Voltea una operación, si no hay ninguna, y señala dónde está su resultado.
  void _pedirPista() => setState(() {
    if (_fallo) _operacion = _resultado = null;
    _operacion ??= _operaciones.firstWhere((pareja) => !_encontradas.contains(pareja));
    _resultado = null;
    _senalado = _operacion;
    _pistas--;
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
        if (_terminada)
          widget.fin
        else ...[
          _estado(),
          const SizedBox(height: 16),
          BotonDePista(_pistas, alPedir: _pedirPista),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: widget.aLaVista,
            onChanged: widget.alCambiarVista,
            title: Text(tr('Jugar con las cartas a la vista')),
          ),
        ],
      ],
    );
  }

  Widget _titulo(String texto) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(texto, style: Theme.of(context).textTheme.labelLarge),
  );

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
              OperacionAngosta(
                texto,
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

  Widget _estado() => Semantics(
    liveRegion: true,
    child: _fallo
        ? Tarjeta(
            color: Colores.aviso,
            child: Text(tr('No son pareja. Míralas con calma y toca otra carta.')),
          )
        : Text(
            tr('Parejas encontradas: {} de {}', [_encontradas.length, _parejas.length]),
            style: Theme.of(context).textTheme.labelLarge,
          ),
  );
}
