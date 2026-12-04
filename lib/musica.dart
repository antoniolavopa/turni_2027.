import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Musica di sottofondo: "We Wish You a Merry Christmas" (melodia
/// tradizionale) in versione carillon, in loop. Si può spegnere e
/// la scelta resta salvata.
class Musica extends ChangeNotifier with WidgetsBindingObserver {
  Musica._() {
    WidgetsBinding.instance.addObserver(this);
  }
  static final Musica istanza = Musica._();
  static const _chiave = 'musica_attiva';

  final AudioPlayer _player = AudioPlayer();
  bool attiva = true;
  bool _avviata = false;

  Future<void> avvia() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      attiva = prefs.getBool(_chiave) ?? true;
      notifyListeners();
      if (_avviata) return;
      _avviata = true;
      // Rispetta il tasto silenzioso e non interrompe altra musica.
      await _player.setAudioContext(AudioContextConfig(
        respectSilence: true,
        focus: AudioContextConfigFocus.mixWithOthers,
      ).build());
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.setVolume(0.45);
      if (attiva) await _player.play(AssetSource('audio/natale.m4a'));
    } catch (_) {}
  }

  Future<void> cambia() async {
    attiva = !attiva;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_chiave, attiva);
    try {
      if (attiva) {
        await _player.play(AssetSource('audio/natale.m4a'));
      } else {
        await _player.pause();
      }
    } catch (_) {}
  }

  // In sottofondo la musica si ferma, al ritorno riparte.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_avviata) return;
    try {
      if (state == AppLifecycleState.resumed) {
        if (attiva) _player.resume();
      } else if (state == AppLifecycleState.paused ||
          state == AppLifecycleState.inactive ||
          state == AppLifecycleState.hidden) {
        _player.pause();
      }
    } catch (_) {}
  }
}
