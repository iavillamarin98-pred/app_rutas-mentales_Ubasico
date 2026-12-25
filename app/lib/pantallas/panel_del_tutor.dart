import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/carga.dart';
import '../widgets/formulario.dart';
import '../widgets/tarjeta.dart';
import 'configuracion.dart';
import 'curso_del_tutor.dart';
import 'registro_de_tutor.dart';

/// Lo primero que ve un tutor: sus cursos.
class PantallaDelTutor extends StatefulWidget {
  const PantallaDelTutor(this.sesion, {super.key});

  final Sesion sesion;

  @override
  State<PantallaDelTutor> createState() => _PantallaDelTutorState();
}

class _PantallaDelTutorState extends State<PantallaDelTutor> {
  late Future<List<dynamic>> _cursos = widget.sesion.api.cursosDelTutor();

  void _recargar() => setState(() {
    _cursos = widget.sesion.api.cursosDelTutor();
  });

  Future<void> _abrir(Map<String, dynamic> curso) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => PantallaDelCurso(widget.sesion, curso)),
    );
    // Al volver pudo cambiar el código o el número de estudiantes.
    if (mounted) _recargar();
  }

  Future<void> _crear() async {
    final curso = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => _PantallaDeCursoNuevo(widget.sesion)),
    );
    if (curso != null && mounted) await _abrir(curso);
  }

  @override
  Widget build(BuildContext context) {
    final letras = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(tr('Panel del tutor'), style: letras.headlineMedium),
              ),
              Text(rolesDeTutor[widget.sesion.cuenta['rol']] ?? ''),
              const SizedBox(height: 20),
              Carga(
                pedido: _cursos,
                reintentar: _recargar,
                mostrar: (cursos) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (cursos.isEmpty)
                      Tarjeta(
                        color: Colores.lila,
                        child: Text(
                          tr(
                            'Crea tu primer curso. Te daremos un código para invitar a tus estudiantes.',
                          ),
                        ),
                      ),
                    for (final curso in cursos)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Tarjeta(
                          alTocar: () => _abrir(curso as Map<String, dynamic>),
                          child: Row(
                            children: [
                              const Icon(Icons.groups_outlined, size: 36),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${curso['nombre']}', style: letras.titleLarge),
                                    Text(
                                      curso['estudiantes'] == 1
                                          ? tr('1 estudiante')
                                          : tr('{} estudiantes', [curso['estudiantes']]),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.arrow_forward),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _crear,
                icon: const Icon(Icons.add),
                label: Text(tr('Crear un curso')),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => abrirConfiguracion(context, widget.sesion),
                icon: const Icon(Icons.settings_outlined),
                label: Text(tr('Configuración')),
              ),
              const SizedBox(height: 12),
              TextButton(onPressed: widget.sesion.salir, child: Text(tr('Cerrar sesión'))),
            ],
          ),
        ),
      ),
    );
  }
}

class _PantallaDeCursoNuevo extends StatefulWidget {
  const _PantallaDeCursoNuevo(this.sesion);

  final Sesion sesion;

  @override
  State<_PantallaDeCursoNuevo> createState() => _PantallaDeCursoNuevoState();
}

class _PantallaDeCursoNuevoState extends State<_PantallaDeCursoNuevo> {
  final _nombre = TextEditingController();

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PantallaDeFormulario(
    titulo: tr('Curso nuevo'),
    instruccion: tr('Tus estudiantes verán este nombre antes de entrar.'),
    boton: tr('Crear curso'),
    alEnviar: () async {
      final curso = await widget.sesion.api.crearCurso(_nombre.text.trim());
      if (context.mounted) Navigator.pop(context, curso);
    },
    campos: [
      Campo(
        nombre: tr('Nombre del curso'),
        control: _nombre,
        ayuda: tr('Ejemplo: Matemática 8.º A'),
        revisar: (texto) => switch (texto.trim().length) {
          0 => tr('Escribe un nombre.'),
          > 60 => tr('Usa 60 letras o menos.'),
          _ => null,
        },
      ),
    ],
  );
}
