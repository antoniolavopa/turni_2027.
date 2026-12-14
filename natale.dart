import 'dart:async';

import 'package:flutter/material.dart';

import 'comune.dart';

/// Contatore in tempo reale dei giorni che mancano a Natale.
class ContoNatale extends StatefulWidget {
  const ContoNatale({super.key});

  @override
  State<ContoNatale> createState() => _ContoNataleState();
}

class _ContoNataleState extends State<ContoNatale> {
  late Timer _t;
  DateTime _ora = DateTime.now();

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _ora = DateTime.now());
    });
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final oggi = DateTime(_ora.year, _ora.month, _ora.day);
    final eNatale = _ora.month == 12 && _ora.day == 25;
    var natale = DateTime(_ora.year, 12, 25);
    if (oggi.isAfter(natale)) natale = DateTime(_ora.year + 1, 12, 25);
    // giorni di calendario (UTC per non sbagliare col cambio dell'ora legale)
    final giorni = DateTime.utc(natale.year, natale.month, natale.day)
        .difference(DateTime.utc(oggi.year, oggi.month, oggi.day))
        .inDays;
    // tempo esatto fino alla mezzanotte di Natale
    final resto = natale.difference(_ora);
    String due(int n) => n.toString().padLeft(2, '0');

    return CorniceOro(
      colore: marrone,
      raggio: 18,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: eNatale
          ? const Column(mainAxisSize: MainAxisSize.min, children: [
              Text('🎄', style: TextStyle(fontSize: 34)),
              Text('Buon Natale!',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: oroChiaro)),
            ])
          : Row(children: [
              const Text('🎄', style: TextStyle(fontSize: 38)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(giorni == 1 ? 'Manca' : 'Mancano',
                        style: const TextStyle(fontSize: 13, color: Color(0xFFE8DCCB))),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        ShaderMask(
                          shaderCallback: (r) => gradienteOro.createShader(r),
                          child: Text('$giorni',
                              style: const TextStyle(
                                  fontSize: 40,
                                  height: 1.0,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white)),
                        ),
                        const SizedBox(width: 8),
                        Text(giorni == 1 ? 'giorno a Natale' : 'giorni a Natale',
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600, color: avorio)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '⏱ ${resto.inDays}g ${due(resto.inHours % 24)}:${due(resto.inMinutes % 60)}:${due(resto.inSeconds % 60)} alla mezzanotte di Natale',
                      style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFFE8DCCB),
                          fontFeatures: [FontFeature.tabularFigures()]),
                    ),
                  ],
                ),
              ),
            ]),
    );
  }
}
