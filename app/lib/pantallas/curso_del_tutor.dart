import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../servicios/reporte.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/carga.dart';
import '../widgets/codigo_qr.dart';
import '../widgets/formulario.dart';
import '../widgets/pagina.dart';
import '../widgets/tarjeta.dart';
import 'chat_del_tutor.dart';
import 'ejercicios_del_curso.dart';
import 'estudiante_del_tutor.dart';
import 'islas_del_curso.dart';

/// Un curso del tutor: el código para invitar, los ejercicios y sus estudiantes.
class PantallaDelCurso extends StatefulWidget {
  const PantallaDelCurso(this.sesion, this.curso, {super.key});

  final Sesion sesion;

  /// {id, nombre, codigo}
  final Map<String, dynamic> curso;

  @override
  State<PantallaDelCurso> createState() => _PantallaDelCursoState();
}

class _PantallaDelCursoState extends State<PantallaDelCurso> with ConAcciones {
  late String _codigo = widget.curso['codigo'] as String;
  late Future<List<dynamic>> _estudiantes = _pedirEstudiantes();
  late Future<Map<String, dynamic>> _islas = widget.sesion.api.islasDelCurso(_id);
  bool _verQr = false;

  int get _id => widget.curso['id'] as int;
  String get _nombre => '${widget.curso['nombre']}';

  Future<List<dynamic>> _pedirEstudiantes() => widget.sesion.api.reporteDelCurso(_id);

  void _recargar() => setState(() {
    _estudiantes = _pedirEstudiantes();
    _islas = widget.sesion.api.islasDelCurso(_id);
  });

  Future<void> _copiar() async {
    await Clipboard.setData(ClipboardData(text: _codigo));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(tr('Código copiado.'))));
  }

  Future<void> _cambiarCodigo() async {
    final acepta = await confirmar(
      context,
      titulo: tr('¿Cambiar el código?'),
      texto: tr('El código {} dejará de servir. Quienes ya entraron siguen en el curso.', [
        _codigo,
      ]),
      si: tr('Cambiar'),
    );
    if (!acepta) return;
    await hacer(() async {
      _codigo = (await widget.sesion.api.cambiarCodigoDeCurso(_id))['codigo'] as String;
    });
  }

  Future<void> _abrir(Widget pantalla) async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => pantalla));
    if (mounted) _recargar();
  }

  @override
  Widget build(BuildContext context) => Pagina(
    titulo: _nombre,
    acciones: [
      IconButton(onPressed: _recargar, tooltip: tr('Actualizar'), icon: const Icon(Icons.refresh)),
    ],
    hijos: [
      _invitacion(context),
      if (aviso != null) ...[const SizedBox(height: 16), Aviso(aviso!)],
      Subtitulo(tr('Islas')),
      Carga(
        pedido: _islas,
        reintentar: _recargar,
        mostrar: (datos) => Text(_resumenDeIslas(IslasDelCurso(datos))),
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: () => _abrir(PantallaDeIslasDelCurso(widget.sesion, _id, _nombre)),
        icon: const Icon(Icons.terrain_outlined),
        label: Text(tr('Elegir las islas')),
      ),
      Subtitulo(tr('Ejercicios')),
      FilledButton.icon(
        onPressed: () => _abrir(PantallaDelChatDelTutor(widget.sesion, _id, _nombre)),
        icon: const Icon(Icons.auto_awesome),
        label: Text(tr('Pedir ejercicios a la IA')),
      ),
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: () => _abrir(PantallaDeEjerciciosDelCurso(widget.sesion, _id, _nombre)),
        child: Text(tr('Ver los ejercicios del curso')),
      ),
      Subtitulo(tr('Estudiantes')),
      Carga(
        pedido: _estudiantes,
        reintentar: _recargar,
        mostrar: (filas) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (filas.isEmpty) Text(tr('Todavía no hay nadie. Comparte el código del curso.')),
            for (final fila in filas) ...[
              _Estudiante(
                fila as Map<String, dynamic>,
                alTocar: () => _abrir(
                  PantallaDelEstudiante(widget.sesion, cursoId: _id, estudianteId: fila['id']),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    ],
  );

  static String _resumenDeIslas(IslasDelCurso islas) {
    if (!islas.elegidas) return tr('Cada estudiante ve las islas de su grado.');
    if (islas.delCurso.isEmpty) {
      return tr('Este curso no tiene islas. Agrega una para que tus estudiantes practiquen.');
    }
    final abiertas = islas.delCurso.where((isla) => isla.abierta).length;
    return tr('En el curso: {} · Abiertas: {}', [islas.delCurso.length, abiertas]);
  }

  Widget _invitacion(BuildContext context) {
    final letras = Theme.of(context).textTheme;
    return Tarjeta(
      color: Colores.lila,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(tr('Código para invitar'), textAlign: TextAlign.center, style: letras.labelLarge),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _codigo,
              // Letra por letra, para poder dictarlo.
              semanticsLabel: _codigo.split('').join(' '),
              style: letras.headlineMedium?.copyWith(fontSize: 40, letterSpacing: 8),
            ),
          ),
          if (_verQr) ...[
            const SizedBox(height: 12),
            Center(child: CodigoQr(_codigo)),
            const SizedBox(height: 8),
            Text(
              tr('La cámara del celular muestra el código. Luego se escribe en la app.'),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _copiar,
            icon: const Icon(Icons.copy),
            label: Text(tr('Copiar')),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => setState(() => _verQr = !_verQr),
            icon: const Icon(Icons.qr_code_2),
            label: Text(_verQr ? tr('Ocultar el QR') : tr('Mostrar el QR')),
          ),
          TextButton(
            onPressed: ocupada ? null : _cambiarCodigo,
            child: Text(tr('Cambiar el código')),
          ),
        ],
      ),
    );
  }
}

/// Resumen de un estudiante. Al tocarlo se ve su progreso completo.
class _Estudiante extends StatelessWidget {
  const _Estudiante(this.fila, {required this.alTocar});

  final Map<String, dynamic> fila;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final totales = Totales(fila);
    return Tarjeta(
      alTocar: alTocar,
      color: totales.necesitaApoyo ? Colores.aviso : null,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${fila['apodo']}', style: Theme.of(context).textTheme.titleLarge),
                if (totales.sinPractica)
                  Text(tr('Aún no practica en este curso'))
                else ...[
                  Text(tr('Resueltos: {}', [totales.resueltos])),
                  Text(tr('Al primer intento: {}', [totales.alPrimerIntento])),
                ],
                // El color no basta: también se dice con palabras.
                if (totales.necesitaApoyo)
                  Row(
                    children: [
                      const Icon(Icons.volunteer_activism_outlined, size: 22),
                      const SizedBox(width: 8),
                      Expanded(child: Text(tr('Puede necesitar apoyo'))),
                    ],
                  ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward),
        ],
      ),
    );
  }
}
