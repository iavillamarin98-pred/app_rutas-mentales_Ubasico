import 'package:material_ui/material_ui.dart';

import '../servicios/sesion.dart';
import 'companero.dart';
import 'menu.dart';
import 'panel_del_tutor.dart';

/// Decide qué ve cada persona al entrar.
class PantallaDeInicio extends StatelessWidget {
  const PantallaDeInicio(this.sesion, {super.key});

  final Sesion sesion;

  @override
  Widget build(BuildContext context) {
    if (sesion.cuenta['tipo'] == 'tutor') return PantallaDelTutor(sesion);
    if (sesion.faltaElegirCompanero) return PantallaDeCompanero(sesion);
    return PantallaDelMenu(sesion);
  }
}
