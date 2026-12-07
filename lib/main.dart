import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'accesso.dart';
import 'busta_paga.dart';
import 'cambio_turno.dart';
import 'comune.dart';
import 'impostazioni.dart';
import 'musica.dart';
import 'natale.dart';
import 'neve.dart';
import 'notifiche.dart';
import 'novita.dart';
import 'timer_mensa.dart';
import 'documenti.dart';
import 'trova_giorno.dart';
import 'widget_casa.dart';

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
  // Widget della schermata Home: dati aggiornati e tocchi ("Avvia" mensa).
  WidgetCasa.inizia();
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
// Schermata iniziale: barra in basso con 3 pagine (Turni, Ore e paga, Altro)
// ---------------------------------------------------------------------------

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _pagina = 0;

  @override
  void initState() {
    super.initState();
    Musica.istanza.avvia();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _pagina,
          children: const [_PaginaTurni(), _PaginaOrePaga(), _PaginaAltro()],
        ),
      ),
      bottomNavigationBar: _BarraInBasso(
        scelta: _pagina,
        onScegli: (i) {
          if (i != _pagina) HapticFeedback.selectionClick();
          setState(() => _pagina = i);
        },
      ),
    );
  }
}

void _apriPagina(BuildContext context, Widget pagina) =>
    Navigator.of(context).push(CupertinoPageRoute(builder: (_) => pagina));

class _BarraInBasso extends StatelessWidget {
  final int scelta;
  final ValueChanged<int> onScegli;
  const _BarraInBasso({required this.scelta, required this.onScegli});

  static const _voci = [
    (CupertinoIcons.calendar, 'Turni'),
    (CupertinoIcons.clock_fill, 'Ore e paga'),
    (CupertinoIcons.sparkles, 'Altro'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: avorio,
        border: Border(top: BorderSide(color: oro, width: 2)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 58,
          child: Row(children: [
            for (var i = 0; i < _voci.length; i++)
              Expanded(
                child: InkWell(
                  onTap: () => onScegli(i),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(_voci[i].$1,
                        size: 24, color: i == scelta ? const Color(0xFF8A6A1F) : const Color(0xFF8A7D70)),
                    const SizedBox(height: 3),
                    Text(_voci[i].$2,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: i == scelta ? FontWeight.w800 : FontWeight.w500,
                          color: i == scelta ? const Color(0xFF8A6A1F) : const Color(0xFF8A7D70),
                        )),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

// ---- Pagina 1: Turni ------------------------------------------------------

class _PaginaTurni extends StatelessWidget {
  const _PaginaTurni();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Column(children: [
        Row(children: [
          IconButton(
            tooltip: 'Impostazioni',
            onPressed: () => _apriPagina(context, const ImpostazioniPage()),
            icon: const Icon(CupertinoIcons.gear_alt_fill, color: marrone, size: 28),
          ),
          const Spacer(),
          AnimatedBuilder(
            animation: Musica.istanza,
            builder: (_, _) => IconButton(
              tooltip: 'Musica',
              onPressed: Musica.istanza.cambia,
              icon: Icon(
                Musica.istanza.attiva ? CupertinoIcons.music_note_2 : CupertinoIcons.speaker_slash_fill,
                color: marrone,
              ),
            ),
          ),
        ]),
        const IconaOro(icona: CupertinoIcons.calendar, lato: 64),
        const SizedBox(height: 10),
        const Text('Turni 2027',
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: marrone)),
        const SizedBox(height: 2),
        AnimatedBuilder(
          animation: Impostazioni.istanza,
          builder: (_, _) {
            final imp = Impostazioni.istanza;
            final parti = [
              if (imp.squadraProfilo != null) 'Squadra ${imp.squadraProfilo}',
              if (imp.mansione != null) imp.mansione!,
            ];
            return Text(parti.isEmpty ? 'Calendari di squadra' : parti.join(' · '),
                style: const TextStyle(fontSize: 15, color: Color(0xFF6B5D50)));
          },
        ),
        const SizedBox(height: 14),
        const ContoNatale(),
        const SizedBox(height: 14),
        const _RiquadroOggi(),
        const SizedBox(height: 12),
        BottoneOro(
          testo: 'Visualizza calendario',
          icona: CupertinoIcons.calendar,
          principale: true,
          onTap: () {
            final sq = Impostazioni.istanza.squadraProfilo;
            _apriPagina(context, sq != null ? CalendarioPage(squadra: sq) : const SceltaSquadraPage());
          },
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: _Mattonella(
              icona: CupertinoIcons.search,
              testo: 'Trova un giorno',
              onTap: () => _apriPagina(context, const TrovaGiornoPage()),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _Mattonella(
              icona: CupertinoIcons.arrow_2_squarepath,
              testo: 'Cambio turno',
              onTap: () => _apriPagina(context, const CambioTurnoPage()),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _RiquadroTimer(timer: timerMensa, nome: 'MENSA')),
          const SizedBox(width: 12),
          Expanded(child: _RiquadroTimer(timer: timerFumata, nome: 'FUMATA')),
        ]),
        const SizedBox(height: 24),
      ]),
    );
  }
}

/// Turno di oggi e di domani della squadra del profilo.
class _RiquadroOggi extends StatelessWidget {
  const _RiquadroOggi();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Impostazioni.istanza,
      builder: (context, _) {
        final sq = Impostazioni.istanza.squadraProfilo;
        final ora = DateTime.now();
        String titolo = 'OGGI · ${nomiGiorni[ora.weekday - 1].toUpperCase()} ${ora.day} '
            '${nomiMesi[ora.month - 1].toUpperCase()}';
        String? codice;
        String frase;
        String? sotto;
        if (sq == null) {
          frase = 'Scegli la tua squadra nelle impostazioni';
        } else {
          final t = turniDi(sq);
          var i = indiceGiorno(ora);
          if (i < 0) {
            // Prima del 2027: mostra il primo giorno del calendario.
            titolo = '1° GENNAIO 2027 · ${nomiGiorni[DateTime(2027).weekday - 1].toUpperCase()}';
            i = 0;
            final mancano = DateTime.utc(2027).difference(DateTime.utc(ora.year, ora.month, ora.day)).inDays;
            sotto = 'Il calendario 2027 parte tra $mancano ${mancano == 1 ? 'giorno' : 'giorni'}';
          } else if (i >= t.length) {
            i = -1;
          }
          if (i < 0) {
            frase = 'Calendario 2027 terminato';
          } else {
            codice = t[i];
            frase = frasePosizione(t, i);
            if (frase.isEmpty) frase = infoTurno(codice).descrizione;
            if (sotto == null && i + 1 < t.length) {
              final d = frasePosizione(t, i + 1);
              sotto = 'Domani: ${d.isEmpty ? infoTurno(t[i + 1]).descrizione : d}';
            }
          }
        }
        return CorniceOro(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titolo,
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF8A6A1F), letterSpacing: 0.5)),
            const SizedBox(height: 6),
            Row(children: [
              if (codice != null) ...[
                Container(
                  constraints: const BoxConstraints(minWidth: 34),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: infoTurno(codice).sfondo,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: infoTurno(codice).testo.withValues(alpha: 0.4)),
                  ),
                  child: Text(infoTurno(codice).etichetta,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800, color: infoTurno(codice).testo)),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(frase,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: marrone)),
                  if (sotto != null)
                    Text(sotto, style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B5D50))),
                ]),
              ),
            ]),
          ]),
        );
      },
    );
  }
}

class _Mattonella extends StatelessWidget {
  final IconData icona;
  final String testo;
  final VoidCallback onTap;
  const _Mattonella({required this.icona, required this.testo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: CorniceOro(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _Quadretto(icona: icona),
          const SizedBox(height: 8),
          Text(testo, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: marrone)),
        ]),
      ),
    );
  }
}

class _Quadretto extends StatelessWidget {
  final IconData icona;
  const _Quadretto({required this.icona});
  @override
  Widget build(BuildContext context) => Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(color: marrone, borderRadius: BorderRadius.circular(9)),
        child: Icon(icona, size: 18, color: oroChiaro),
      );
}

/// Riquadro scuro della mensa / fumata: mostra il tempo, che scende quando è in corso.
class _RiquadroTimer extends StatelessWidget {
  final TimerPausa timer;
  final String nome;
  const _RiquadroTimer({required this.timer, required this.nome});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: timer,
      builder: (context, _) {
        final colori = timer.attivo
            ? (timer.quasiFinito
                ? const [Color(0xFFC0392B), Color(0xFF8E1F14)]
                : const [Color(0xFF3C9A63), Color(0xFF256B43)])
            : const [Color(0xFF5C4A3A), Color(0xFF3F3328)];
        return GestureDetector(
          onTap: () => _apriPagina(context, TimerPage(timer: timer)),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: colori, begin: Alignment.topCenter, end: Alignment.bottomCenter),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: oro, width: 2),
            ),
            child: Column(children: [
              Text(timer.attivo ? '$nome · IN CORSO' : nome,
                  style: const TextStyle(
                      fontSize: 11.5, fontWeight: FontWeight.w800, color: oroChiaro, letterSpacing: 0.4)),
              const SizedBox(height: 2),
              Text(formatta(timer.rimanente),
                  style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: avorio,
                      fontFeatures: [FontFeature.tabularFigures()])),
            ]),
          ),
        );
      },
    );
  }
}

// ---- Pagina 2: Ore e paga -------------------------------------------------

class _PaginaOrePaga extends StatelessWidget {
  const _PaginaOrePaga();

  @override
  Widget build(BuildContext context) {
    final imp = Impostazioni.istanza;
    return AnimatedBuilder(
      animation: imp,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
        children: [
          const _TitoloPagina('Ore e paga'),
          if (imp.haSaldi)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Text('Dalla busta di ${nomePeriodo(imp.saldiPeriodo)}',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF6B5D50))),
            ),
          if (!imp.haSaldi)
            const CorniceOro(
              padding: EdgeInsets.all(14),
              child: Text(
                  'Nessun saldo salvato: usa "Esamina busta paga" e ferie, ROL, conto ore '
                  'ed ex festività compariranno qui.',
                  style: TextStyle(fontSize: 14, color: marrone, height: 1.4)),
            )
          else
            GestureDetector(
              onTap: () => _apriPagina(context, const OreFeriePage()),
              child: Column(children: [
                Row(children: [
                  Expanded(child: _Saldo(lettera: 'F', nome: 'Ferie', valore: imp.saldoFerie)),
                  const SizedBox(width: 12),
                  Expanded(child: _Saldo(lettera: 'R', nome: 'ROL', valore: imp.saldoRol)),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: _Saldo(lettera: 'C', nome: 'Conto ore', valore: imp.saldoContoOre)),
                  const SizedBox(width: 12),
                  Expanded(child: _Saldo(lettera: 'X', nome: 'Ex festività', valore: imp.saldoExFest)),
                ]),
              ]),
            ),
          const _Sezione('BUSTA PAGA'),
          CorniceOro(
            child: Column(children: [
              _Voce(
                icona: CupertinoIcons.doc_text_search,
                testo: 'Esamina busta paga',
                onTap: () => _apriPagina(context, const BustaPagaPage()),
              ),
              const _Separatore(),
              ValueListenableBuilder<int>(
                valueListenable: Documenti.cambiamenti,
                builder: (context, _, _) => FutureBuilder(
                  future: Documenti.elenco(),
                  builder: (context, snap) => _Voce(
                    icona: CupertinoIcons.folder_fill,
                    testo: 'Documenti',
                    valore: '${snap.data?.length ?? ''}',
                    onTap: () => _apriPagina(context, const DocumentiPage()),
                  ),
                ),
              ),
              const _Separatore(),
              _Voce(
                icona: CupertinoIcons.info_circle_fill,
                testo: 'Cosa significano le ore',
                onTap: () => _apriPagina(context, const OreFeriePage()),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

class _Saldo extends StatelessWidget {
  final String lettera;
  final String nome;
  final double? valore;
  const _Saldo({required this.lettera, required this.nome, required this.valore});

  @override
  Widget build(BuildContext context) {
    final negativo = (valore ?? 0) < 0;
    return CorniceOro(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: marrone, borderRadius: BorderRadius.circular(8)),
          child: Text(lettera,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: oroChiaro)),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(formattaOre(valore),
              style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: negativo ? const Color(0xFFB3261E) : marrone)),
        ),
        Text(nome, style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B5D50))),
      ]),
    );
  }
}

// ---- Pagina 3: Altro ------------------------------------------------------

class _PaginaAltro extends StatelessWidget {
  const _PaginaAltro();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
      children: [
        const _TitoloPagina('Altro'),
        CorniceOro(
          child: Column(children: [
            _Voce(
              icona: CupertinoIcons.sparkles,
              testo: 'Novità e aggiornamenti',
              onTap: () => _apriPagina(context, const NovitaPage()),
            ),
            const _Separatore(),
            _Voce(
              icona: CupertinoIcons.square_grid_2x2_fill,
              testo: 'Widget',
              onTap: () => _apriPagina(context, const WidgetPage()),
            ),
            const _Separatore(),
            _Voce(
              icona: CupertinoIcons.gear_alt_fill,
              testo: 'Impostazioni',
              onTap: () => _apriPagina(context, const ImpostazioniPage()),
            ),
          ]),
        ),
        const SizedBox(height: 28),
        const Center(
          child: Text('Designed by Antonio Lavopa',
              style: TextStyle(fontSize: 13, color: Color(0xFF8A6A1F), fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}

// ---- Pezzi comuni delle pagine --------------------------------------------

class _TitoloPagina extends StatelessWidget {
  final String testo;
  const _TitoloPagina(this.testo);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
        child: Text(testo,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: marrone)),
      );
}

class _Sezione extends StatelessWidget {
  final String testo;
  const _Sezione(this.testo);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 22, 6, 8),
        child: Text(testo,
            style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF6B5D50), letterSpacing: 0.6)),
      );
}

class _Separatore extends StatelessWidget {
  const _Separatore();
  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, indent: 56, color: Color(0x66C9A23F));
}

class _Voce extends StatelessWidget {
  final IconData icona;
  final String testo;
  final String? valore;
  final VoidCallback onTap;
  const _Voce({required this.icona, required this.testo, this.valore, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(children: [
              _Quadretto(icona: icona),
              const SizedBox(width: 12),
              Expanded(
                child: Text(testo,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: marrone)),
              ),
              if (valore != null && valore!.isNotEmpty)
                Text(valore!, style: const TextStyle(fontSize: 15, color: Color(0xFF8A6A1F))),
              const SizedBox(width: 4),
              const Icon(CupertinoIcons.chevron_forward, color: Color(0xFF8A7D70), size: 18),
            ]),
          ),
        ),
      );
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
  late String squadra = widget.squadra;
  late List<String> turni = turniDi(squadra);

  /// Cambia la squadra mostrata (solo per guardare, il profilo non cambia).
  void _scegliSquadra() {
    final mia = Impostazioni.istanza.squadraProfilo;
    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Guarda la turnazione di'),
        actions: [
          for (final s in [...squadreTreTurni, ...squadreDueTurni, ...squadreCentrale])
            CupertinoActionSheetAction(
              isDefaultAction: s == squadra,
              onPressed: () {
                Navigator.pop(ctx);
                setState(() {
                  squadra = s;
                  turni = turniDi(s);
                });
              },
              child: Text(s == mia ? '$s  ★ la tua' : s),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Annulla'),
        ),
      ),
    );
  }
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
            '${nomiGiorni[d.weekday - 1]} ${d.day} ${nomiMesi[d.month - 1]} ${d.year} · $squadra',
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
                                    TrovaGiornoPage(squadraIniziale: squadra))),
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
                onTap: _scegliSquadra,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('Squadra $squadra',
                      style: TextStyle(
                          color: _scuro ? oroChiaro : const Color(0xFF8A6A1F),
                          fontSize: 17,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(width: 6),
                  Icon(CupertinoIcons.chevron_up_chevron_down,
                      size: 16, color: _scuro ? oroChiaro : const Color(0xFF8A6A1F)),
                ]),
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
