import 'package:material_ui/material_ui.dart';

import '../servicios/api.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/aristoteles.dart';
import '../widgets/articulos.dart';
import '../widgets/carga.dart';
import '../widgets/dibujo_companero.dart';
import '../widgets/dracmas.dart';
import '../widgets/formulario.dart';
import '../widgets/tarjeta.dart';

/// Ver los artículos, comprarlos con dracmas y ponérselos.
class Tienda extends StatefulWidget {
  const Tienda(this.sesion, {super.key});

  final Sesion sesion;

  @override
  State<Tienda> createState() => _TiendaState();
}

class _TiendaState extends State<Tienda> {
  late Future<List<dynamic>> _articulos = widget.sesion.api.verTienda();
  bool _ocupada = false;

  /// El aviso sale en la tarjeta del artículo que se tocó.
  String? _aviso;
  String? _conAviso;

  void _recargar() => setState(() {
    _articulos = widget.sesion.api.verTienda();
  });

  Future<void> _hacer(String id, Future<void> Function() pedido) async {
    if (_ocupada) return;
    setState(() {
      _ocupada = true;
      _aviso = null;
      _conAviso = id;
    });
    try {
      await pedido();
    } on ErrorDeApi catch (error) {
      _aviso = error.mensaje;
      // La tienda cambió: por ejemplo, ya lo había comprado y se cortó internet.
      if (error.codigo == 409 && mounted) _recargar();
    } finally {
      if (mounted) setState(() => _ocupada = false);
    }
  }

  Future<void> _comprar(Map<String, dynamic> articulo) async {
    final acepta = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('¿Comprar {}?', [articulo['nombre']])),
        content: Text(tr('Cuesta {}.', [dracmas(articulo['precio'] as int)])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Sí'))),
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('No'))),
        ],
      ),
    );
    if (acepta != true || !mounted) return;
    await _hacer(articulo['id'] as String, () async {
      await widget.sesion.comprar(articulo['id'] as String);
      articulo['es_mio'] = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final letras = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(tr('Tienda'), style: letras.headlineMedium)),
        const SizedBox(height: 20),
        Carga(
          pedido: _articulos,
          reintentar: _recargar,
          mostrar: (articulos) => ListenableBuilder(
            listenable: widget.sesion,
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AristotelesDice(
                  widget.sesion.reto == null
                      ? tr('Usa tus dracmas para equipar tu viaje.')
                      : tr('Primero resuelve tu reto de dracmas. Después podrás comprar.'),
                ),
                for (final tipo in TipoDeArticulo.values) ..._seccion(tipo, articulos),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _seccion(TipoDeArticulo tipo, List<dynamic> articulos) {
    // Si el backend agrega algo que esta versión no sabe dibujar, no se muestra.
    final deEsteTipo = [
      for (final fila in articulos)
        if (Articulo.deId(fila['id'])?.tipo == tipo) fila as Map<String, dynamic>,
    ];
    if (deEsteTipo.isEmpty) return const [];
    return [
      const SizedBox(height: 24),
      Semantics(
        header: true,
        child: Text(tr(tipo.nombre), style: Theme.of(context).textTheme.titleLarge),
      ),
      const SizedBox(height: 12),
      for (final fila in deEsteTipo) ...[_tarjeta(fila), const SizedBox(height: 16)],
    ];
  }

  Widget _tarjeta(Map<String, dynamic> fila) {
    final letras = Theme.of(context).textTheme;
    final sesion = widget.sesion;
    final id = fila['id'] as String;
    final articulo = Articulo.deId(id)!;
    final esMio = fila['es_mio'] == true;
    final puesto = Articulo.puesto(sesion.cuenta, articulo.tipo) == articulo;
    final precio = fila['precio'] as int;
    final faltan = precio - (sesion.cuenta['dracmas'] as int);
    // Con un reto abierto no se habla del saldo: es la respuesta.
    final hayReto = sesion.reto != null;
    return Tarjeta(
      color: puesto ? Colores.lila : Colores.tarjeta,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DibujoArticulo(
                articulo,
                companero: Personaje.deCuenta(sesion.cuenta) ?? Companero.sofia,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${fila['nombre']}', style: letras.titleLarge),
                    Text(
                      puesto
                          ? tr('Lo estás usando')
                          : esMio
                          ? tr('Ya es tuyo')
                          : dracmas(precio),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_aviso != null && _conAviso == id) ...[Aviso(_aviso!), const SizedBox(height: 12)],
          if (esMio)
            OutlinedButton(
              onPressed: _ocupada
                  ? null
                  : () => _hacer(id, () => sesion.usar(articulo.tipo.name, puesto ? null : id)),
              child: Text(puesto ? tr('Dejar de usar') : tr('Usar')),
            )
          else if (!hayReto && faltan > 0)
            Text(tr('Te faltan {}.', [dracmas(faltan)]), style: letras.labelLarge)
          else
            FilledButton(
              onPressed: _ocupada || hayReto ? null : () => _comprar(fila),
              child: Text(tr('Comprar')),
            ),
        ],
      ),
    );
  }
}
