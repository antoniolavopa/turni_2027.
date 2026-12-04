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

class _AccessoPageState extends State<AccessoPage> {
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _focusPass = FocusNode();
  bool _errore = false;
  bool _nascosta = true;
  bool _domandaFatta = false;

  @override
  void dispose() {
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
      // Il telefono può proporre di salvare i dati nel suo gestore password.
      TextInput.finishAutofillContext(shouldSave: true);
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, _, _) => const HomePage(),
          transitionsBuilder: (_, a, _, child) =>
              FadeTransition(opacity: a, child: child),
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
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              children: [
                const IconaOro(icona: CupertinoIcons.lock_fill, lato: 84),
                const SizedBox(height: 20),
                const Text('Turni 2027',
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: marrone)),
                const SizedBox(height: 6),
                const Text('Accedi per continuare',
                    style: TextStyle(fontSize: 16, color: Color(0xFF6B5D50))),
                const SizedBox(height: 32),
                AutofillGroup(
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
                )),
                SizedBox(
                  height: 36,
                  child: _errore
                      ? const Center(
                          child: Text('Username o password errati',
                              style: TextStyle(color: Color(0xFFFF3B30), fontSize: 15)),
                        )
                      : null,
                ),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: BottoneOro(
                    testo: 'Accedi',
                    icona: CupertinoIcons.arrow_right_circle_fill,
                    principale: true,
                    onTap: _entra,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
