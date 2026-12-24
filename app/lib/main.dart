import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'configuracion.dart';
import 'pantallas/bienvenida.dart';
import 'pantallas/inicio.dart';
import 'servicios/api.dart';
import 'servicios/sesion.dart';
import 'tema.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // La licencia de Lexend pide que viaje junto con la letra.
  LicenseRegistry.addLicense(() async* {
    final texto = await rootBundle.loadString('assets/fuentes/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Lexend'], texto);
  });
  final sesion = Sesion(Api(direccion: apiUrl), AlmacenSeguro());
  runApp(AppAristoteles(sesion));
  sesion.recuperar();
}

class AppAristoteles extends StatelessWidget {
  const AppAristoteles(this.sesion, {super.key});

  final Sesion sesion;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: sesion,
    // Al entrar o salir cambia la llave, y eso cierra las pantallas anteriores.
    builder: (context, _) => MaterialApp(
      key: ValueKey(sesion.estado),
      title: 'Aristóteles y el Mundo Algebraico',
      debugShowCheckedModeBanner: false,
      theme: crearTema(),
      home: switch (sesion.estado) {
        Estado.cargando => const _Cargando(),
        Estado.sinConexion => _SinConexion(sesion),
        Estado.fuera => PantallaDeBienvenida(sesion),
        Estado.dentro => PantallaDeInicio(sesion),
      },
    ),
  );
}

class _Cargando extends StatelessWidget {
  const _Cargando();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('Preparando el viaje…')));
}

class _SinConexion extends StatelessWidget {
  const _SinConexion(this.sesion);

  final Sesion sesion;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(24),
          children: [
            Text('No hay conexión', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 12),
            const Text('Tu progreso está guardado. Revisa tu internet y vuelve a probar.'),
            const SizedBox(height: 24),
            FilledButton(onPressed: sesion.recuperar, child: const Text('Volver a probar')),
          ],
        ),
      ),
    ),
  );
}
