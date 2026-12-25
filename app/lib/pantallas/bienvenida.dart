import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../widgets/escena_barco.dart';
import 'configuracion.dart';
import 'grado.dart';
import 'ingreso.dart';
import 'registro.dart';
import 'registro_de_tutor.dart';

class PantallaDeBienvenida extends StatelessWidget {
  const PantallaDeBienvenida(this.sesion, {super.key});

  final Sesion sesion;

  @override
  Widget build(BuildContext context) {
    void abrir(Widget pantalla) =>
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => pantalla));

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Aristóteles y el Mundo Algebraico',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: 20),
              const EscenaBarco(),
              const SizedBox(height: 20),
              Text(tr('Cada isla guarda un misterio. ¿Me ayudas a resolverlo?')),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => abrir(
                  Builder(
                    builder: (context) => PantallaDeGrado(
                      sesion,
                      alElegir: (grado) => Navigator.push(
                        context,
                        MaterialPageRoute<void>(builder: (_) => PantallaDeRegistro(sesion, grado)),
                      ),
                    ),
                  ),
                ),
                child: Text(tr('Empezar')),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => abrir(PantallaDeIngreso(sesion)),
                child: Text(tr('Ya tengo cuenta')),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () => abrir(PantallaDeRegistroDeTutor(sesion)),
                icon: const Icon(Icons.school_outlined),
                label: Text(tr('Soy docente o familiar')),
              ),
              TextButton.icon(
                onPressed: () => abrirConfiguracion(context, sesion),
                icon: const Icon(Icons.settings_outlined),
                label: Text(tr('Configuración')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
