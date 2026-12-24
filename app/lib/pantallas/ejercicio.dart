import 'package:material_ui/material_ui.dart';

import '../servicios/api.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/aristoteles.dart';
import '../widgets/dracmas.dart';
import '../widgets/fichas.dart';
import '../widgets/formulario.dart';
import '../widgets/islas.dart';
import '../widgets/tarjeta.dart';
import '../widgets/texto_con_x.dart';

/// Muestra un ejercicio, sus pistas y el resultado.
///
/// La app nunca sabe cuál es la opción correcta: solo el backend lo decide.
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
  Map<String, dynamic>? _ejercicio;
  final List<String> _pistas = [];
  final Set<String> _probadas = {};
  String? _elegida;

  /// Lo que respondió el backend al último intento.
  Map<String, dynamic>? _resultado;

  /// El ejercicio ya está resuelto: se puede pasar al siguiente.
  bool _resuelto = false;
  bool _ocupada = false;
  String? _aviso;

  final _reloj = Stopwatch();
  final _lugarDelResultado = GlobalKey();

  // Si la persona sale un momento de la app, ese tiempo no se cuenta.
  late final _vigia = AppLifecycleListener(onHide: _reloj.stop, onShow: _reloj.start);

  @override
  void initState() {
    super.initState();
    _vigia;
    _cargar();
  }

  @override
  void dispose() {
    _vigia.dispose();
    super.dispose();
  }

  /// Hace un pedido al backend. Evita los toques dobles y explica los errores.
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

  Future<void> _cargar() => _hacer(() async {
    final nuevo = await widget.sesion.api.pedirEjercicio(widget.isla.tema, cursoId: widget.cursoId);
    _ejercicio = nuevo;
    // Si retoma un ejercicio, vuelve a ver las pistas que ya pidió.
    _pistas
      ..clear()
      ..addAll([for (final pista in nuevo['pistas_vistas'] as List? ?? const []) '$pista']);
    _probadas.clear();
    _elegida = null;
    _resultado = null;
    _resuelto = false;
    _reloj
      ..reset()
      ..start();
  });

  Future<void> _responder() => _hacer(() async {
    final respuesta = _elegida!;
    final sinTiempo = _ejercicio!['sin_tiempo'] == true;
    try {
      final resultado = await widget.sesion.responder(
        _ejercicio!['id'] as int,
        respuesta,
        // El backend acepta un día como máximo.
        segundos: sinTiempo ? null : _reloj.elapsed.inSeconds.clamp(0, 86400),
      );
      _resultado = resultado;
      _resuelto = resultado['correcto'] == true;
      if (!_resuelto) {
        _probadas.add(respuesta);
        _elegida = null;
        _reloj.reset();
      }
    } on ErrorDeApi catch (error) {
      if (error.codigo != 409) rethrow;
      // Se cortó internet justo después de acertar: la respuesta sí se guardó.
      _resuelto = true;
      _resultado = null;
      await widget.sesion.refrescar();
    }
    _mostrarResultado();
  });

  Future<void> _pedirPista() => _hacer(() async {
    final pista = await widget.sesion.api.pedirPista(_ejercicio!['id'] as int);
    _ejercicio = {..._ejercicio!, 'pistas_usadas': pista['numero']};
    _pistas.add('${pista['pista']}');
  });

  /// En pantallas pequeñas, baja hasta el resultado para que se vea.
  void _mostrarResultado() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final lugar = _lugarDelResultado.currentContext;
    if (lugar != null) Scrollable.ensureVisible(lugar, alignment: 0.3);
  });

  @override
  Widget build(BuildContext context) {
    final ejercicio = _ejercicio;
    return Scaffold(
      appBar: AppBar(title: Text(widget.isla.nombre)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FichasDeSaldo(widget.sesion),
              const SizedBox(height: 20),
              if (ejercicio == null)
                ..._mientrasCarga()
              else ...[
                Semantics(
                  header: true,
                  child: TextoConX(
                    '${ejercicio['enunciado']}',
                    estilo: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                for (final opcion in ejercicio['opciones'] as List) _opcion('$opcion'),
                for (final pista in _pistas)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: AristotelesDice(pista),
                  ),
                if (_resultado != null || _resuelto)
                  Padding(
                    key: _lugarDelResultado,
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _Resultado(_resultado),
                  ),
                if (_aviso != null) ...[Aviso(_aviso!), const SizedBox(height: 16)],
                ..._botones(ejercicio),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _mientrasCarga() => [
    if (_aviso == null)
      const Text('Aristóteles busca un ejercicio para ti…')
    else ...[
      Aviso(_aviso!),
      const SizedBox(height: 16),
      FilledButton(onPressed: _ocupada ? null : _cargar, child: const Text('Volver a probar')),
    ],
  ];

  Widget _opcion(String opcion) {
    final probada = _probadas.contains(opcion);
    final elegida = _elegida == opcion;
    final acertada = elegida && _resuelto;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Tarjeta(
        color: acertada
            ? Colores.verde
            : probada
            ? Colores.coral
            : Colores.tarjeta,
        elegida: elegida,
        alTocar: probada || _resuelto || _ocupada ? null : () => setState(() => _elegida = opcion),
        child: Row(
          children: [
            Expanded(
              child: TextoConX(
                opcion,
                estilo: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
              ),
            ),
            // Un ícono acompaña siempre al color, para quien no lo distingue.
            if (probada)
              const Icon(Icons.replay, semanticLabel: 'Ya la probaste')
            else if (elegida)
              const Icon(Icons.check_circle, size: 28),
          ],
        ),
      ),
    );
  }

  List<Widget> _botones(Map<String, dynamic> ejercicio) {
    if (_resuelto) {
      return [
        FilledButton(onPressed: _ocupada ? null : _cargar, child: const Text('Otro ejercicio')),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Volver')),
      ];
    }
    final quedan = (ejercicio['pistas_en_total'] as int) - (ejercicio['pistas_usadas'] as int);
    return [
      FilledButton(
        onPressed: _elegida == null || _ocupada ? null : _responder,
        child: const Text('Responder'),
      ),
      if (quedan > 0) ...[
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _ocupada ? null : _pedirPista,
          child: Text(quedan == 1 ? 'Pista (queda 1)' : 'Pista (quedan $quedan)'),
        ),
      ],
    ];
  }
}

/// Qué pasó con la respuesta. Un error se explica con calma, sin rojo ni castigo.
class _Resultado extends StatelessWidget {
  const _Resultado(this.resultado);

  /// null = la respuesta ya estaba guardada de antes.
  final Map<String, dynamic>? resultado;

  @override
  Widget build(BuildContext context) {
    final datos = resultado;
    if (datos == null) {
      return const Tarjeta(color: Colores.verde, child: Text('Ya resolviste este ejercicio.'));
    }
    final correcto = datos['correcto'] == true;
    final cambio = datos['cambio_de_dracmas'] as int;
    final racha = datos['racha'] as int;
    return Semantics(
      liveRegion: true,
      child: Tarjeta(
        color: correcto ? Colores.verde : Colores.coral,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${datos['mensaje']}', style: Theme.of(context).textTheme.titleLarge),
            if (datos['explicacion'] != null) ...[
              const SizedBox(height: 8),
              TextoConX('${datos['explicacion']}', estilo: Theme.of(context).textTheme.bodyLarge!),
            ],
            if (cambio != 0) ...[const SizedBox(height: 8), CambioDeDracmas(cambio)],
            if (!correcto && cambio < 0) const Text('Si lo corriges, los recuperas.'),
            if (correcto && racha >= 3) ...[
              const SizedBox(height: 8),
              Text('¡Llevas $racha aciertos seguidos!'),
            ],
          ],
        ),
      ),
    );
  }
}
