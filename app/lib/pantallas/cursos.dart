import 'package:material_ui/material_ui.dart';

import '../servicios/api.dart';
import '../servicios/avance.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../widgets/carga.dart';
import '../widgets/formulario.dart';
import '../widgets/islas.dart';
import '../widgets/tarjeta.dart';
import 'ejercicio.dart';

/// Los cursos del estudiante y el botón para entrar a otro.
class PantallaDeCursos extends StatefulWidget {
  const PantallaDeCursos(this.sesion, {super.key});

  final Sesion sesion;

  @override
  State<PantallaDeCursos> createState() => _PantallaDeCursosState();
}

class _PantallaDeCursosState extends State<PantallaDeCursos> {
  late Future<List<dynamic>> _cursos = widget.sesion.api.misCursos();
  String? _aviso;

  void _recargar() => setState(() {
    _cursos = widget.sesion.api.misCursos();
  });

  Future<void> _escribirCodigo() async {
    final seUnio = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PantallaDeCodigoDeCurso(widget.sesion)),
    );
    if (seUnio == true && mounted) _recargar();
  }

  Future<void> _salir(Map<String, dynamic> curso) async {
    final confirma = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('¿Salir de {}?', [curso['curso']])),
        content: Text(tr('No pierdes tu progreso. En ese curso ya no te verán.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Salir'))),
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Quedarme'))),
        ],
      ),
    );
    if (confirma != true || !mounted) return;
    setState(() => _aviso = null);
    try {
      await widget.sesion.api.salirDeCurso(curso['id'] as int);
      if (mounted) _recargar();
    } on ErrorDeApi catch (error) {
      if (mounted) setState(() => _aviso = error.mensaje);
    }
  }

  @override
  Widget build(BuildContext context) {
    final letras = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(header: true, child: Text(tr('Mis cursos'), style: letras.headlineMedium)),
              const SizedBox(height: 16),
              Carga(
                pedido: _cursos,
                reintentar: _recargar,
                mostrar: (cursos) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (cursos.isEmpty)
                      Text(tr('No estás en un curso. Puedes practicar por tu cuenta.')),
                    for (final curso in cursos)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Tarjeta(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${curso['curso']}', style: letras.titleLarge),
                              Text(
                                curso['tipo'] == 'abierto'
                                    ? tr('Curso abierto')
                                    : tr('Con tu tutor'),
                              ),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (_) => PantallaDeTemasDelCurso(
                                      widget.sesion,
                                      curso as Map<String, dynamic>,
                                    ),
                                  ),
                                ),
                                child: Text(tr('Practicar')),
                              ),
                              TextButton(
                                onPressed: () => _salir(curso as Map<String, dynamic>),
                                child: Text(tr('Salir del curso')),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_aviso != null) ...[Aviso(_aviso!), const SizedBox(height: 16)],
              FilledButton(onPressed: _escribirCodigo, child: Text(tr('Tengo un código'))),
            ],
          ),
        ),
      ),
    );
  }
}

/// Elegir la isla para practicar con los ejercicios de un curso.
class PantallaDeTemasDelCurso extends StatefulWidget {
  const PantallaDeTemasDelCurso(this.sesion, this.curso, {super.key});

  final Sesion sesion;
  final Map<String, dynamic> curso;

  @override
  State<PantallaDeTemasDelCurso> createState() => _PantallaDeTemasDelCursoState();
}

class _PantallaDeTemasDelCursoState extends State<PantallaDeTemasDelCurso> {
  late Future<List<dynamic>> _avance = widget.sesion.api.miAvance();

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
              child: Text(
                '${widget.curso['curso']}',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: 8),
            Text(tr('Elige una isla para practicar en este curso.')),
            const SizedBox(height: 16),
            Carga(
              pedido: _avance,
              reintentar: () => setState(() {
                _avance = widget.sesion.api.miAvance();
              }),
              mostrar: (filas) => Column(
                children: [
                  for (final isla in Avance(filas).abiertas)
                    TarjetaDeIsla(
                      isla,
                      alTocar: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => PantallaDeEjercicio(
                            widget.sesion,
                            isla,
                            cursoId: widget.curso['id'] as int,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Paso 1: escribir el código que dio el tutor.
class PantallaDeCodigoDeCurso extends StatefulWidget {
  const PantallaDeCodigoDeCurso(this.sesion, {super.key});

  final Sesion sesion;

  @override
  State<PantallaDeCodigoDeCurso> createState() => _PantallaDeCodigoDeCursoState();
}

class _PantallaDeCodigoDeCursoState extends State<PantallaDeCodigoDeCurso> {
  final _codigo = TextEditingController();

  /// Acepta "abc-234" y "ABC 234", igual que el backend.
  static String _limpiar(String texto) => texto.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  Future<void> _buscar() async {
    final codigo = _limpiar(_codigo.text);
    final invitacion = await widget.sesion.api.verInvitacion(codigo);
    if (!mounted) return;
    final seUnio = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PantallaDePermiso(widget.sesion, codigo, invitacion)),
    );
    if (seUnio == true && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => PantallaDeFormulario(
    titulo: tr('Entra a un curso'),
    instruccion: tr('Escribe el código que te dio tu tutor.'),
    boton: tr('Buscar curso'),
    alEnviar: _buscar,
    campos: [
      Campo(
        nombre: tr('Código del curso'),
        control: _codigo,
        ayuda: tr('Tiene 6 letras y números.'),
        revisar: (texto) => RegExp(r'^[A-Z0-9]{6}$').hasMatch(_limpiar(texto))
            ? null
            : tr('El código tiene 6 letras y números.'),
      ),
    ],
  );
}

/// Paso 2: ver qué verá el tutor y decidir. Hasta aquí no se ha inscrito a nadie.
class PantallaDePermiso extends StatelessWidget {
  const PantallaDePermiso(this.sesion, this.codigo, this.invitacion, {super.key});

  final Sesion sesion;
  final String codigo;
  final Map<String, dynamic> invitacion;

  @override
  Widget build(BuildContext context) => PantallaDeFormulario(
    titulo: '${invitacion['curso']}',
    instruccion: tr('Si entras, tu tutor ({}) podrá ver:', [invitacion['rol_del_tutor']]),
    boton: tr('Acepto y entro'),
    alEnviar: () async {
      await sesion.api.unirseACurso(codigo);
      if (context.mounted) Navigator.pop(context, true);
    },
    extra: OutlinedButton(
      onPressed: () => Navigator.pop(context, false),
      child: Text(tr('No, gracias')),
    ),
    campos: [
      Tarjeta(
        child: Column(
          children: [
            for (final dato in invitacion['que_vera_el_tutor'] as List)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    const Icon(Icons.visibility),
                    const SizedBox(width: 12),
                    Expanded(child: Text('$dato')),
                  ],
                ),
              ),
          ],
        ),
      ),
      Text(tr('No verá tu correo ni tu contraseña. Puedes salir del curso cuando quieras.')),
    ],
  );
}
