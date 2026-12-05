import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'accesso.dart';
import 'cambio_turno.dart';
import 'comune.dart';
import 'impostazioni.dart';
import 'musica.dart';
import 'natale.dart';
import 'neve.dart';
import 'notifiche.dart';
import 'novita.dart';
import 'timer_mensa.dart';
import 'trova_giorno.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Riprende il timer mensa se era in corso quando l'app è stata chiusa.
  await Impostazioni.istanza.carica();
  try {
    await Notifiche.inizializza();
    await timerMensa.ripristina();
    await timerFumata.ripristina();
  } catch (_) {}
  runApp(const TurniApp());
}

// ---------------------------------------------------------------------------
// App
// ---------------------------------------------------------------------------

class TurniApp extends StatelessWidget {
  const TurniApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Turni 2027',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: marrone,
        scaffoldBackgroundColor: Colors.transparent,
        platform: TargetPlatform.iOS,
      ),
      // Sfondo tortora per tutte le schermate e neve leggera sopra.
      builder: (context, child) => SfondoTortora(
        child: Stack(fit: StackFit.expand, children: [
          ?child,
          const Positioned.fill(child: Neve()),
        ]),
      ),
      home: const AccessoPage(),
    );
  }
}

// ---------------------------------------------------------------------------
// Schermata iniziale
// ---------------------------------------------------------------------------

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    Musica.istanza.avvia();
  }

  void _apri(Widget pagina) =>
      Navigator.of(context).push(CupertinoPageRoute(builder: (_) => pagina));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      Row(children: [
                        IconButton(
                          tooltip: 'Impostazioni',
                          onPressed: () => _apri(const ImpostazioniPage()),
                          icon: const Icon(CupertinoIcons.gear_alt_fill,
                              color: marrone, size: 28),
                        ),
                        const Spacer(),
                        Column(mainAxisSize: MainAxisSize.min, children: [
                          AnimatedBuilder(
                            animation: Musica.istanza,
                            builder: (_, _) => IconButton(
                              tooltip: 'Musica',
                              onPressed: Musica.istanza.cambia,
                              icon: Icon(
                                Musica.istanza.attiva
                                    ? CupertinoIcons.music_note_2
                                    : CupertinoIcons.speaker_slash_fill,
                                color: marrone,
                              ),
                            ),
                          ),
                          // Sotto l'audio: novità, correzioni e aggiornamenti
                          IconButton(
                            tooltip: 'Novità e aggiornamenti',
                            onPressed: () => _apri(const NovitaPage()),
                            icon: const Icon(CupertinoIcons.sparkles, color: marrone),
                          ),
                        ]),
                      ]),
                      const SizedBox(height: 18),
                      const IconaOro(icona: CupertinoIcons.calendar, lato: 80),
                      const SizedBox(height: 14),
                      const Text('Turni 2027',
                          style: TextStyle(
                              fontSize: 32, fontWeight: FontWeight.w800, color: marrone)),
                      const SizedBox(height: 4),
                      const Text('Calendari di squadra',
                          style: TextStyle(fontSize: 16, color: Color(0xFF6B5D50))),
                      const SizedBox(height: 20),
                      const ContoNatale(),
                      const SizedBox(height: 22),
                      const SizedBox(height: 16),
                      BottoneOro(
                        testo: 'Visualizza calendario',
                        icona: CupertinoIcons.calendar,
                        principale: true,
                        onTap: () => _apri(const SceltaSquadraPage()),
                      ),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                          child: BottoneOro(
                            testo: 'Trova un giorno',
                            icona: CupertinoIcons.search,
                            onTap: () => _apri(const TrovaGiornoPage()),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: BottoneOro(
                            testo: 'Cambio turno',
                            icona: CupertinoIcons.arrow_2_squarepath,
                            onTap: () => _apri(const CambioTurnoPage()),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 12),
                      BottoneOro(
                        testo: 'Controlla ore e ferie',
                        icona: CupertinoIcons.clock,
                        onTap: _inSviluppo,
                      ),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(child: _bottoneTimer(timerMensa, 'Mensa 30′')),
                        const SizedBox(width: 12),
                        Expanded(child: _bottoneTimer(timerFumata, 'Fumata 10′')),
                      ]),
                      const SizedBox(height: 28),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  void _inSviluppo() {
    showCupertinoDialog(
      context: context,
      builder: (c) => CupertinoAlertDialog(
        title: const Text('🛠  In sviluppo'),
        content: const Text('La sezione "Ore e ferie" è in sviluppo e arriverà presto.'),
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

  Widget _bottoneTimer(TimerPausa t, String etichetta) {
    return AnimatedBuilder(
      animation: t,
      builder: (context, _) => BottoneOro(
        testo: t.attivo ? '${t.emoji} ${formatta(t.rimanente)}' : '${t.emoji} $etichetta',
        colore: t.attivo
            ? (t.quasiFinito ? const Color(0xFFB3261E) : const Color(0xFF2E7D4F))
            : null,
        onTap: () => _apri(TimerPage(timer: t)),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Scelta della squadra
// ---------------------------------------------------------------------------

class SceltaSquadraPage extends StatelessWidget {
  const SceltaSquadraPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: marrone,
        title: const Text('Di che squadra sei?',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 17)),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _gruppo(context, 'TRE TURNI (1 · 2 · 3)', squadreTreTurni),
          _gruppo(context, 'DUE TURNI (1 · 2)', squadreDueTurni),
          _gruppo(context, 'CENTRALE', squadreCentrale),
        ],
      ),
    );
  }

  Widget _gruppo(BuildContext context, String titolo, List<String> squadre) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
          child: Text(titolo,
              style: const TextStyle(
                  fontSize: 13, color: Color(0xFF6B5D50), letterSpacing: 0.3)),
        ),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.6,
          children: [
            for (final s in squadre)
              CorniceOro(
                child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.of(context).push(
                    CupertinoPageRoute(builder: (_) => CalendarioPage(squadra: s)),
                  ),
                  child: Center(
                    child: Text(s,
                        style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: marrone)),
                  ),
                ),
              )),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Calendario – stile app Calendario di iPhone (scuro)
// ---------------------------------------------------------------------------

/// Etichetta breve del turno dentro la capsula sotto al giorno.
String etichettaCapsula(String c) {
  switch (c) {
    case '1': return 'Mattina';
    case '2': return 'Pomer.';
    case '3': return 'Notte';
    case 'C': return 'Centrale';
    case 'R': return 'Riposo';
    case 'RO': return 'RO';
    case 'S': return 'Riposo';
    case 'D': return 'Riposo';
    case 'F': return 'Fermata';
    case 'FES': return 'Festivo';
    case 'ExFest': return 'ExFest';
    default: return c;
  }
}

/// Colore "brillante" in stile iOS scuro per ogni turno.
Color coloreIOS(String c) {
  switch (c) {
    case '1': return const Color(0xFFFF9F0A); // arancione
    case '2': return const Color(0xFF0A84FF); // blu
    case '3': return const Color(0xFFBF5AF2); // viola
    case 'C': return const Color(0xFF64D2FF); // azzurro
    case 'R': return const Color(0xFF8E8E93); // grigio
    case 'RO': return const Color(0xFF66D4CF); // verde acqua
    case 'S':
    case 'D': return const Color(0xFFFFD60A); // giallo
    case 'F': return const Color(0xFF30D158); // verde
    case 'FES': return const Color(0xFFFF453A); // rosso
    case 'ExFest': return const Color(0xFFAC8E68); // marrone chiaro
    default: return const Color(0xFF8E8E93);
  }
}

class CalendarioPage extends StatefulWidget {
  final String squadra;
  const CalendarioPage({super.key, required this.squadra});

  @override
  State<CalendarioPage> createState() => _CalendarioPageState();
}

class _CalendarioPageState extends State<CalendarioPage> {
  late final List<String> turni = turniDi(widget.squadra);
  final ScrollController _scroll = ScrollController();

  // ---- colori del tema (chiaro / scuro) ----
  bool get _scuro => Impostazioni.istanza.temaScuro;
  Color get _sfondo => _scuro ? Colors.black : Colors.white;
  Color get _testo => _scuro ? Colors.white : Colors.black;
  Color get _linea => _scuro ? const Color(0xFF38383A) : const Color(0xFFD1D1D6);
  Color get _vetro => _scuro ? const Color(0xF22C2C2E) : const Color(0xF5F2F2F7);
  Color get _grigio => const Color(0xFF8E8E93);
  Color _coloreTurno(String c) {
    final col = coloreIOS(c);
    // Sul bianco i colori brillanti si leggono meglio un po' più scuri.
    return _scuro ? col : Color.lerp(col, Colors.black, 0.32)!;
  }

  static const double altezzaTitolo = 64;
  static const double altezzaRiga = 96;

  int _settimaneNelMese(int mese) {
    final inizio = DateTime(2027, mese, 1).weekday - 1; // 0 = lunedì
    return ((inizio + giorniNelMese(mese)) / 7).ceil();
  }

  double _altezzaMese(int mese) => altezzaTitolo + _settimaneNelMese(mese) * altezzaRiga;

  double _offsetMese(int mese) {
    double y = 0;
    for (int m = 1; m < mese; m++) {
      y += _altezzaMese(m);
    }
    return y;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final oggi = DateTime.now();
      if (oggi.year == 2027) _vaiAlMese(oggi.month, animato: false);
    });
  }

  void _vaiAlMese(int mese, {bool animato = true}) {
    if (!_scroll.hasClients) return;
    final y = _offsetMese(mese).clamp(0.0, _scroll.position.maxScrollExtent);
    if (animato) {
      _scroll.animateTo(y, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
    } else {
      _scroll.jumpTo(y);
    }
  }

  void _oggi() {
    final oggi = DateTime.now();
    _vaiAlMese(oggi.year == 2027 ? oggi.month : 1);
  }

  void _mostraGiorno(DateTime d) {
    final i = indiceGiorno(d);
    if (i < 0 || i >= turni.length) return;
    final codice = turni[i];
    final info = infoTurno(codice);
    final titolo = eLavoro(codice) ? nomiLavoro[codice]![2] : info.descrizione;
    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(
            '${nomiGiorni[d.weekday - 1]} ${d.day} ${nomiMesi[d.month - 1]} ${d.year} · ${widget.squadra}',
            style: const TextStyle(fontSize: 14)),
        message: Column(children: [
          Text(titolo,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w700, color: coloreIOS(codice))),
          const SizedBox(height: 4),
          Text(frasePosizione(turni, i), style: const TextStyle(fontSize: 16)),
        ]),
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Chiudi'),
        ),
      ),
    );
  }

  void _mostraLegenda() {
    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Legenda'),
        message: Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final c in codiciLegenda)
              _capsula(c, testo: '${infoTurno(c).etichetta} · ${infoTurno(c).descrizione}'),
          ],
        ),
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Chiudi'),
        ),
      ),
    );
  }

  Widget _capsula(String codice, {String? testo, double fontSize = 13}) {
    final col = _coloreTurno(codice);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: coloreIOS(codice).withValues(alpha: _scuro ? 0.22 : 0.18),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        testo ?? etichettaCapsula(codice),
        maxLines: 1,
        overflow: TextOverflow.fade,
        softWrap: false,
        style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600, color: col),
      ),
    );
  }

  // Pulsante "a pillola" in vetro scuro, come in iOS.
  Widget _pillola({required Widget child, VoidCallback? onTap, EdgeInsets? padding}) {
    // Vetro "finto" senza sfocatura: stesso aspetto, molto più leggero.
    return Material(
      color: _vetro,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Impostazioni.istanza,
      builder: (context, _) => _costruisci(context),
    );
  }

  Widget _costruisci(BuildContext context) {
    final oggi = DateTime.now();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _scuro ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: _sfondo,
        body: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // ---- barra in alto ----
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
                    child: Row(children: [
                      _pillola(
                        onTap: () => Navigator.of(context).pop(),
                        padding: const EdgeInsets.fromLTRB(10, 10, 18, 10),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(CupertinoIcons.chevron_back, color: _testo, size: 26),
                          const SizedBox(width: 4),
                          Text('2027',
                              style: TextStyle(
                                  color: _testo, fontSize: 21, fontWeight: FontWeight.w500)),
                        ]),
                      ),
                      const Spacer(),
                      _pillola(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            onPressed: _mostraLegenda,
                            icon: Icon(CupertinoIcons.list_bullet,
                                color: _testo, size: 24),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(context).push(CupertinoPageRoute(
                                builder: (_) =>
                                    TrovaGiornoPage(squadraIniziale: widget.squadra))),
                            icon: Icon(CupertinoIcons.search,
                                color: _testo, size: 24),
                          ),
                        ]),
                      ),
                    ]),
                  ),
                  // ---- L M M G V S D ----
                  Container(
                    padding: const EdgeInsets.only(top: 4, bottom: 6),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: _linea, width: 0.6)),
                    ),
                    child: Row(children: [
                      for (int i = 0; i < 7; i++)
                        Expanded(
                          child: Center(
                            child: Text(giorniBrevi[i],
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: i >= 5 ? _grigio : _testo)),
                          ),
                        ),
                    ]),
                  ),
                  // ---- mesi ----
                  Expanded(
                    child: ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.only(bottom: 120),
                      itemCount: 12,
                      itemBuilder: (_, k) => _mese(k + 1, oggi),
                    ),
                  ),
                ],
              ),
            ),
            // ---- pulsanti in basso ----
            Positioned(
              left: 24,
              bottom: 30,
              child: _pillola(
                onTap: _oggi,
                padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
                child: Text('Oggi',
                    style: TextStyle(color: _testo, fontSize: 19, fontWeight: FontWeight.w500)),
              ),
            ),
            Positioned(
              right: 24,
              bottom: 30,
              child: _pillola(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Text('Squadra ${widget.squadra}',
                    style: TextStyle(
                        color: _scuro ? oroChiaro : const Color(0xFF8A6A1F),
                        fontSize: 17,
                        fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mese(int mese, DateTime oggi) {
    final inizio = DateTime(2027, mese, 1).weekday - 1;
    final nGiorni = giorniNelMese(mese);
    final righe = _settimaneNelMese(mese);
    final meseCorrente = oggi.year == 2027 && oggi.month == mese;

    return SizedBox(
      height: _altezzaMese(mese),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: altezzaTitolo,
            child: Padding(
              padding: const EdgeInsets.only(left: 18, bottom: 6),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(nomiMesi[mese - 1],
                    style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: meseCorrente ? const Color(0xFFFF3B30) : _testo)),
              ),
            ),
          ),
          for (int r = 0; r < righe; r++)
            SizedBox(
              height: altezzaRiga,
              child: Row(children: [
                for (int c = 0; c < 7; c++)
                  Expanded(child: _giorno(mese, r * 7 + c - inizio + 1, nGiorni, c, oggi)),
              ]),
            ),
        ],
      ),
    );
  }

  Widget _giorno(int mese, int giorno, int nGiorni, int colonna, DateTime oggi) {
    if (giorno < 1 || giorno > nGiorni) return const SizedBox.expand();
    final d = DateTime(2027, mese, giorno);
    final codice = turni[indiceGiorno(d)];
    final eOggi = oggi.year == 2027 && oggi.month == mese && oggi.day == giorno;
    final weekend = colonna >= 5;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _mostraGiorno(d),
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: _linea, width: 0.6)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Column(
          children: [
            const SizedBox(height: 6),
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: eOggi
                  ? const BoxDecoration(color: Color(0xFFFF453A), shape: BoxShape.circle)
                  : null,
              child: Text('$giorno',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: eOggi ? FontWeight.w700 : FontWeight.w500,
                      color: eOggi
                          ? Colors.white
                          : weekend
                              ? _grigio
                              : _testo)),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: Center(child: _capsula(codice, fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }
}
