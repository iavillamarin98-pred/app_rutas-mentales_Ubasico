import 'package:material_ui/material_ui.dart';

import '../pantallas/chat.dart';
import '../pantallas/reto.dart';
import '../servicios/api.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import 'aristoteles.dart';
import 'articulos.dart';
import 'boton_de_voz.dart';
import 'celebracion.dart';
import 'dibujo_companero.dart';
import 'dracmas.dart';
import 'formulario.dart';
import 'operacion.dart';
import 'tarjeta.dart';
import 'texto_con_x.dart';

/// Un ejercicio con sus opciones, pistas y resultado. Lo usan la práctica y las historias.
///
/// La app nunca sabe cuál es la opción correcta: solo el backend lo decide.
class ResolverEjercicio extends StatefulWidget {
  const ResolverEjercicio(
    this.sesion,
    this.ejercicio, {
    super.key,
    required this.seguir,
    required this.alSeguir,
    this.alResolver,
  });

  final Sesion sesion;
  final Map<String, dynamic> ejercicio;

  /// Texto y acción del botón que aparece al acertar.
  final String seguir;
  final Future<void> Function() alSeguir;

  /// Avisa apenas acierta.
  final VoidCallback? alResolver;

  @override
  State<ResolverEjercicio> createState() => _ResolverEjercicioState();
}

class _ResolverEjercicioState extends State<ResolverEjercicio> {
  // Si retoma un ejercicio, vuelve a ver las pistas que ya pidió.
  late final List<String> _pistas = [
    for (final pista in widget.ejercicio['pistas_vistas'] as List? ?? const []) '$pista',
  ];
  late int _pistasUsadas = widget.ejercicio['pistas_usadas'] as int;
  final Set<String> _probadas = {};
  String? _elegida;

  /// Lo que respondió el backend al último intento.
  Map<String, dynamic>? _resultado;

  /// El ejercicio ya está resuelto: se puede pasar al siguiente.
  bool _resuelto = false;
  bool _ocupada = false;
  String? _aviso;

  final _reloj = Stopwatch()..start();
  final _lugarDelResultado = GlobalKey();

  // Si la persona sale un momento de la app, ese tiempo no se cuenta.
  late final _vigia = AppLifecycleListener(onHide: _reloj.stop, onShow: _reloj.start);

  @override
  void initState() {
    super.initState();
    _vigia;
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

  Future<void> _responder() => _hacer(() async {
    final respuesta = _elegida!;
    final sinTiempo = widget.ejercicio['sin_tiempo'] == true || widget.sesion.ajustes.sinTiempo;
    try {
      final resultado = await widget.sesion.responder(
        widget.ejercicio['id'] as int,
        respuesta,
        // El backend acepta un día como máximo.
        segundos: sinTiempo ? null : _reloj.elapsed.inSeconds.clamp(0, 86400),
      );
      _resultado = resultado;
      _resuelto = resultado['correcto'] == true;
      if (_resuelto) {
        widget.alResolver?.call();
        if (mounted) celebrar(context);
      } else {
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
    final pista = await widget.sesion.api.pedirPista(widget.ejercicio['id'] as int);
    _pistasUsadas = pista['numero'] as int;
    _pistas.add('${pista['pista']}');
  });

  /// En pantallas pequeñas, baja hasta el resultado para que se vea.
  void _mostrarResultado() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final lugar = _lugarDelResultado.currentContext;
    if (lugar != null) Scrollable.ensureVisible(lugar, alignment: 0.3);
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: TextoConX(
                '${widget.ejercicio['enunciado']}',
                estilo: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, height: 1.35),
              ),
            ),
          ),
          const SizedBox(width: 12),
          BotonDeVoz(
            '${widget.ejercicio['enunciado']} '
            '${tr('Opciones: {}.', [(widget.ejercicio['opciones'] as List).join('; ')])}',
            ajustes: widget.sesion.ajustes,
          ),
        ],
      ),
      const SizedBox(height: 20),
      if (widget.ejercicio['dibujo'] case final Map<String, dynamic> dibujo) ...[
        Operacion(dibujo),
        const SizedBox(height: 20),
      ],
      for (final opcion in widget.ejercicio['opciones'] as List) _opcion('$opcion'),
      for (final pista in _pistas)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: AristotelesDice(pista, ajustes: widget.sesion.ajustes),
        ),
      if (_resultado != null || _resuelto)
        Padding(
          key: _lugarDelResultado,
          padding: const EdgeInsets.only(bottom: 16),
          child: _Resultado(_resultado, widget.sesion.cuenta),
        ),
      if (_aviso != null) ...[Aviso(_aviso!), const SizedBox(height: 16)],
      ..._botones(),
    ],
  );

  Widget _opcion(String opcion) {
    final probada = _probadas.contains(opcion);
    final elegida = _elegida == opcion;
    final acertada = elegida && _resuelto;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Tarjeta(
        color: acertada
            ? Colores.acierto
            : probada
            ? Colores.aviso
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
              Icon(Icons.replay, semanticLabel: tr('Ya la probaste'))
            else if (elegida)
              const Icon(Icons.check_circle, size: 28),
          ],
        ),
      ),
    );
  }

  List<Widget> _botones() {
    if (_resuelto) {
      return [
        ListenableBuilder(
          listenable: widget.sesion,
          builder: (context, _) => widget.sesion.reto == null
              ? FilledButton(
                  onPressed: _ocupada ? null : () => _hacer(widget.alSeguir),
                  child: Text(widget.seguir),
                )
              : FilledButton(
                  onPressed: () => abrirReto(context, widget.sesion),
                  child: Text(tr('Ir al reto')),
                ),
        ),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(tr('Volver'))),
      ];
    }
    final quedan = (widget.ejercicio['pistas_en_total'] as int) - _pistasUsadas;
    return [
      FilledButton(
        onPressed: _elegida == null || _ocupada ? null : _responder,
        child: Text(tr('Responder')),
      ),
      if (quedan > 0) ...[
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _ocupada ? null : _pedirPista,
          child: Text(quedan == 1 ? tr('Pista (queda 1)') : tr('Pista (quedan {})', [quedan])),
        ),
      ],
      const SizedBox(height: 12),
      TextButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) =>
                PantallaDeChat(widget.sesion, ejercicioId: widget.ejercicio['id'] as int),
          ),
        ),
        child: Text(tr('Preguntar a Aristóteles')),
      ),
    ];
  }
}

/// Qué pasó con la respuesta. Un error se explica con calma, sin rojo ni castigo.
class _Resultado extends StatelessWidget {
  const _Resultado(this.resultado, this.cuenta);

  /// null = la respuesta ya estaba guardada de antes.
  final Map<String, dynamic>? resultado;
  final Map<String, dynamic> cuenta;

  @override
  Widget build(BuildContext context) {
    final datos = resultado;
    if (datos == null) {
      return Tarjeta(color: Colores.acierto, child: Text(tr('Ya resolviste este ejercicio.')));
    }
    final correcto = datos['correcto'] == true;
    final cambio = datos['cambio_de_dracmas'] as int;
    final racha = datos['racha'] as int;
    final companero = Personaje.deCuenta(cuenta);
    return Semantics(
      liveRegion: true,
      child: Tarjeta(
        color: correcto ? Colores.acierto : Colores.aviso,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${datos['mensaje']}', style: Theme.of(context).textTheme.titleLarge),
                ),
                // Su compañero celebra con él.
                if (correcto && companero != null)
                  ConSalto(
                    child: DibujoCompanero(
                      companero,
                      tamano: 72,
                      accesorio: Articulo.puesto(cuenta, TipoDeArticulo.accesorio),
                    ),
                  ),
              ],
            ),
            if (datos['explicacion'] != null) ...[
              const SizedBox(height: 8),
              TextoConX('${datos['explicacion']}', estilo: Theme.of(context).textTheme.bodyLarge!),
            ],
            // Con las bolsas abiertas: así se ve por qué funciona.
            if (datos['dibujo'] case final Map<String, dynamic> dibujo) ...[
              const SizedBox(height: 12),
              Operacion(dibujo),
            ],
            if (cambio != 0) ...[const SizedBox(height: 8), CambioDeDracmas(cambio)],
            if (!correcto && cambio < 0) Text(tr('Si lo corriges, los recuperas.')),
            if (correcto && racha >= 3) ...[
              const SizedBox(height: 8),
              Text(tr('¡Llevas {} aciertos seguidos!', [racha])),
            ],
          ],
        ),
      ),
    );
  }
}
