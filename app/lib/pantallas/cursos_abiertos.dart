import 'package:material_ui/material_ui.dart';

import '../servicios/idioma.dart';
import '../servicios/sesion.dart';
import '../tema.dart';
import '../widgets/carga.dart';
import '../widgets/tarjeta.dart';
import 'cursos.dart';

/// Los cursos sin tutor: cualquiera entra, sin código. Al entrar, devuelve true.
class PantallaDeCursosAbiertos extends StatefulWidget {
  const PantallaDeCursosAbiertos(this.sesion, {super.key});

  final Sesion sesion;

  @override
  State<PantallaDeCursosAbiertos> createState() => _PantallaDeCursosAbiertosState();
}

class _PantallaDeCursosAbiertosState extends State<PantallaDeCursosAbiertos> {
  late Future<Map<String, dynamic>> _lista = widget.sesion.api.cursosAbiertos();

  Future<void> _entrar(Map<String, dynamic> curso, List<dynamic> datos) async {
    final entro = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PantallaDePermiso(
          curso: '${curso['curso']}',
          instruccion: tr('Si entras, los demás del curso podrán ver:'),
          datos: datos,
          nota: tr('No verán tu correo ni tus errores. Puedes salir del curso cuando quieras.'),
          alAceptar: () => widget.sesion.api.entrarACursoAbierto(curso['id'] as int),
        ),
      ),
    );
    if (entro == true && mounted) Navigator.pop(context, true);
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
              Semantics(
                header: true,
                child: Text(tr('Cursos abiertos'), style: letras.headlineMedium),
              ),
              const SizedBox(height: 8),
              Text(tr('Son retos un poco más difíciles. Entras sin código.')),
              const SizedBox(height: 16),
              Carga(
                pedido: _lista,
                reintentar: () => setState(() {
                  _lista = widget.sesion.api.cursosAbiertos();
                }),
                mostrar: (lista) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if ((lista['cursos'] as List).isEmpty)
                      Text(tr('Todavía no hay cursos abiertos.')),
                    for (final Map<String, dynamic> curso in lista['cursos'] as List)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Tarjeta(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('${curso['curso']}', style: letras.titleLarge),
                              const SizedBox(height: 12),
                              if (curso['inscrito'] == true)
                                Row(
                                  children: [
                                    const Icon(Icons.check_circle),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(tr('Ya estás en este curso.'))),
                                  ],
                                )
                              else
                                FilledButton(
                                  onPressed: () =>
                                      _entrar(curso, lista['que_veran_los_demas'] as List),
                                  child: Text(tr('Entrar')),
                                ),
                            ],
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
}

/// Quién resolvió más ejercicios al primer intento. Nunca muestra errores.
class PantallaDePosiciones extends StatefulWidget {
  const PantallaDePosiciones(this.sesion, this.curso, {super.key});

  final Sesion sesion;
  final Map<String, dynamic> curso;

  @override
  State<PantallaDePosiciones> createState() => _PantallaDePosicionesState();
}

class _PantallaDePosicionesState extends State<PantallaDePosiciones> {
  late Future<Map<String, dynamic>> _posiciones = _pedir();

  Future<Map<String, dynamic>> _pedir() => widget.sesion.api.posiciones(widget.curso['id'] as int);

  @override
  Widget build(BuildContext context) {
    final letras = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text('${widget.curso['curso']}')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(tr('Tabla de posiciones'), style: letras.headlineMedium),
              ),
              const SizedBox(height: 8),
              Text(tr('Cuentan los ejercicios que resuelves al primer intento.')),
              const SizedBox(height: 16),
              Carga(
                pedido: _posiciones,
                reintentar: () => setState(() {
                  _posiciones = _pedir();
                }),
                mostrar: (posiciones) {
                  final tabla = posiciones['tabla'] as List;
                  final yo = posiciones['yo'] as Map<String, dynamic>?;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (tabla.isEmpty)
                        Text(tr('Todavía no hay nadie en la tabla. ¡Puedes ser el primer nombre!'))
                      else if (yo == null)
                        Text(tr('Resuelve un ejercicio de este curso para aparecer aquí.')),
                      if (yo == null) const SizedBox(height: 16),
                      for (final fila in tabla) _Fila(fila),
                      // Si no está entre los primeros, su lugar va aparte.
                      if (yo != null && !tabla.any((fila) => fila['soy_yo'] == true)) ...[
                        const SizedBox(height: 8),
                        Text(tr('Tu puesto'), style: letras.titleLarge),
                        const SizedBox(height: 12),
                        _Fila(yo),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila(this.fila);

  final Map<String, dynamic> fila;

  @override
  Widget build(BuildContext context) {
    final letras = Theme.of(context).textTheme;
    final puesto = fila['puesto'] as int;
    final bien = fila['respondidos_bien'] as int;
    final soyYo = fila['soy_yo'] == true;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: MergeSemantics(
        child: Tarjeta(
          color: soyYo ? Colores.lila : null,
          child: Row(
            children: [
              Semantics(
                label: tr('Puesto {}', [puesto]),
                excludeSemantics: true,
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: puesto <= 3 ? Pinturas.amarillo : Pinturas.lila,
                  child: Text(
                    '$puesto',
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: Pinturas.marino,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      soyYo ? tr('{} (tú)', [fila['apodo']]) : '${fila['apodo']}',
                      style: letras.titleLarge,
                    ),
                    Text(
                      bien == 1
                          ? tr('1 ejercicio bien resuelto')
                          : tr('{} ejercicios bien resueltos', [bien]),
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
}
