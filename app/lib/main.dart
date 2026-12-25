import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'configuracion.dart';
import 'pantallas/bienvenida.dart';
import 'pantallas/inicio.dart';
import 'servicios/ajustes.dart';
import 'servicios/api.dart';
import 'servicios/idioma.dart';
import 'servicios/sesion.dart';
import 'tema.dart';
import 'widgets/escena_barco.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // La licencia de Lexend pide que viaje junto con la letra.
  LicenseRegistry.addLicense(() async* {
    final texto = await rootBundle.loadString('assets/fuentes/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Lexend'], texto);
  });
  final sesion = Sesion(Api(direccion: apiUrl), AlmacenSeguro());
  // Antes de dibujar, para que la app abra ya con su tema y su idioma.
  await sesion.leerAjustes();
  runApp(AppAristoteles(sesion));
  await sesion.recuperar();
}

class AppAristoteles extends StatefulWidget {
  const AppAristoteles(this.sesion, {super.key});

  final Sesion sesion;

  @override
  State<AppAristoteles> createState() => _AppAristotelesState();
}

class _AppAristotelesState extends State<AppAristoteles> {
  Sesion get _sesion => widget.sesion;

  @override
  void initState() {
    super.initState();
    _sesion.ajustes.addListener(_repintar);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // El celular pasó de claro a oscuro, o al revés.
    MediaQuery.platformBrightnessOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _repintar());
  }

  @override
  void dispose() {
    _sesion.ajustes.removeListener(_repintar);
    super.dispose();
  }

  /// Vuelve a dibujar todas las pantallas abiertas con los colores y el idioma nuevos,
  /// sin cerrarlas ni borrar lo que la persona escribió.
  void _repintar() {
    if (!mounted) return;
    void marcar(Element parte) {
      parte.markNeedsBuild();
      parte.visitChildren(marcar);
    }

    marcar(context as Element);
  }

  @override
  Widget build(BuildContext context) {
    final ajustes = _sesion.ajustes;
    final celularOscuro = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    return ListenableBuilder(
      listenable: _sesion,
      // Al entrar o salir cambia la llave, y eso cierra las pantallas anteriores.
      builder: (context, _) => MaterialApp(
        key: ValueKey(_sesion.estado),
        title: 'Aristóteles y el Mundo Algebraico',
        debugShowCheckedModeBanner: false,
        theme: crearTema(ajustes, celularOscuro),
        themeAnimationDuration: Duration.zero,
        locale: Locale(ajustes.idioma.name),
        supportedLocales: [for (final idioma in Idioma.values) Locale(idioma.name)],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, pantalla) => _conAjustes(context, ajustes, pantalla!),
        home: switch (_sesion.estado) {
          Estado.cargando => const _Cargando(),
          Estado.sinConexion => _SinConexion(_sesion),
          Estado.fuera => PantallaDeBienvenida(_sesion),
          Estado.dentro => PantallaDeInicio(_sesion),
        },
      ),
    );
  }

  Widget _conAjustes(BuildContext context, Ajustes ajustes, Widget pantalla) {
    final celular = MediaQuery.of(context);
    // Se suma a la letra grande del celular, sin pasar del doble.
    final delCelular = celular.textScaler.scale(100) / 100;
    final veces = max(delCelular, min(delCelular * ajustes.tamano.veces, 2.0));
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: oscuro ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: MediaQuery(
        data: celular.copyWith(
          textScaler: TextScaler.linear(veces),
          disableAnimations: celular.disableAnimations || ajustes.menosMovimiento,
        ),
        child: pantalla,
      ),
    );
  }
}

class _Cargando extends StatelessWidget {
  const _Cargando();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                'Aristóteles y el Mundo Algebraico',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 20),
              const EscenaBarco(),
              const SizedBox(height: 20),
              Text(tr('Preparando el viaje…'), textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    ),
  );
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
            Text(tr('No hay conexión'), style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 12),
            Text(tr('Tu progreso está guardado. Revisa tu internet y vuelve a probar.')),
            const SizedBox(height: 24),
            FilledButton(onPressed: sesion.recuperar, child: Text(tr('Volver a probar'))),
          ],
        ),
      ),
    ),
  );
}
