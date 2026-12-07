import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'comune.dart';
import 'impostazioni.dart';

/// Cambio turno: scegli la tua squadra e un giorno, e vedi quali squadre
/// quel giorno sono a riposo, con i 2 giorni prima e i 2 giorni dopo.
class CambioTurnoPage extends StatefulWidget {
  const CambioTurnoPage({super.key});

  @override
  State<CambioTurnoPage> createState() => _CambioTurnoPageState();
}

class _CambioTurnoPageState extends State<CambioTurnoPage> {
  String squadra = Impostazioni.istanza.squadraProfilo ?? 'AS';
  late int giorno;
  late int mese;
  late final FixedExtentScrollController _ctrlGiorno;
  late final FixedExtentScrollController _ctrlMese;

  static const List<String> tutteLeSquadre = [
    ...squadreTreTurni,
    ...squadreDueTurni,
    ...squadreCentrale,
  ];

  @override
  void initState() {
    super.initState();
    final oggi = DateTime.now();
    giorno = oggi.year == 2027 ? oggi.day : 1;
    mese = oggi.year == 2027 ? oggi.month : 1;
    _ctrlGiorno = FixedExtentScrollController(initialItem: giorno - 1);
    _ctrlMese = FixedExtentScrollController(initialItem: mese - 1);
  }

  @override
  void dispose() {
    _ctrlGiorno.dispose();
    _ctrlMese.dispose();
    super.dispose();
  }

  void _cambiaMese(int nuovoMese) {
    setState(() {
      mese = nuovoMese;
      final max = giorniNelMese(mese);
      if (giorno > max) {
        giorno = max;
        _ctrlGiorno.jumpToItem(giorno - 1);
      }
    });
  }

  void _cerca() {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(CupertinoPageRoute(
      builder: (_) => RisultatoCambioTurno(squadra: squadra, data: DateTime(2027, mese, giorno)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barraTortora('Cambio turno'),
      body: SafeArea(
        child: Column(
          children: [
            const _Etichetta('LA TUA SQUADRA'),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: tutteLeSquadre.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, k) {
                  final s = tutteLeSquadre[k];
                  final sel = s == squadra;
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => squadra = s);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(1.6),
                      decoration: BoxDecoration(
                          gradient: gradienteOro, borderRadius: BorderRadius.circular(22)),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: sel ? marrone : avorio,
                            borderRadius: BorderRadius.circular(20.4)),
                        child: Text(s,
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: sel ? avorio : marrone)),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Row(children: [
                Expanded(
                    child: Text('GIORNO',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: Color(0xFF6B5D50)))),
                SizedBox(width: 16),
                Expanded(
                    flex: 2,
                    child: Text('MESE',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: Color(0xFF6B5D50)))),
              ]),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(children: [
                Expanded(
                  child: _ruota(_ctrlGiorno, giorniNelMese(mese), (k) => '${k + 1}',
                      (k) => setState(() => giorno = k + 1)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: _ruota(_ctrlMese, 12, (k) => nomiMesi[k], (k) => _cambiaMese(k + 1)),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            Text(
              '${nomiGiorni[DateTime(2027, mese, giorno).weekday - 1]} $giorno ${nomiMesi[mese - 1]} 2027',
              style: const TextStyle(fontSize: 15, color: Color(0xFF6B5D50)),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 32),
              child: BottoneOro(
                testo: 'Mostra squadre a riposo',
                icona: CupertinoIcons.arrow_2_squarepath,
                principale: true,
                onTap: _cerca,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ruota(FixedExtentScrollController c, int count, String Function(int) label,
      ValueChanged<int> onChanged) {
    return SizedBox(
      height: 180,
      child: CorniceOro(
        raggio: 16,
        child: CupertinoPicker(
          scrollController: c,
          itemExtent: 40,
          looping: true,
          onSelectedItemChanged: (k) {
            HapticFeedback.selectionClick();
            onChanged(k);
          },
          children: [
            for (int k = 0; k < count; k++)
              Center(
                  child: Text(label(k),
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w500, color: marrone))),
          ],
        ),
      ),
    );
  }
}

class _Etichetta extends StatelessWidget {
  final String testo;
  const _Etichetta(this.testo);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(testo, style: const TextStyle(fontSize: 13, color: Color(0xFF6B5D50))),
        ),
      );
}

// ---------------------------------------------------------------------------
// Risultato: squadre a riposo quel giorno, con 2 giorni prima e 2 dopo
// ---------------------------------------------------------------------------

bool eRiposo(String c) => c == 'R' || c == 'S' || c == 'D';

class RisultatoCambioTurno extends StatelessWidget {
  final String squadra;
  final DateTime data;
  const RisultatoCambioTurno({super.key, required this.squadra, required this.data});

  @override
  Widget build(BuildContext context) {
    final i = indiceGiorno(data);
    final gruppi = <String, List<String>>{
      'TRE TURNI': squadreTreTurni,
      'DUE TURNI': squadreDueTurni,
      'CENTRALE': squadreCentrale,
    };
    final mie = turniDi(squadra);
    final mioCodice = mie[i];
    final mioTitolo = eLavoro(mioCodice) ? nomiLavoro[mioCodice]![2] : infoTurno(mioCodice).descrizione;
    var trovate = 0;

    final sezioni = <Widget>[];
    gruppi.forEach((nome, squadre) {
      final libere = [for (final s in squadre) if (eRiposo(turniDi(s)[i])) s];
      if (libere.isEmpty) return;
      trovate += libere.length;
      sezioni.add(Padding(
        padding: const EdgeInsets.fromLTRB(6, 18, 6, 8),
        child: Text('$nome · A RIPOSO',
            style: const TextStyle(fontSize: 13, color: Color(0xFF6B5D50), letterSpacing: 0.3)),
      ));
      for (final s in libere) {
        sezioni.add(Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _SchedaSquadra(squadra: s, indice: i, evidenzia: s == squadra),
        ));
      }
    });

    return Scaffold(
      appBar: barraTortora('${data.day} ${nomiMesi[data.month - 1]} 2027'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          // La tua situazione quel giorno
          CorniceOro(
            colore: marrone,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${nomiGiorni[data.weekday - 1]} ${data.day} ${nomiMesi[data.month - 1]} · Squadra $squadra',
                  style: const TextStyle(fontSize: 13, color: Color(0xFFE8DCCB))),
              const SizedBox(height: 4),
              Text(mioTitolo,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w700, color: oroChiaro)),
              Text(frasePosizione(mie, i),
                  style: const TextStyle(fontSize: 14, color: avorio)),
              const SizedBox(height: 10),
              _Striscia(turni: mie, indice: i, chiaro: false),
            ]),
          ),
          if (trovate == 0)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(
                child: Text('Nessuna squadra è a riposo in questo giorno.',
                    style: TextStyle(fontSize: 16, color: marrone)),
              ),
            ),
          ...sezioni,
        ],
      ),
    );
  }
}

class _SchedaSquadra extends StatelessWidget {
  final String squadra;
  final int indice;
  final bool evidenzia;
  const _SchedaSquadra({required this.squadra, required this.indice, required this.evidenzia});

  @override
  Widget build(BuildContext context) {
    final t = turniDi(squadra);
    return CorniceOro(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: marrone, borderRadius: BorderRadius.circular(10)),
            child: Text(squadra,
                style: const TextStyle(
                    color: oroChiaro, fontWeight: FontWeight.w800, fontSize: 16)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(evidenzia ? '${frasePosizione(t, indice)} · sei tu' : frasePosizione(t, indice),
                style: const TextStyle(fontSize: 14, color: marrone)),
          ),
        ]),
        const SizedBox(height: 10),
        _Striscia(turni: t, indice: indice, chiaro: true),
      ]),
    );
  }
}

/// I 5 giorni: 2 prima, il giorno scelto (evidenziato), 2 dopo.
class _Striscia extends StatelessWidget {
  final List<String> turni;
  final int indice;
  final bool chiaro;
  const _Striscia({required this.turni, required this.indice, required this.chiaro});

  @override
  Widget build(BuildContext context) {
    final testo = chiaro ? marrone : avorio;
    return Row(children: [
      for (int k = -2; k <= 2; k++)
        Expanded(child: Builder(builder: (_) {
          final j = indice + k;
          final d = DateTime(2027, 1, 1 + j);
          final dentro = j >= 0 && j < turni.length;
          final info = dentro ? infoTurno(turni[j]) : null;
          final centro = k == 0;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Column(children: [
              Text(giorniBrevi[d.weekday - 1],
                  style: TextStyle(fontSize: 11, color: testo.withValues(alpha: 0.7))),
              Text('${d.day} ${mesiBrevi[d.month - 1].toLowerCase()}',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: centro ? FontWeight.w800 : FontWeight.w500,
                      color: testo)),
              const SizedBox(height: 4),
              Container(
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: info?.sfondo ?? const Color(0x22000000),
                  borderRadius: BorderRadius.circular(8),
                  border: centro ? Border.all(color: oro, width: 2.5) : null,
                ),
                child: info == null
                    ? Text('–', style: TextStyle(color: testo))
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Text(info.etichetta,
                              style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w800, color: info.testo)),
                        ),
                      ),
              ),
            ]),
          );
        })),
    ]);
  }
}
