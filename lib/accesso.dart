import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'comune.dart';
import 'impostazioni.dart';
import 'main.dart' show HomePage;

class AccessoPage extends StatefulWidget {
  const AccessoPage({super.key});

  @override
  State<AccessoPage> createState() => _AccessoPageState();
}

class _AccessoPageState extends State<AccessoPage> with SingleTickerProviderStateMixin {
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _focusPass = FocusNode();
  bool _errore = false;
  bool _nascosta = true;
  bool _domandaFatta = false;

  // Animazione di entrata della pagina (elementi che salgono e compaiono).
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..forward();

  /// Fa comparire [child] tra [inizio] e [fine] (0–1), salendo di [dy] pixel.
  Widget _entrata(double inizio, double fine, Widget child, {double dy = 26, bool zoom = false}) {
    final curva = CurvedAnimation(
      parent: _anim,
      curve: Interval(inizio, fine, curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: curva,
      child: child,
      builder: (_, c) {
        final v = curva.value;
        return Opacity(
          opacity: v,
          child: Transform.translate(
            offset: Offset(0, (1 - v) * dy),
            child: zoom ? Transform.scale(scale: 0.6 + 0.4 * v, child: c) : c,
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _anim.dispose();
    _user.dispose();
    _pass.dispose();
    _focusPass.dispose();
    super.dispose();
  }

  /// Toccando un campo, se l'accesso rapido è attivo, propone i dati salvati.
  Future<void> _proponiDatiSalvati() async {
    final imp = Impostazioni.istanza;
    if (!imp.accessoRapido || _domandaFatta) return;
    _domandaFatta = true;
    FocusScope.of(context).unfocus();
    final si = await showCupertinoDialog<bool>(
      context: context,
      builder: (c) => CupertinoAlertDialog(
        title: const Text('Accesso rapido'),
        content: const Text('Vuoi effettuare l\'accesso con i dati salvati?'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('No'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Accedi'),
          ),
        ],
      ),
    );
    if (si == true) {
      _user.text = imp.username;
      _pass.text = imp.password;
      _entra();
    }
  }

  void _entra() {
    final imp = Impostazioni.istanza;
    if (_user.text.trim() == imp.username && _pass.text == imp.password) {
      HapticFeedback.lightImpact();
      // Il salvataggio nel telefono si propone solo dal cambio password.
      TextInput.finishAutofillContext(shouldSave: false);
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 650),
          // Se mancano squadra o mansione, prima si completa il profilo.
          pageBuilder: (_, _, _) =>
              profiloCompleto ? const HomePage() : const ProfiloInizialePage(dopo: HomePage()),
          transitionsBuilder: (_, a, _, child) {
            final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
            return FadeTransition(
              opacity: c,
              child: ScaleTransition(
                scale: Tween(begin: 0.92, end: 1.0).animate(c),
                child: child,
              ),
            );
          },
        ),
      );
    } else {
      HapticFeedback.heavyImpact();
      setState(() => _errore = true);
      _pass.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(children: [
          Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 60),
            child: Column(
              children: [
                _entrata(0.0, 0.45,
                    const IconaOro(icona: CupertinoIcons.lock_fill, lato: 84), zoom: true),
                const SizedBox(height: 20),
                _entrata(0.15, 0.55, const Text('Turni 2027',
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: marrone))),
                const SizedBox(height: 6),
                _entrata(0.22, 0.62, const Text('Accedi per continuare',
                    style: TextStyle(fontSize: 16, color: Color(0xFF6B5D50)))),
                const SizedBox(height: 32),
                _entrata(0.32, 0.75, AutofillGroup(
                  onDisposeAction: AutofillContextAction.cancel,
                  child: CorniceOro(
                  child: Column(children: [
                    CupertinoTextField(
                      controller: _user,
                      placeholder: 'Username',
                      keyboardType: TextInputType.text,
                      autofillHints: const [AutofillHints.username],
                      onTap: _proponiDatiSalvati,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      padding: const EdgeInsets.all(16),
                      decoration: null,
                      prefix: const Padding(
                        padding: EdgeInsets.only(left: 14),
                        child: Icon(CupertinoIcons.person, color: Color(0xFF6B5D50)),
                      ),
                      onChanged: (_) => setState(() => _errore = false),
                      onSubmitted: (_) => _focusPass.requestFocus(),
                    ),
                    const Divider(height: 1, indent: 48, color: Color(0x66C9A23F)),
                    CupertinoTextField(
                      controller: _pass,
                      focusNode: _focusPass,
                      placeholder: 'Password',
                      obscureText: _nascosta,
                      autofillHints: const [AutofillHints.password],
                      onTap: _proponiDatiSalvati,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.done,
                      padding: const EdgeInsets.all(16),
                      decoration: null,
                      prefix: const Padding(
                        padding: EdgeInsets.only(left: 14),
                        child: Icon(CupertinoIcons.lock, color: Color(0xFF6B5D50)),
                      ),
                      suffix: GestureDetector(
                        onTap: () => setState(() => _nascosta = !_nascosta),
                        child: Padding(
                          padding: const EdgeInsets.only(right: 14),
                          child: Icon(
                              _nascosta ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
                              color: const Color(0xFF6B5D50)),
                        ),
                      ),
                      onChanged: (_) => setState(() => _errore = false),
                      onSubmitted: (_) => _entra(),
                    ),
                  ]),
                ))),
                SizedBox(
                  height: 36,
                  child: _errore
                      ? const Center(
                          child: Text('Username o password errati',
                              style: TextStyle(color: Color(0xFFFF3B30), fontSize: 15)),
                        )
                      : null,
                ),
                _entrata(0.45, 0.85, SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: BottoneOro(
                    testo: 'Accedi',
                    icona: CupertinoIcons.arrow_right_circle_fill,
                    principale: true,
                    onTap: _entra,
                  ),
                )),
              ],
            ),
          ),
        ),
          // Firma in fondo alla pagina
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _entrata(0.65, 1.0, const _Firma(), dy: 12),
            ),
          ),
        ]),
      ),
    );
  }
}

/// "Designed by Antonio Lavopa" in oro, con due piccole linee ai lati.
class _Firma extends StatelessWidget {
  const _Firma();

  @override
  Widget build(BuildContext context) {
    Widget linea() => Container(
          width: 28,
          height: 1.2,
          decoration: const BoxDecoration(gradient: gradienteOro),
        );
    return Row(mainAxisSize: MainAxisSize.min, children: [
      linea(),
      const SizedBox(width: 10),
      ShaderMask(
        // oro più scuro: si legge bene sul fondo tortora
        shaderCallback: (r) => const LinearGradient(
          colors: [Color(0xFF6E5214), Color(0xFF9C7420), Color(0xFF6E5214)],
        ).createShader(r),
        child: const Text(
          'Designed by Antonio Lavopa',
          style: TextStyle(
            fontSize: 13,
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.1,
            color: Colors.white,
          ),
        ),
      ),
      const SizedBox(width: 10),
      linea(),
    ]);
  }
}
