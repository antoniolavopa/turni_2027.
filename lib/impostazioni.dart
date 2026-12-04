import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'comune.dart';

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

  bool temaScuro = true;
  String username = usernameIniziale;
  String password = passwordIniziale;
  bool accessoRapido = false;

  Future<void> carica() async {
    try {
      final p = await SharedPreferences.getInstance();
      temaScuro = p.getBool(_kTema) ?? true;
      username = p.getString(_kUsername) ?? usernameIniziale;
      password = p.getString(_kPassword) ?? passwordIniziale;
      accessoRapido = p.getBool(_kAccessoRapido) ?? false;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> impostaTema(bool scuro) async {
    temaScuro = scuro;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kTema, scuro);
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
            const _Titoletto('ACCOUNT'),
            CorniceOro(
              child: _Riga(
                icona: CupertinoIcons.person_crop_circle,
                testo: 'Cambia username',
                onTap: () => Navigator.of(context).push(
                    CupertinoPageRoute(builder: (_) => const CambiaUsernamePage())),
              ),
            ),
            const SizedBox(height: 12),
            CorniceOro(
              child: _Riga(
                icona: CupertinoIcons.lock_rotation,
                testo: 'Cambia password',
                onTap: () => Navigator.of(context).push(
                    CupertinoPageRoute(builder: (_) => const CambiaPasswordPage())),
              ),
            ),
            const SizedBox(height: 12),
            CorniceOro(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Row(children: [
                  const Icon(CupertinoIcons.person_crop_circle_badge_checkmark, color: oro),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text('Accesso rapido con i dati salvati',
                        style: TextStyle(fontSize: 16, color: marrone)),
                  ),
                  CupertinoSwitch(
                    value: imp.accessoRapido,
                    activeTrackColor: const Color(0xFF34C759),
                    onChanged: (v) => imp.impostaAccessoRapido(v),
                  ),
                ]),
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
    await salvaDatiAccesso(context, 'Password cambiata');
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

/// Attiva l'accesso rapido, chiede al telefono di salvare i dati
/// (Portachiavi su iPhone, Gestore password Google su Android) e avvisa.
Future<void> salvaDatiAccesso(BuildContext context, String titolo) async {
  final imp = Impostazioni.istanza;
  await imp.impostaAccessoRapido(true);
  TextInput.finishAutofillContext(shouldSave: true);
  if (!context.mounted) return;
  await showCupertinoDialog<void>(
    context: context,
    builder: (c) => CupertinoAlertDialog(
      title: Text(titolo),
      content: Text('Dati di accesso aggiornati e salvati.\n\n'
          'Username: ${imp.username}\n\n'
          'La prossima volta, toccando un campo di accesso, potrai entrare con i dati salvati.'),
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
  // campo nascosto con la password attuale: serve al gestore password
  final _pass = TextEditingController(text: Impostazioni.istanza.password);
  String? _errore;

  @override
  void dispose() {
    _vecchio.dispose();
    _nuovo.dispose();
    _conferma.dispose();
    _pass.dispose();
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
    await salvaDatiAccesso(context, 'Username cambiato');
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
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          children: [
            Offstage(
              child: TextField(
                controller: _pass,
                obscureText: true,
                autofillHints: const [AutofillHints.password],
              ),
            ),
            CorniceOro(
              child: Column(children: [
                _campo(_vecchio, 'Vecchio username', const []),
                const Divider(height: 1, color: Color(0x66C9A23F)),
                _campo(_nuovo, 'Nuovo username', const [AutofillHints.username]),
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
