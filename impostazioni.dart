import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'comune.dart';
import 'documenti.dart';
import 'widget_casa.dart';

/// Impostazioni salvate nel telefono: tema del calendario, password
/// e accesso rapido con i dati salvati.
class Impostazioni extends ChangeNotifier {
  Impostazioni._();
  static final Impostazioni istanza = Impostazioni._();

  static const String usernameIniziale = '1111';
  static const String passwordIniziale = 'alpine';

  static const _kTema = 'tema_scuro';
  static const _kUsername = 'username_app';
  static const _kPassword = 'password_app';
  static const _kAccessoRapido = 'accesso_rapido';
  static const _kMansione = 'profilo_mansione';
  static const _kSquadra = 'profilo_squadra';
  static const _kProfiloChiesto = 'profilo_chiesto';
  static const _kSaldi = 'profilo_saldi'; // ferie;rol;contoOre;exFest;periodo

  static const List<String> mansioni = [
    'S1E',
    'Krupp',
    'MAXX',
    'Regolatore',
    'Carrellista',
    'Controllo molding',
  ];

  bool temaScuro = true;
  String username = usernameIniziale;
  String password = passwordIniziale;
  bool accessoRapido = false;

  // ---- profilo ----
  String? mansione;
  String? squadraProfilo;
  bool profiloChiesto = false; // la pagina del profilo è già stata mostrata
  double? saldoFerie, saldoRol, saldoContoOre, saldoExFest; // in ore
  String? saldiPeriodo; // es. "01/2026"

  bool get haSaldi => saldiPeriodo != null;

  Future<void> carica() async {
    try {
      final p = await SharedPreferences.getInstance();
      temaScuro = p.getBool(_kTema) ?? true;
      username = p.getString(_kUsername) ?? usernameIniziale;
      password = p.getString(_kPassword) ?? passwordIniziale;
      accessoRapido = p.getBool(_kAccessoRapido) ?? false;
      mansione = p.getString(_kMansione);
      squadraProfilo = p.getString(_kSquadra);
      profiloChiesto = p.getBool(_kProfiloChiesto) ?? false;
      final saldi = p.getString(_kSaldi);
      if (saldi != null) {
        final v = saldi.split(';');
        if (v.length == 5) {
          saldoFerie = double.tryParse(v[0]);
          saldoRol = double.tryParse(v[1]);
          saldoContoOre = double.tryParse(v[2]);
          saldoExFest = double.tryParse(v[3]);
          saldiPeriodo = v[4];
        }
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> impostaTema(bool scuro) async {
    temaScuro = scuro;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kTema, scuro);
  }

  Future<void> impostaMansione(String m) async {
    mansione = m;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_kMansione, m);
  }

  Future<void> segnaProfiloChiesto() async {
    profiloChiesto = true;
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kProfiloChiesto, true);
  }

  Future<void> impostaSquadraProfilo(String sq) async {
    squadraProfilo = sq;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_kSquadra, sq);
    WidgetCasa.aggiorna(); // il widget calendario segue la squadra del profilo
  }

  Future<void> impostaSaldi({
    required double? ferie,
    required double? rol,
    required double? contoOre,
    required double? exFest,
    required String periodo,
  }) async {
    saldoFerie = ferie;
    saldoRol = rol;
    saldoContoOre = contoOre;
    saldoExFest = exFest;
    saldiPeriodo = periodo;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    String f(double? x) => x?.toString() ?? '';
    await p.setString(_kSaldi, '${f(ferie)};${f(rol)};${f(contoOre)};${f(exFest)};$periodo');
  }

  Future<void> impostaUsername(String nuovo) async {
    username = nuovo;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_kUsername, nuovo);
  }

  /// Almeno 3 caratteri, senza spazi.
  static String? controllaUsername(String u) {
    if (u.length < 3) return 'Lo username deve avere almeno 3 caratteri';
    if (u.contains(' ')) return 'Lo username non può contenere spazi';
    return null;
  }

  Future<void> impostaPassword(String nuova) async {
    password = nuova;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_kPassword, nuova);
  }

  Future<void> impostaAccessoRapido(bool attivo) async {
    accessoRapido = attivo;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kAccessoRapido, attivo);
  }

  /// Almeno 8 caratteri e almeno un numero.
  static String? controllaPassword(String p) {
    if (p.length < 8) return 'La password deve avere almeno 8 caratteri';
    if (!RegExp(r'[0-9]').hasMatch(p)) return 'La password deve contenere almeno un numero';
    return null;
  }
}

// ---------------------------------------------------------------------------
// Pagina Impostazioni
// ---------------------------------------------------------------------------

class ImpostazioniPage extends StatelessWidget {
  const ImpostazioniPage({super.key});

  @override
  Widget build(BuildContext context) {
    final imp = Impostazioni.istanza;
    return Scaffold(
      appBar: barraTortora('Impostazioni'),
      body: AnimatedBuilder(
        animation: imp,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          children: [
            const _Titoletto('PROFILO'),
            CorniceOro(
              child: Column(children: [
                _RigaValore(
                  icona: CupertinoIcons.wrench_fill,
                  testo: 'Mansione',
                  valore: imp.mansione ?? 'Da scegliere',
                  onTap: () => Navigator.of(context).push(
                      RottaTortora(builder: (_) => const SceltaMansionePage())),
                ),
                const Divider(height: 1, indent: 52, color: Color(0x66C9A23F)),
                _RigaValore(
                  icona: CupertinoIcons.person_3_fill,
                  testo: 'Tua squadra',
                  valore: imp.squadraProfilo ?? 'Da scegliere',
                  onTap: () => Navigator.of(context).push(
                      RottaTortora(builder: (_) => const SceltaSquadraProfiloPage())),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            const SaldiOreCard(),
            const SizedBox(height: 12),
            CorniceOro(
              child: ValueListenableBuilder<int>(
                valueListenable: Documenti.cambiamenti,
                builder: (context, _, _) => FutureBuilder(
                  future: Documenti.elenco(),
                  builder: (context, snap) => _RigaValore(
                    icona: CupertinoIcons.folder_fill,
                    testo: 'Documenti',
                    valore: '${snap.data?.length ?? ''}',
                    onTap: () => Navigator.of(context).push(
                        RottaTortora(builder: (_) => const DocumentiPage())),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            CorniceOro(
              child: _Riga(
                icona: CupertinoIcons.square_grid_2x2_fill,
                testo: 'Widget',
                onTap: () => Navigator.of(context).push(
                    RottaTortora(builder: (_) => const WidgetPage())),
              ),
            ),
            const SizedBox(height: 24),
            const _Titoletto('ACCOUNT'),
            CorniceOro(
              child: _Riga(
                icona: CupertinoIcons.person_crop_circle,
                testo: 'Cambia username',
                onTap: () => Navigator.of(context).push(
                    RottaTortora(builder: (_) => const CambiaUsernamePage())),
              ),
            ),
            const SizedBox(height: 12),
            CorniceOro(
              child: _Riga(
                icona: CupertinoIcons.lock_rotation,
                testo: 'Cambia password',
                onTap: () => Navigator.of(context).push(
                    RottaTortora(builder: (_) => const CambiaPasswordPage())),
              ),
            ),
            const SizedBox(height: 24),
            const _Titoletto('TEMA DEL CALENDARIO'),
            CorniceOro(
              child: Column(children: [
                _SceltaTema(
                  icona: CupertinoIcons.sun_max_fill,
                  testo: 'Tema chiaro',
                  sottotitolo: 'Sfondo bianco, più leggibile',
                  scelto: !imp.temaScuro,
                  onTap: () => imp.impostaTema(false),
                ),
                const Divider(height: 1, indent: 52, color: Color(0x66C9A23F)),
                _SceltaTema(
                  icona: CupertinoIcons.moon_fill,
                  testo: 'Tema scuro',
                  sottotitolo: 'Sfondo nero, come ora',
                  scelto: imp.temaScuro,
                  onTap: () => imp.impostaTema(true),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _Titoletto extends StatelessWidget {
  final String testo;
  const _Titoletto(this.testo);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
        child: Text(testo,
            style: const TextStyle(fontSize: 13, color: Color(0xFF6B5D50), letterSpacing: 0.3)),
      );
}

class _Riga extends StatelessWidget {
  final IconData icona;
  final String testo;
  final VoidCallback onTap;
  const _Riga({required this.icona, required this.testo, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            child: Row(children: [
              Icon(icona, color: oro),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(testo, style: const TextStyle(fontSize: 16, color: marrone))),
              const Icon(CupertinoIcons.chevron_forward, color: Color(0xFF6B5D50), size: 18),
            ]),
          ),
        ),
      );
}

class _RigaValore extends StatelessWidget {
  final IconData icona;
  final String testo;
  final String valore;
  final VoidCallback onTap;
  const _RigaValore(
      {required this.icona, required this.testo, required this.valore, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            child: Row(children: [
              Icon(icona, color: oro),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(testo, style: const TextStyle(fontSize: 16, color: marrone))),
              Text(valore,
                  style: const TextStyle(
                      fontSize: 16, color: Color(0xFF8A6A1F), fontWeight: FontWeight.w700)),
              const SizedBox(width: 6),
              const Icon(CupertinoIcons.chevron_forward, color: Color(0xFF6B5D50), size: 18),
            ]),
          ),
        ),
      );
}

class _SceltaTema extends StatelessWidget {
  final IconData icona;
  final String testo;
  final String sottotitolo;
  final bool scelto;
  final VoidCallback onTap;
  const _SceltaTema(
      {required this.icona,
      required this.testo,
      required this.sottotitolo,
      required this.scelto,
      required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Icon(icona, color: oro),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(testo, style: const TextStyle(fontSize: 16, color: marrone)),
                  Text(sottotitolo,
                      style: const TextStyle(fontSize: 13, color: Color(0xFF6B5D50))),
                ]),
              ),
              if (scelto)
                const Icon(CupertinoIcons.checkmark_alt, color: Color(0xFF34C759), size: 26),
            ]),
          ),
        ),
      );
}

// ---------------------------------------------------------------------------
// Cambia password
// ---------------------------------------------------------------------------

class CambiaPasswordPage extends StatefulWidget {
  const CambiaPasswordPage({super.key});
  @override
  State<CambiaPasswordPage> createState() => _CambiaPasswordPageState();
}

class _CambiaPasswordPageState extends State<CambiaPasswordPage> {
  final _vecchia = TextEditingController();
  final _nuova = TextEditingController();
  final _conferma = TextEditingController();
  final _utente = TextEditingController(text: Impostazioni.istanza.username);
  String? _errore;
  bool _nascoste = true;

  @override
  void dispose() {
    _vecchia.dispose();
    _nuova.dispose();
    _conferma.dispose();
    _utente.dispose();
    super.dispose();
  }

  Future<void> _salva() async {
    final imp = Impostazioni.istanza;
    String? e;
    if (_vecchia.text != imp.password) {
      e = 'La vecchia password non è corretta';
    } else {
      e = Impostazioni.controllaPassword(_nuova.text);
      if (e == null && _nuova.text != _conferma.text) e = 'Le due nuove password non coincidono';
    }
    if (e != null) {
      HapticFeedback.heavyImpact();
      setState(() => _errore = e);
      return;
    }
    await imp.impostaPassword(_nuova.text);
    if (!mounted) return;
    await chiediSalvataggioPassword(context);
    if (mounted) Navigator.of(context).pop();
  }

  Widget _campo(TextEditingController c, String placeholder, List<String> hints,
          {TextInputAction azione = TextInputAction.next}) =>
      CupertinoTextField(
        controller: c,
        placeholder: placeholder,
        obscureText: _nascoste,
        autocorrect: false,
        enableSuggestions: false,
        autofillHints: hints,
        textInputAction: azione,
        padding: const EdgeInsets.all(16),
        decoration: null,
        style: const TextStyle(color: marrone),
        onChanged: (_) => setState(() => _errore = null),
        onSubmitted: azione == TextInputAction.done ? (_) => _salva() : null,
      );

  @override
  Widget build(BuildContext context) {
    final regolaOk = Impostazioni.controllaPassword(_nuova.text) == null;
    return Scaffold(
      appBar: barraTortora('Cambia password'),
      body: AutofillGroup(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          children: [
            // campo nascosto con lo username, serve al gestore password
            Offstage(
              child: TextField(
                controller: _utente,
                autofillHints: const [AutofillHints.username],
              ),
            ),
            CorniceOro(
              child: Column(children: [
                _campo(_vecchia, 'Vecchia password', const [AutofillHints.password]),
                const Divider(height: 1, color: Color(0x66C9A23F)),
                _campo(_nuova, 'Nuova password', const [AutofillHints.newPassword]),
                const Divider(height: 1, color: Color(0x66C9A23F)),
                _campo(_conferma, 'Ripeti nuova password', const [AutofillHints.newPassword],
                    azione: TextInputAction.done),
              ]),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Icon(regolaOk ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.info_circle,
                  size: 18, color: regolaOk ? const Color(0xFF2E7D4F) : const Color(0xFF6B5D50)),
              const SizedBox(width: 6),
              const Expanded(
                child: Text('Almeno 8 caratteri e almeno un numero (es. turni2027)',
                    style: TextStyle(fontSize: 14, color: Color(0xFF6B5D50))),
              ),
            ]),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(() => _nascoste = !_nascoste),
                icon: Icon(_nascoste ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
                    color: marrone, size: 20),
                label: Text(_nascoste ? 'Mostra password' : 'Nascondi password',
                    style: const TextStyle(color: marrone)),
              ),
            ),
            SizedBox(
              height: 30,
              child: _errore == null
                  ? null
                  : Center(
                      child: Text(_errore!,
                          style: const TextStyle(color: Color(0xFFB3261E), fontSize: 15))),
            ),
            BottoneOro(
              testo: 'Salva nuova password',
              icona: CupertinoIcons.checkmark_shield_fill,
              principale: true,
              onTap: _salva,
            ),
          ],
        ),
      ),
    );
  }
}


// ---------------------------------------------------------------------------
// Salvataggio automatico dei nuovi dati di accesso
// ---------------------------------------------------------------------------

/// Dopo il cambio password chiede se salvare i dati di accesso.
/// Se sì: la prossima volta, toccando un campo di accesso, l'app propone
/// di entrare con i dati salvati, e il telefono può salvarli nel suo
/// gestore password (Portachiavi su iPhone, Google su Android).
Future<void> chiediSalvataggioPassword(BuildContext context) async {
  final imp = Impostazioni.istanza;
  final salva = await showCupertinoDialog<bool>(
    context: context,
    builder: (c) => CupertinoAlertDialog(
      title: const Text('Password cambiata'),
      content: const Text('Vuoi salvare i dati di accesso?\n'
          'La prossima volta, toccando un campo di accesso, potrai entrare con i dati salvati.'),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('No'),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Salva'),
        ),
      ],
    ),
  );
  await imp.impostaAccessoRapido(salva == true);
  if (salva == true) TextInput.finishAutofillContext(shouldSave: true);
}

/// Messaggio semplice di conferma.
Future<void> mostraSuccesso(BuildContext context, String titolo, String testo) async {
  HapticFeedback.lightImpact();
  await showCupertinoDialog<void>(
    context: context,
    builder: (c) => CupertinoAlertDialog(
      title: Text('✅  $titolo'),
      content: Text('Cambio eseguito con successo.\n$testo'),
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

// ---------------------------------------------------------------------------
// Cambia username
// ---------------------------------------------------------------------------

class CambiaUsernamePage extends StatefulWidget {
  const CambiaUsernamePage({super.key});
  @override
  State<CambiaUsernamePage> createState() => _CambiaUsernamePageState();
}

class _CambiaUsernamePageState extends State<CambiaUsernamePage> {
  final _vecchio = TextEditingController();
  final _nuovo = TextEditingController();
  final _conferma = TextEditingController();
  String? _errore;

  @override
  void dispose() {
    _vecchio.dispose();
    _nuovo.dispose();
    _conferma.dispose();
    super.dispose();
  }

  Future<void> _salva() async {
    final imp = Impostazioni.istanza;
    final nuovo = _nuovo.text.trim();
    String? e;
    if (_vecchio.text.trim() != imp.username) {
      e = 'Il vecchio username non è corretto';
    } else {
      e = Impostazioni.controllaUsername(nuovo);
      if (e == null && nuovo != _conferma.text.trim()) e = 'I due nuovi username non coincidono';
    }
    if (e != null) {
      HapticFeedback.heavyImpact();
      setState(() => _errore = e);
      return;
    }
    await imp.impostaUsername(nuovo);
    if (!mounted) return;
    await mostraSuccesso(context, 'Username cambiato', 'Nuovo username: ${imp.username}');
    if (mounted) Navigator.of(context).pop();
  }

  Widget _campo(TextEditingController c, String placeholder, List<String> hints,
          {TextInputAction azione = TextInputAction.next}) =>
      CupertinoTextField(
        controller: c,
        placeholder: placeholder,
        autocorrect: false,
        enableSuggestions: false,
        autofillHints: hints,
        textInputAction: azione,
        padding: const EdgeInsets.all(16),
        decoration: null,
        style: const TextStyle(color: marrone),
        onChanged: (_) => setState(() => _errore = null),
        onSubmitted: azione == TextInputAction.done ? (_) => _salva() : null,
      );

  @override
  Widget build(BuildContext context) {
    final regolaOk = Impostazioni.controllaUsername(_nuovo.text.trim()) == null;
    return Scaffold(
      appBar: barraTortora('Cambia username'),
      body: AutofillGroup(
        // Cambio username: nessuna proposta di salvataggio dal telefono.
        onDisposeAction: AutofillContextAction.cancel,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          children: [
            CorniceOro(
              child: Column(children: [
                _campo(_vecchio, 'Vecchio username', const []),
                const Divider(height: 1, color: Color(0x66C9A23F)),
                _campo(_nuovo, 'Nuovo username', const []),
                const Divider(height: 1, color: Color(0x66C9A23F)),
                _campo(_conferma, 'Conferma nuovo username', const [],
                    azione: TextInputAction.done),
              ]),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Icon(regolaOk ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.info_circle,
                  size: 18, color: regolaOk ? const Color(0xFF2E7D4F) : const Color(0xFF6B5D50)),
              const SizedBox(width: 6),
              const Expanded(
                child: Text('Almeno 3 caratteri, senza spazi (lettere e numeri)',
                    style: TextStyle(fontSize: 14, color: Color(0xFF6B5D50))),
              ),
            ]),
            SizedBox(
              height: 40,
              child: _errore == null
                  ? null
                  : Center(
                      child: Text(_errore!,
                          style: const TextStyle(color: Color(0xFFB3261E), fontSize: 15))),
            ),
            BottoneOro(
              testo: 'Salva nuovo username',
              icona: CupertinoIcons.checkmark_shield_fill,
              principale: true,
              onTap: _salva,
            ),
          ],
        ),
      ),
    );
  }
}


// ---------------------------------------------------------------------------
// Profilo: saldi ore (dall'ultima busta paga esaminata)
// ---------------------------------------------------------------------------

String formattaOre(double? v) {
  if (v == null) return '–';
  final s = v.abs().toStringAsFixed(2).replaceAll('.', ',');
  return '${v < 0 ? '−' : ''}$s h';
}

String nomePeriodo(String? periodo) {
  if (periodo == null) return '';
  final p = periodo.split('/');
  final m = int.tryParse(p.first) ?? 0;
  return m >= 1 && m <= 12 ? '${nomiMesi[m - 1]} ${p.last}' : periodo;
}

/// Riquadro con Ferie, ROL, Conto ore ed Ex festività (in ore).
class SaldiOreCard extends StatelessWidget {
  const SaldiOreCard({super.key});

  @override
  Widget build(BuildContext context) {
    final imp = Impostazioni.istanza;
    return AnimatedBuilder(
      animation: imp,
      builder: (context, _) => CorniceOro(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(CupertinoIcons.clock_fill, color: oro, size: 20),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('Ore e ferie',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: marrone)),
            ),
            if (imp.haSaldi)
              Text('busta ${nomePeriodo(imp.saldiPeriodo)}',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF6B5D50))),
          ]),
          const SizedBox(height: 10),
          if (!imp.haSaldi)
            const Text(
                'Nessun dato: usa "Esamina busta paga" e i saldi verranno salvati qui.',
                style: TextStyle(fontSize: 14, color: Color(0xFF6B5D50)))
          else
            Row(children: [
              _tile('Ferie', imp.saldoFerie),
              _tile('ROL', imp.saldoRol),
              _tile('Conto ore', imp.saldoContoOre),
              _tile('Ex fest.', imp.saldoExFest),
            ]),
        ]),
      ),
    );
  }

  Widget _tile(String nome, double? v) => Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: (v ?? 0) < 0 ? const Color(0xFFFBE3E1) : const Color(0xFFEFE7DA),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(children: [
            Text(nome, style: const TextStyle(fontSize: 11, color: Color(0xFF6B5D50))),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(formattaOre(v),
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: (v ?? 0) < 0 ? const Color(0xFFB3261E) : marrone)),
            ),
          ]),
        ),
      );
}

// ---------------------------------------------------------------------------
// Scelta mansione
// ---------------------------------------------------------------------------

class SceltaMansionePage extends StatefulWidget {
  const SceltaMansionePage({super.key});
  @override
  State<SceltaMansionePage> createState() => _SceltaMansionePageState();
}

class _SceltaMansionePageState extends State<SceltaMansionePage> {
  String? scelta = Impostazioni.istanza.mansione;

  static const Map<String, IconData> icone = {
    'S1E': CupertinoIcons.gear_alt,
    'Krupp': CupertinoIcons.hammer,
    'Regolatore': CupertinoIcons.slider_horizontal_3,
    'Carrellista': CupertinoIcons.cube_box,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barraTortora('Mansione'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          const _Titoletto('SCEGLI LA TUA MANSIONE'),
          for (final m in Impostazioni.mansioni) ...[
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => scelta = m);
              },
              child: CorniceOro(
                colore: scelta == m ? marrone : avorio,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Row(children: [
                  Icon(icone[m], color: scelta == m ? oroChiaro : oro),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(m,
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: scelta == m ? avorio : marrone)),
                  ),
                  if (scelta == m)
                    const Icon(CupertinoIcons.checkmark_alt_circle_fill, color: oroChiaro),
                ]),
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 12),
          BottoneOro(
            testo: 'Conferma mansione',
            icona: CupertinoIcons.checkmark_shield_fill,
            principale: true,
            onTap: scelta == null
                ? null
                : () async {
                    await Impostazioni.istanza.impostaMansione(scelta!);
                    if (!context.mounted) return;
                    await mostraSuccesso(context, 'Mansione assegnata', 'La tua mansione: $scelta');
                    if (context.mounted) Navigator.of(context).pop();
                  },
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Scelta squadra del profilo (predefinita)
// ---------------------------------------------------------------------------

class SceltaSquadraProfiloPage extends StatefulWidget {
  const SceltaSquadraProfiloPage({super.key});
  @override
  State<SceltaSquadraProfiloPage> createState() => _SceltaSquadraProfiloPageState();
}

class _SceltaSquadraProfiloPageState extends State<SceltaSquadraProfiloPage> {
  String? scelta = Impostazioni.istanza.squadraProfilo;

  Widget _gruppo(String titolo, List<String> squadre) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Titoletto(titolo),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final s in squadre)
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => scelta = s);
                },
                child: SizedBox(
                  width: 100,
                  height: 54,
                  child: CorniceOro(
                    colore: scelta == s ? marrone : avorio,
                    child: Center(
                      child: Text(s,
                          style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: scelta == s ? oroChiaro : marrone)),
                    ),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 18),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barraTortora('Tua squadra'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          _gruppo('TRE TURNI', squadreTreTurni),
          _gruppo('DUE TURNI', squadreDueTurni),
          _gruppo('CENTRALE', squadreCentrale),
          const Text(
              'La squadra confermata diventa quella predefinita: "Visualizza calendario" '
              'si aprirà direttamente sui suoi turni.',
              style: TextStyle(fontSize: 14, color: Color(0xFF6B5D50))),
          const SizedBox(height: 16),
          BottoneOro(
            testo: scelta == null ? 'Scegli una squadra' : 'Conferma squadra $scelta',
            icona: CupertinoIcons.checkmark_shield_fill,
            principale: true,
            onTap: scelta == null
                ? null
                : () async {
                    await Impostazioni.istanza.impostaSquadraProfilo(scelta!);
                    if (!context.mounted) return;
                    await mostraSuccesso(
                        context, 'Squadra assegnata', 'Squadra predefinita: $scelta');
                    if (context.mounted) Navigator.of(context).pop();
                  },
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Profilo iniziale facoltativo: dopo l'accesso, una volta sola, se mancano
// squadra o mansione. Si può scegliere solo una delle due, o saltare.
// ---------------------------------------------------------------------------

bool get profiloCompleto =>
    Impostazioni.istanza.profiloChiesto ||
    (Impostazioni.istanza.squadraProfilo != null && Impostazioni.istanza.mansione != null);

class ProfiloInizialePage extends StatefulWidget {
  /// Pagina da aprire quando il profilo è completo (la home).
  final Widget dopo;
  const ProfiloInizialePage({super.key, required this.dopo});
  @override
  State<ProfiloInizialePage> createState() => _ProfiloInizialePageState();
}

class _ProfiloInizialePageState extends State<ProfiloInizialePage> {
  String? mansione = Impostazioni.istanza.mansione;
  String? squadra = Impostazioni.istanza.squadraProfilo;

  Widget _pillola(String testo, bool sel, VoidCallback onTap, {double larghezza = 100}) =>
      GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: SizedBox(
          width: larghezza,
          height: 50,
          child: CorniceOro(
            colore: sel ? marrone : avorio,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(testo,
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: sel ? oroChiaro : marrone)),
                ),
              ),
            ),
          ),
        ),
      );

  Future<void> _conferma() async {
    final imp = Impostazioni.istanza;
    if (mansione != null) await imp.impostaMansione(mansione!);
    if (squadra != null) await imp.impostaSquadraProfilo(squadra!);
    await imp.segnaProfiloChiesto();
    if (!mounted) return;
    HapticFeedback.lightImpact();
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 600),
      pageBuilder: (_, _, _) => widget.dopo,
      transitionsBuilder: (_, a, _, child) {
        final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: c,
          child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(c), child: child),
        );
      },
    ));
  }

  @override
  Widget build(BuildContext context) {
    final qualcosa = mansione != null || squadra != null;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
          children: [
            const Center(child: IconaOro(icona: CupertinoIcons.person_crop_circle_fill, lato: 76)),
            const SizedBox(height: 14),
            const Text('Completa il tuo profilo',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: marrone)),
            const SizedBox(height: 6),
            const Text('Facoltativo: puoi sceglierne uno, tutti e due o nessuno. '
                'Potrai cambiarli quando vuoi dalle Impostazioni.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: Color(0xFF6B5D50))),
            const SizedBox(height: 22),
            const _Titoletto('1 · LA TUA MANSIONE'),
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (final m in Impostazioni.mansioni)
                _pillola(m, mansione == m, () => setState(() => mansione = mansione == m ? null : m),
                    larghezza: 160),
            ]),
            const SizedBox(height: 22),
            const _Titoletto('2 · LA TUA SQUADRA'),
            for (final gruppo in [squadreTreTurni, squadreDueTurni, squadreCentrale]) ...[
              Wrap(spacing: 10, runSpacing: 10, children: [
                for (final s in gruppo) _pillola(s, squadra == s, () => setState(() => squadra = squadra == s ? null : s)),
              ]),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 18),
            BottoneOro(
              testo: qualcosa ? 'Conferma e continua' : 'Continua senza scegliere',
              icona: qualcosa ? CupertinoIcons.checkmark_shield_fill : CupertinoIcons.arrow_right,
              principale: true,
              onTap: _conferma,
            ),
            const SizedBox(height: 10),
            const Text('Tocca di nuovo una scelta per toglierla.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Color(0xFF6B5D50))),
          ],
        ),
      ),
    );
  }
}
