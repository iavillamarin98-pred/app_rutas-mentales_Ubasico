import 'package:material_ui/material_ui.dart';

import '../servicios/avance.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/aristoteles.dart';
import '../widgets/carga.dart';
import '../widgets/fichas.dart';
import 'chat.dart';
import 'ejercicio.dart';
import 'mapa.dart';
import 'perfil.dart';
import 'practica.dart';
import 'tienda.dart';

/// El menú de abajo y la parte de la app que está abierta.
class PantallaDelMenu extends StatefulWidget {
  const PantallaDelMenu(this.sesion, {super.key});

  final Sesion sesion;

  @override
  State<PantallaDelMenu> createState() => _PantallaDelMenuState();
}

class _PantallaDelMenuState extends State<PantallaDelMenu> {
  int _abierta = 0;

  // Mapa, Práctica y Perfil usan los mismos datos: se piden una sola vez.
  late Future<Avance> _avance = _pedir();

  Future<Avance> _pedir() async => Avance(await widget.sesion.api.miAvance());

  void _recargar() => setState(() {
    _avance = _pedir();
  });

  /// Abre una pantalla. Al volver, se ve lo que acaba de resolver.
  Future<void> _abrir(Widget pantalla) async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => pantalla));
    if (mounted) _recargar();
  }

  void _abrirIsla(Isla isla) => _abrir(PantallaDeEjercicio(widget.sesion, isla));

  Widget _conAvance(Widget Function(Avance avance) mostrar) =>
      Carga(pedido: _avance, reintentar: _recargar, mostrar: mostrar);

  @override
  Widget build(BuildContext context) => PopScope(
    // El botón "atrás" del celular vuelve primero al mapa.
    canPop: _abierta == 0,
    onPopInvokedWithResult: (salio, _) {
      if (!salio) setState(() => _abierta = 0);
    },
    child: Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          // Cada parte empieza arriba, no donde quedó la anterior.
          key: ValueKey(_abierta),
          // Abajo queda sitio para que el botón del chat no tape nada.
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 104),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FichasDeSaldo(widget.sesion),
              const SizedBox(height: 20),
              switch (_abierta) {
                0 => Mapa(widget.sesion, conAvance: _conAvance, alAbrirIsla: _abrirIsla),
                1 => Practica(
                  widget.sesion,
                  conAvance: _conAvance,
                  alAbrirIsla: _abrirIsla,
                  alAbrir: _abrir,
                ),
                2 => Tienda(widget.sesion),
                _ => Perfil(widget.sesion, conAvance: _conAvance, alAbrir: _abrir),
              },
            ],
          ),
        ),
      ),
      floatingActionButton: SizedBox.square(
        dimension: 72,
        child: FloatingActionButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => PantallaDeChat(widget.sesion)),
          ),
          tooltip: tr('Preguntar a Aristóteles'),
          backgroundColor: Colores.lila,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: Colores.tinta, width: 2),
          ),
          child: const DibujoAristoteles(tamano: 56),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Colores.tinta, width: 2)),
        ),
        child: NavigationBar(
          selectedIndex: _abierta,
          onDestinationSelected: (parte) => setState(() => _abierta = parte),
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.map_outlined),
              selectedIcon: Icon(Icons.map),
              label: tr('Mapa'),
            ),
            NavigationDestination(
              icon: Icon(Icons.edit_outlined),
              selectedIcon: Icon(Icons.edit),
              label: tr('Práctica'),
            ),
            NavigationDestination(
              icon: Icon(Icons.shopping_bag_outlined),
              selectedIcon: Icon(Icons.shopping_bag),
              label: tr('Tienda'),
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: tr('Perfil'),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Muestra algo que necesita el avance, con su espera y su aviso de error.
typedef ConAvance = Widget Function(Widget Function(Avance avance) mostrar);
