import 'dart:io' show Platform;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';

import 'comune.dart';
import 'impostazioni.dart';
import 'timer_mensa.dart';

// ===========================================================================
// WIDGET DELLA SCHERMATA HOME (Android e iPhone)
// - Calendario settimana (medio) e mese (grande)
// - Mensa: avvia il timer di 30 minuti
//
// Android: l'app passa al widget la squadra, i turni e la fine della mensa.
// iPhone (Apple ID gratuito): i dati non si possono condividere, quindi il
// widget ha i turni al suo interno e la squadra si sceglie dal widget
// ("Modifica widget"); "Avvia" apre l'app e fa partire il timer.
// ===========================================================================

class WidgetCasa {
  WidgetCasa._();

  static const String androidSettimana = 'WidgetCalendarioSettimana';
  static const String androidMese = 'WidgetCalendarioMese';
  static const String androidMensa = 'WidgetMensa';

  static bool get _android => !kIsWeb && Platform.isAndroid;
  static bool get _ios => !kIsWeb && Platform.isIOS;

  /// Aggiorna i dati dei widget (squadra, turni, timer mensa).
  static Future<void> aggiorna() async {
    if (_ios) {
      // Su iPhone il widget ha già i dati al suo interno: chiediamo solo a iOS
      // di ridisegnarlo, così dopo un aggiornamento dell'app non resta la
      // versione vecchia del widget.
      try {
        await HomeWidget.updateWidget(iOSName: 'CalendarioTurni');
        await HomeWidget.updateWidget(iOSName: 'MensaTimer');
      } catch (_) {}
      return;
    }
    if (!_android) return;
    try {
      final imp = Impostazioni.istanza;
      final squadra = imp.squadraProfilo;
      await HomeWidget.saveWidgetData<String>('squadra', squadra ?? '');
      await HomeWidget.saveWidgetData<String>(
          'turni', squadra == null ? '' : turniDi(squadra).join(' '));
      final fine = timerMensa.attivo
          ? DateTime.now().add(timerMensa.rimanente).millisecondsSinceEpoch.toString()
          : '';
      await HomeWidget.saveWidgetData<String>('mensa_fine', fine);
      for (final n in [androidSettimana, androidMese, androidMensa]) {
        await HomeWidget.updateWidget(androidName: n);
      }
    } catch (_) {}
  }

  static bool _mensaAttiva = false;
  static bool _avviando = false;

  /// Da chiamare all'avvio: aggiorna i widget, ascolta i tocchi
  /// (es. "Avvia" della mensa) e i cambi del timer mensa.
  static void inizia() {
    if (!_android && !_ios) return;
    aggiorna();
    _mensaAttiva = timerMensa.attivo;
    // Il timer avvisa ogni secondo: aggiorniamo il widget solo quando
    // parte o si ferma.
    timerMensa.addListener(() {
      if (timerMensa.attivo != _mensaAttiva) {
        _mensaAttiva = timerMensa.attivo;
        aggiorna();
      }
    });
    try {
      HomeWidget.initiallyLaunchedFromHomeWidget().then(_gestisci);
      HomeWidget.widgetClicked.listen(_gestisci);
    } catch (_) {}
  }

  static void _gestisci(Uri? uri) {
    if (uri == null) return;
    if (uri.host == 'mensa' && !timerMensa.attivo && !_avviando) {
      _avviando = true;
      timerMensa.avvia().whenComplete(() => _avviando = false).then((_) {
        final ctx = navigatorKey.currentContext;
        if (ctx != null) {
          showCupertinoDialog(
            context: ctx,
            builder: (c) => CupertinoAlertDialog(
              title: const Text('🍽  Timer mensa avviato'),
              content: const Text('30 minuti: ti avviso 5 minuti prima della fine.'),
              actions: [
                CupertinoDialogAction(
                  isDefaultAction: true,
                  onPressed: () => Navigator.pop(c),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      });
    }
  }

  static Future<bool> puoAggiungere() async {
    if (!_android) return false;
    try {
      return await HomeWidget.isRequestPinWidgetSupported() ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> aggiungi(String androidName) async {
    await aggiorna();
    try {
      await HomeWidget.requestPinWidget(androidName: androidName);
    } catch (_) {}
  }
}

// ---------------------------------------------------------------------------
// Pagina "Widget" nelle impostazioni
// ---------------------------------------------------------------------------

class WidgetPage extends StatelessWidget {
  const WidgetPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ios = !kIsWeb && Platform.isIOS;
    return Scaffold(
      appBar: barraTortora('Widget'),
      body: FutureBuilder<bool>(
        future: WidgetCasa.puoAggiungere(),
        builder: (context, snap) {
          final pin = snap.data ?? false;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              _scheda(
                icona: CupertinoIcons.calendar,
                titolo: 'Calendario – settimana',
                testo: 'Da lunedì a domenica con il nome del turno di ogni giorno e oggi '
                    'evidenziato. Le frecce ‹ › cambiano settimana. Misura media.',
                bottone: pin ? 'Aggiungi alla schermata Home' : null,
                onTap: () => WidgetCasa.aggiungi(WidgetCasa.androidSettimana),
              ),
              _scheda(
                icona: CupertinoIcons.calendar_today,
                titolo: 'Calendario – mese',
                testo: 'Tutto il mese con il nome del turno sotto ogni giorno '
                    '(Mattina, Pomeriggio, Notte, Riposo…). Le frecce ‹ › cambiano mese. Misura grande.',
                bottone: pin ? 'Aggiungi alla schermata Home' : null,
                onTap: () => WidgetCasa.aggiungi(WidgetCasa.androidMese),
              ),
              _scheda(
                icona: CupertinoIcons.timer,
                titolo: 'Mensa 30′',
                testo: ios
                    ? 'Tocca "Avvia": si apre l\'app con il timer della mensa già partito.'
                    : 'Tocca "Avvia" per far partire il timer della mensa. Quando è in corso '
                        'il widget mostra l\'ora di fine.',
                bottone: pin ? 'Aggiungi alla schermata Home' : null,
                onTap: () => WidgetCasa.aggiungi(WidgetCasa.androidMensa),
              ),
              const SizedBox(height: 8),
              CorniceOro(
                padding: const EdgeInsets.all(14),
                child: Text(
                  ios
                      ? 'Come aggiungerli su iPhone (iOS 17 o successivo):\n'
                          '1. Tieni premuto su uno spazio vuoto della schermata Home.\n'
                          '2. Tocca "Modifica" › "Aggiungi widget" (o il + in alto).\n'
                          '3. Cerca "Turni 2027" e scegli il widget e la misura.\n'
                          '4. Per il calendario: tieni premuto sul widget › "Modifica widget" '
                          '› scegli la tua squadra.'
                      : 'Come aggiungerli su Android:\n'
                          '• Con il bottone "Aggiungi alla schermata Home" qui sopra, oppure\n'
                          '• Tieni premuto su uno spazio vuoto della schermata Home › "Widget" '
                          '› cerca "Turni 2027" e trascina il widget.\n'
                          'Il calendario mostra sempre la squadra del tuo profilo.',
                  style: const TextStyle(fontSize: 14, color: marrone, height: 1.45),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _scheda({
    required IconData icona,
    required String titolo,
    required String testo,
    String? bottone,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CorniceOro(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icona, color: oro),
            const SizedBox(width: 10),
            Expanded(
              child: Text(titolo,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: marrone)),
            ),
          ]),
          const SizedBox(height: 6),
          Text(testo, style: const TextStyle(fontSize: 14, color: Color(0xFF6B5D50), height: 1.35)),
          if (bottone != null) ...[
            const SizedBox(height: 10),
            BottoneOro(
              testo: bottone,
              icona: CupertinoIcons.add_circled_solid,
              principale: true,
              altezza: 48,
              onTap: onTap,
            ),
          ],
        ]),
      ),
    );
  }
}
