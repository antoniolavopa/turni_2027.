import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'comune.dart';
import 'notifiche.dart';

/// Serve per mostrare gli avvisi in qualunque schermata dell'app.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Un timer di pausa (mensa o fumata).
///
/// - Si basa sull'orario di fine salvato nel telefono, quindi resta giusto
///   anche con l'app in sottofondo o chiusa.
/// - All'avvio programma le notifiche di sistema.
/// - Finito il tempo, oppure premendo Ferma o OK, si azzera del tutto:
///   il giorno dopo si riparte da capo.
class TimerPausa extends ChangeNotifier with WidgetsBindingObserver {
  final String nome; // "Mensa", "Fumata"
  final String emoji;
  final Duration durata;
  final Duration? preavviso; // null = nessun avviso prima della fine
  final String testoPreavviso;
  final String titoloFine;
  final String testoFine;
  final int idPreavviso;
  final int idFine;
  final String _chiave;

  TimerPausa({
    required this.nome,
    required this.emoji,
    required this.durata,
    required this.preavviso,
    required this.testoPreavviso,
    required this.titoloFine,
    required this.testoFine,
    required this.idPreavviso,
    required this.idFine,
  }) : _chiave = 'timer_${nome.toLowerCase()}_fine_ms' {
    WidgetsBinding.instance.addObserver(this);
  }

  DateTime? _fine;
  Timer? _tick;
  bool _avvisoMostrato = false;
  bool _inPrimoPiano = true;

  bool get attivo => _fine != null;

  Duration get rimanente {
    if (_fine == null) return durata;
    final r = _fine!.difference(DateTime.now());
    return r.isNegative ? Duration.zero : r;
  }

  bool get quasiFinito =>
      attivo && preavviso != null && rimanente <= preavviso!;

  /// All'apertura dell'app: riprende il timer se è ancora in corso,
  /// altrimenti lo cancella.
  Future<void> ripristina() async {
    final prefs = await SharedPreferences.getInstance();
    final ms = prefs.getInt(_chiave);
    if (ms == null) return;
    final fine = DateTime.fromMillisecondsSinceEpoch(ms);
    if (!fine.isAfter(DateTime.now())) {
      await _azzera(togliNotifiche: false);
      return;
    }
    _fine = fine;
    _segnaGiaNotificato();
    _avviaTick();
    notifyListeners();
  }

  Future<void> avvia() async {
    try {
      await Notifiche.chiediPermessi();
    } catch (_) {}
    _fine = DateTime.now().add(durata);
    _avvisoMostrato = false;
    _avviaTick();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_chiave, _fine!.millisecondsSinceEpoch);
    try {
    await Notifiche.annulla([idPreavviso, idFine]);
    if (preavviso != null) {
      await Notifiche.programma(idPreavviso, _fine!.subtract(preavviso!),
          '$emoji  ${testoPreavviso.split('.').first}', testoPreavviso);
    }
    await Notifiche.programma(idFine, _fine!, '$emoji  $titoloFine', testoFine);
    } catch (_) {}
  }

  /// Ferma e cancella tutto (timer, notifiche programmate e arrivate).
  Future<void> ferma() => _azzera(togliNotifiche: true);

  Future<void> _azzera({required bool togliNotifiche}) async {
    _tick?.cancel();
    _tick = null;
    _fine = null;
    _avvisoMostrato = false;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_chiave);
    if (togliNotifiche) {
      try {
        await Notifiche.annulla([idPreavviso, idFine]);
      } catch (_) {}
    }
  }

  void _avviaTick() {
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _controlla());
  }

  // Se il preavviso è scattato mentre l'app non era aperta, la notifica di
  // sistema è già arrivata: non lo ripetiamo dentro l'app.
  void _segnaGiaNotificato() {
    if (preavviso != null && rimanente <= preavviso!) _avvisoMostrato = true;
  }

  void _controlla() {
    if (_fine == null || !_inPrimoPiano) return;
    final r = rimanente;
    if (r == Duration.zero) {
      // Tempo finito: si azzera subito, l'avviso resta finché premi OK.
      _azzera(togliNotifiche: false);
      _avvisa(titoloFine, testoFine, alPremereOk: () {
        Notifiche.annulla([idPreavviso, idFine]);
      });
      return;
    }
    if (!_avvisoMostrato && preavviso != null && r <= preavviso!) {
      _avvisoMostrato = true;
      _avvisa(testoPreavviso.split('.').first, testoPreavviso);
    }
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _inPrimoPiano = true;
      if (_fine != null) {
        if (rimanente == Duration.zero) {
          // Finito mentre l'app era chiusa: la notifica è già arrivata.
          _azzera(togliNotifiche: false);
        } else {
          _segnaGiaNotificato();
          _controlla();
        }
      }
    } else {
      _inPrimoPiano = false;
    }
  }

  void _avvisa(String titolo, String testo, {VoidCallback? alPremereOk}) {
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.alert);
    final ctx = navigatorKey.currentContext;
    if (ctx == null) return;
    showCupertinoDialog(
      context: ctx,
      builder: (c) => CupertinoAlertDialog(
        title: Text('$emoji  $titolo'),
        content: Text(testo),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              Navigator.of(c).pop();
              alPremereOk?.call();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

// I due timer dell'app.
final TimerPausa timerMensa = TimerPausa(
  nome: 'Mensa',
  emoji: '🍽',
  durata: const Duration(minutes: 30),
  preavviso: const Duration(minutes: 5),
  testoPreavviso: 'La mensa sta per finire. Mancano 5 minuti.',
  titoloFine: 'Pausa mensa finita',
  testoFine: 'I 30 minuti di mensa sono terminati.',
  idPreavviso: 101,
  idFine: 102,
);

final TimerPausa timerFumata = TimerPausa(
  nome: 'Fumata',
  emoji: '🚬',
  durata: const Duration(minutes: 10),
  preavviso: null,
  testoPreavviso: '',
  titoloFine: 'Fumata finita',
  testoFine: 'I 10 minuti di pausa sono terminati.',
  idPreavviso: 201,
  idFine: 202,
);

String formatta(Duration d) {
  final m = d.inMinutes.toString().padLeft(2, '0');
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

// ---------------------------------------------------------------------------
// Schermata del timer (uguale per mensa e fumata)
// ---------------------------------------------------------------------------

class TimerPage extends StatelessWidget {
  final TimerPausa timer;
  const TimerPage({super.key, required this.timer});

  @override
  Widget build(BuildContext context) {
    final t = timer;
    final minuti = t.durata.inMinutes;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: marrone,
        centerTitle: true,
        title: Text('Timer ${t.nome.toLowerCase()}',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 17)),
      ),
      body: AnimatedBuilder(
        animation: t,
        builder: (context, _) {
          final r = t.rimanente;
          final progresso = r.inSeconds / t.durata.inSeconds;
          final colore = t.quasiFinito ? const Color(0xFFFF3B30) : const Color(0xFF34C759);
          return SafeArea(
            child: Column(
              children: [
                const Spacer(),
                SizedBox(
                  width: 260,
                  height: 260,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: progresso,
                          strokeWidth: 14,
                          backgroundColor: const Color(0x55FFFFFF),
                          valueColor: AlwaysStoppedAnimation(colore),
                          strokeCap: StrokeCap.round,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(t.emoji, style: const TextStyle(fontSize: 30)),
                          Text(formatta(r),
                              style: const TextStyle(
                                  color: marrone,
                                  fontSize: 60,
                                  fontWeight: FontWeight.w300,
                                  fontFeatures: [FontFeature.tabularFigures()])),
                          Text(
                            !t.attivo
                                ? 'Pausa di $minuti minuti'
                                : t.quasiFinito
                                    ? 'Sta per finire'
                                    : 'In corso',
                            style: TextStyle(
                                fontSize: 15,
                                color: t.quasiFinito ? colore : const Color(0xFF6B5D50)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    t.preavviso != null
                        ? 'Ti avviso quando mancano ${t.preavviso!.inMinutes} minuti e alla fine,\nanche con l\'app chiusa o il telefono bloccato.'
                        : 'Ti avviso alla fine,\nanche con l\'app chiusa o il telefono bloccato.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15, color: Color(0xFF6B5D50)),
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 0, 28, 32),
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: t.attivo
                        ? BottoneOro(
                            testo: 'Ferma',
                            icona: CupertinoIcons.stop_fill,
                            colore: const Color(0xFFB3261E),
                            onTap: t.ferma,
                          )
                        : BottoneOro(
                            testo: 'Avvia $minuti minuti',
                            icona: CupertinoIcons.play_fill,
                            principale: true,
                            onTap: t.avvia,
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
