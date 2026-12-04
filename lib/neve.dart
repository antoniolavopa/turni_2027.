import 'dart:math';

import 'package:flutter/material.dart';

/// Neve leggera che scende dall'alto e si scioglie a metà/fondo schermo.
/// Non blocca i tocchi e resta poco invadente.
class Neve extends StatefulWidget {
  final int fiocchi;
  const Neve({super.key, this.fiocchi = 38});

  @override
  State<Neve> createState() => _NeveState();
}

class _Fiocco {
  double x, y, r, v, oscillazione, fase, fineVita;
  _Fiocco(this.x, this.y, this.r, this.v, this.oscillazione, this.fase, this.fineVita);
}

class _NeveState extends State<Neve> with SingleTickerProviderStateMixin {
  final _rnd = Random();
  late final AnimationController _ctrl;
  late final List<_Fiocco> _fiocchi;
  Duration _ultimo = Duration.zero;

  _Fiocco _nuovo({bool inizio = false}) => _Fiocco(
        _rnd.nextDouble(),
        inizio ? _rnd.nextDouble() * 0.7 : -0.05 - _rnd.nextDouble() * 0.3,
        1.2 + _rnd.nextDouble() * 2.6, // raggio
        0.035 + _rnd.nextDouble() * 0.06, // velocità (schermi al secondo)
        0.008 + _rnd.nextDouble() * 0.02,
        _rnd.nextDouble() * pi * 2,
        0.55 + _rnd.nextDouble() * 0.45, // punto in cui si scioglie del tutto
      );

  @override
  void initState() {
    super.initState();
    _fiocchi = List.generate(widget.fiocchi, (_) => _nuovo(inizio: true));
    _ctrl = AnimationController(vsync: this, duration: const Duration(days: 1))
      ..addListener(_aggiorna)
      ..forward();
  }

  void _aggiorna() {
    final ora = _ctrl.lastElapsedDuration ?? Duration.zero;
    final dt = ((ora - _ultimo).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _ultimo = ora;
    for (var i = 0; i < _fiocchi.length; i++) {
      final f = _fiocchi[i];
      f.y += f.v * dt;
      f.fase += dt * 1.5;
      if (f.y > f.fineVita) _fiocchi[i] = _nuovo();
    }
    setState(() {});
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(painter: _NevePainter(_fiocchi), size: Size.infinite),
      ),
    );
  }
}

class _NevePainter extends CustomPainter {
  final List<_Fiocco> fiocchi;
  _NevePainter(this.fiocchi);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint();
    final ombra = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
    for (final f in fiocchi) {
      if (f.y < 0) continue;
      // Si dissolve nell'ultimo 40% del suo percorso.
      final inizioScioglimento = f.fineVita * 0.6;
      var a = 1.0;
      if (f.y > inizioScioglimento) {
        a = 1 - (f.y - inizioScioglimento) / (f.fineVita - inizioScioglimento);
      }
      a = a.clamp(0.0, 1.0) * 0.85;
      final c = Offset(
          (f.x + sin(f.fase) * f.oscillazione) * size.width, f.y * size.height);
      ombra.color = Colors.black.withValues(alpha: a * 0.18);
      canvas.drawCircle(c + const Offset(0, 0.6), f.r + 0.4, ombra);
      p.color = Colors.white.withValues(alpha: a);
      canvas.drawCircle(c, f.r, p);
    }
  }

  @override
  bool shouldRepaint(covariant _NevePainter old) => true;
}
