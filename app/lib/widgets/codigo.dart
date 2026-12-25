import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../servicios/api.dart';
import '../servicios/idioma.dart';
import 'formulario.dart';

/// Casilla para el código de 6 números que llega al correo.
class CampoDeCodigo extends StatelessWidget {
  const CampoDeCodigo(this.control, {super.key});

  final TextEditingController control;

  @override
  Widget build(BuildContext context) => Campo(
    nombre: tr('Código'),
    control: control,
    ayuda: tr('Sirve durante 15 minutos.'),
    teclado: TextInputType.number,
    sugerencias: const [AutofillHints.oneTimeCode],
    revisar: (texto) =>
        RegExp(r'^\d{6}$').hasMatch(texto.trim()) ? null : tr('El código tiene 6 números.'),
  );
}

/// Botón para pedir otro código. El backend envía uno por minuto como máximo,
/// así que el botón espera 60 segundos antes de activarse.
class BotonDeReenvio extends StatefulWidget {
  const BotonDeReenvio(this.pedir, {super.key});

  final Future<void> Function() pedir;

  @override
  State<BotonDeReenvio> createState() => _BotonDeReenvioState();
}

class _BotonDeReenvioState extends State<BotonDeReenvio> {
  Timer? _reloj;
  int _faltan = 0;
  String? _aviso;

  @override
  void initState() {
    super.initState();
    _esperar();
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  void _esperar() {
    _reloj?.cancel();
    _faltan = 60;
    _reloj = Timer.periodic(const Duration(seconds: 1), (reloj) {
      setState(() => _faltan--);
      if (_faltan == 0) reloj.cancel();
    });
  }

  Future<void> _reenviar() async {
    setState(() {
      _aviso = null;
      _esperar();
    });
    try {
      await widget.pedir();
    } on ErrorDeApi catch (error) {
      if (mounted) setState(() => _aviso = error.mensaje);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextButton(
        onPressed: _faltan > 0 ? null : _reenviar,
        child: Text(
          _faltan > 0 ? tr('Pedir otro código en {} s', [_faltan]) : tr('Pedir otro código'),
        ),
      ),
      if (_aviso != null) Aviso(_aviso!),
    ],
  );
}
