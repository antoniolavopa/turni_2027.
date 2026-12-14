import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'comune.dart';
import 'impostazioni.dart';

class TrovaGiornoPage extends StatefulWidget {
  final String? squadraIniziale;
  const TrovaGiornoPage({super.key, this.squadraIniziale});

  @override
  State<TrovaGiornoPage> createState() => _TrovaGiornoPageState();
}

class _TrovaGiornoPageState extends State<TrovaGiornoPage> {
  late String squadra =
      widget.squadraIniziale ?? Impostazioni.istanza.squadraProfilo ?? 'AS';
  late int giorno;
  late int mese; // 1..12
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

  void _visualizza() {
    HapticFeedback.lightImpact();
    final data = DateTime(2027, mese, giorno);
    final turni = turniDi(squadra);
    final i = indiceGiorno(data);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: avorio,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => RisultatoGiorno(squadra: squadra, data: data, turni: turni, indice: i),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: marrone,
        centerTitle: true,
        title: const Text('Trova un giorno',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 17)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ---- Squadra ----
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('SQUADRA',
                    style: TextStyle(fontSize: 13, color: Color(0xFF6B5D50))),
              ),
            ),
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
                        gradient: gradienteOro,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: sel ? marrone : avorio,
                        borderRadius: BorderRadius.circular(20.4),
                      ),
                      child: Text(s,
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: sel ? avorio : marrone)),
                    )),
                  );
                },
              ),
            ),
            const SizedBox(height: 28),

            // ---- Giorno e mese a scorrimento ----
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
                  child: _ruota(
                    controller: _ctrlGiorno,
                    count: giorniNelMese(mese),
                    label: (k) => '${k + 1}',
                    onChanged: (k) => setState(() => giorno = k + 1),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: _ruota(
                    controller: _ctrlMese,
                    count: 12,
                    label: (k) => nomiMesi[k],
                    onChanged: (k) => _cambiaMese(k + 1),
                  ),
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
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: BottoneOro(
                  testo: 'Visualizza',
                  icona: CupertinoIcons.eye,
                  principale: true,
                  onTap: _visualizza,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ruota({
    required FixedExtentScrollController controller,
    required int count,
    required String Function(int) label,
    required ValueChanged<int> onChanged,
  }) {
    return SizedBox(
      height: 180,
      child: CorniceOro(
      raggio: 16,
      child: CupertinoPicker(
        scrollController: controller,
        itemExtent: 40,
        looping: true,
        selectionOverlay: const CupertinoPickerDefaultSelectionOverlay(),
        onSelectedItemChanged: (k) {
          HapticFeedback.selectionClick();
          onChanged(k);
        },
        children: [
          for (int k = 0; k < count; k++)
            Center(
                child: Text(label(k),
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w500, color: marrone))),
        ],
      ),
    ));
  }
}

// ---------------------------------------------------------------------------
// Risultato
// ---------------------------------------------------------------------------

class RisultatoGiorno extends StatelessWidget {
  final String squadra;
  final DateTime data;
  final List<String> turni;
  final int indice;
  const RisultatoGiorno(
      {super.key,
      required this.squadra,
      required this.data,
      required this.turni,
      required this.indice});

  @override
  Widget build(BuildContext context) {
    final codice = turni[indice];
    final info = infoTurno(codice);
    final titolo = eLavoro(codice) ? nomiLavoro[codice]![2] : info.descrizione;
    final dettaglio = frasePosizione(turni, indice);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 5,
              decoration: BoxDecoration(
                  color: const Color(0xFFD1D1D6),
                  borderRadius: BorderRadius.circular(3)),
            ),
            const SizedBox(height: 18),
            Text(
              '${nomiGiorni[data.weekday - 1]} ${data.day} ${nomiMesi[data.month - 1]} 2027',
              style: const TextStyle(fontSize: 15, color: Color(0xFF6B5D50)),
            ),
            const SizedBox(height: 4),
            Text('Squadra $squadra',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 20),
            Container(
              width: 96,
              height: 96,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: info.sfondo, borderRadius: BorderRadius.circular(24)),
              child: Text(info.etichetta,
                  style: TextStyle(
                      fontSize: info.etichetta.length > 2 ? 28 : 44,
                      fontWeight: FontWeight.w800,
                      color: info.testo)),
            ),
            const SizedBox(height: 16),
            Text(titolo,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(dettaglio,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 17, color: Color(0xFF3C3C43))),
            const SizedBox(height: 24),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('SETTIMANA',
                  style: TextStyle(fontSize: 13, color: Color(0xFF6B5D50))),
            ),
            const SizedBox(height: 8),
            _settimana(),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  /// I 7 giorni da lunedì a domenica della settimana scelta.
  Widget _settimana() {
    final lunedi = DateTime(data.year, data.month, data.day - (data.weekday - 1));
    return Row(
      children: [
        for (int k = 0; k < 7; k++)
          Expanded(child: Builder(builder: (_) {
            final d = DateTime(lunedi.year, lunedi.month, lunedi.day + k);
            final idx = indiceGiorno(d);
            final dentro = idx >= 0 && idx < turni.length;
            final inf = dentro ? infoTurno(turni[idx]) : null;
            final scelto = d.day == data.day && d.month == data.month;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(children: [
                Text(giorniBrevi[k],
                    style: TextStyle(
                        fontSize: 12,
                        color: k >= 5 ? const Color(0xFFFF3B30) : const Color(0xFF6B5D50))),
                const SizedBox(height: 2),
                Text('${d.day}',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: scelto ? FontWeight.w800 : FontWeight.w500)),
                const SizedBox(height: 4),
                Container(
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: inf?.sfondo ?? const Color(0xFFF2F2F7),
                    borderRadius: BorderRadius.circular(8),
                    border: scelto
                        ? Border.all(color: marrone, width: 2.5)
                        : null,
                  ),
                  child: inf == null
                      ? null
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Text(inf.etichetta,
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: inf.testo)),
                          ),
                        ),
                ),
              ]),
            );
          })),
      ],
    );
  }
}
