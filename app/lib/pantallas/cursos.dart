import 'package:material_ui/material_ui.dart';

import '../servicios/api.dart';
import '../servicios/avance.dart';
import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../widgets/carga.dart';
import '../widgets/formulario.dart';
import '../widgets/islas.dart';
import '../widgets/tarjeta.dart';
import 'cursos_abiertos.dart';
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

  /// Abre una pantalla para entrar a un curso. Devuelve true si entró.
  Future<void> _buscarOtro(Widget pantalla) async {
    final seUnio = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => pantalla));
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
                              if (curso['tipo'] == 'abierto') ...[
                                const SizedBox(height: 12),
                                OutlinedButton(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute<void>(
                                      builder: (_) => PantallaDePosiciones(
                                        widget.sesion,
                                        curso as Map<String, dynamic>,
                                      ),
                                    ),
                                  ),
                                  child: Text(tr('Ver la tabla')),
                                ),
                              ],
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
              FilledButton(
                onPressed: () => _buscarOtro(PantallaDeCodigoDeCurso(widget.sesion)),
                child: Text(tr('Tengo un código')),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => _buscarOtro(PantallaDeCursosAbiertos(widget.sesion)),
                child: Text(tr('Ver cursos abiertos')),
              ),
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
  late Future<List<Isla>> _islas = _leer();

  /// En un curso con islas elegidas por el tutor, las que abrió, aunque sean de otro grado.
  /// En los demás, las del grado del estudiante que tiene el curso.
  Future<List<Isla>> _leer() async {
    final api = widget.sesion.api;
    // Se vuelve a pedir: el tutor pudo abrir otra isla hace un momento.
    final cursos = await api.misCursos();
    final curso = cursos.firstWhere(
      (curso) => curso['id'] == widget.curso['id'],
      orElse: () => widget.curso,
    );
    if (curso['islas'] case final List<dynamic> elegidas) return Avance(elegidas).islas;
    final temas = curso['temas'] as List?;
    return [
      for (final isla in Avance(await api.miAvance()).abiertas)
        if (temas == null || temas.contains(isla.tema)) isla,
    ];
  }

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
              pedido: _islas,
              reintentar: () => setState(() {
                _islas = _leer();
              }),
              mostrar: (islas) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (islas.isEmpty)
                    Text(
                      widget.curso['tipo'] == 'abierto'
                          ? tr('Este curso todavía no tiene ejercicios de tu grado.')
                          : tr('Todavía no hay islas abiertas. Tu tutor las abrirá pronto.'),
                    ),
                  for (final isla in islas)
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
      MaterialPageRoute(
        builder: (_) => PantallaDePermiso(
          curso: '${invitacion['curso']}',
          instruccion: tr('Si entras, tu tutor ({}) podrá ver:', [invitacion['rol_del_tutor']]),
          datos: invitacion['que_vera_el_tutor'] as List,
          nota: tr('No verá tu correo ni tu contraseña. Puedes salir del curso cuando quieras.'),
          alAceptar: () => widget.sesion.api.unirseACurso(codigo),
        ),
      ),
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

/// Ver qué verán los demás y decidir. Hasta aquí no se ha inscrito a nadie.
class PantallaDePermiso extends StatelessWidget {
  const PantallaDePermiso({
    super.key,
    required this.curso,
    required this.instruccion,
    required this.datos,
    required this.nota,
    required this.alAceptar,
  });

  final String curso;
  final String instruccion;

  /// Lo que se podrá ver de su cuenta, según el backend.
  final List<dynamic> datos;
  final String nota;
  final Future<void> Function() alAceptar;

  @override
  Widget build(BuildContext context) => PantallaDeFormulario(
    titulo: curso,
    instruccion: instruccion,
    boton: tr('Acepto y entro'),
    alEnviar: () async {
      await alAceptar();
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
            for (final dato in datos)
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
      Text(nota),
    ],
  );
}
