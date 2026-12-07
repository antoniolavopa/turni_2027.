// Installa i widget Android di Turni 2027 (calendario settimana/mese e mensa).
// Da eseguire dalla cartella del progetto, dopo "flutter pub get":
//
//   dart run tool/configura_widget.dart
//
// Copia i file da widget_nativi/android dentro android/app/src/main
// e aggiunge i widget ad AndroidManifest.xml.
// Si può rilanciare: i file vengono ricopiati e il manifest non viene
// modificato due volte.
// I widget iPhone li aggiunge Codemagic (tool/aggiungi_widget_ios.rb).

import 'dart:io';

const _marcatore = 'turni2027-widget';
const _sorgente = 'widget_nativi/android';
const _principale = 'android/app/src/main';

void main() {
  final pacchetto = _trovaPacchetto();
  if (pacchetto == null) {
    stdout.writeln('\nNon ho installato nulla: guarda i messaggi sopra.');
    exitCode = 1;
    return;
  }
  var ok = _copiaRisorse();
  ok &= _copiaKotlin(pacchetto.$1, pacchetto.$2);
  ok &= _manifest(pacchetto.$1);
  stdout.writeln(ok
      ? '\nFatto. Ora: flutter clean  e poi  flutter run  (o flutter build apk --release)'
      : '\nAlcuni passaggi non sono riusciti: guarda i messaggi sopra.');
}

/// Cerca MainActivity.kt e ne legge il "package": restituisce (pacchetto, cartella).
(String, Directory)? _trovaPacchetto() {
  final radice = Directory('$_principale/kotlin');
  if (!radice.existsSync()) {
    stderr.writeln('✗ Non trovo $_principale/kotlin: hai fatto "flutter create"?');
    return null;
  }
  for (final e in radice.listSync(recursive: true)) {
    if (e is File && e.path.endsWith('MainActivity.kt')) {
      final riga = e
          .readAsLinesSync()
          .firstWhere((l) => l.trim().startsWith('package '), orElse: () => '');
      final p = riga.trim().replaceFirst('package ', '').replaceAll(';', '').trim();
      if (p.isEmpty) break;
      stdout.writeln('✓ Pacchetto dell\'app: $p');
      return (p, e.parent);
    }
  }
  stderr.writeln('✗ Non trovo MainActivity.kt');
  return null;
}

bool _copiaRisorse() {
  final res = Directory('$_sorgente/res');
  if (!res.existsSync()) {
    stderr.writeln('✗ Non trovo $_sorgente/res: copia anche la cartella widget_nativi');
    return false;
  }
  var n = 0;
  for (final e in res.listSync(recursive: true)) {
    if (e is! File) continue;
    final relativo = e.path.substring(res.path.length + 1).replaceAll('\\', '/');
    final dest = File('$_principale/res/$relativo');
    dest.parent.createSync(recursive: true);
    e.copySync(dest.path);
    n++;
  }
  stdout.writeln('✓ Copiate $n risorse grafiche dei widget');
  return true;
}

bool _copiaKotlin(String pacchetto, Directory cartella) {
  final kt = Directory('$_sorgente/kotlin');
  if (!kt.existsSync()) {
    stderr.writeln('✗ Non trovo $_sorgente/kotlin');
    return false;
  }
  var n = 0;
  for (final e in kt.listSync()) {
    if (e is! File || !e.path.endsWith('.kt')) continue;
    final nome = e.uri.pathSegments.last;
    final testo = e.readAsStringSync().replaceFirst('package PACCHETTO', 'package $pacchetto');
    File('${cartella.path}${Platform.pathSeparator}$nome').writeAsStringSync(testo);
    n++;
  }
  stdout.writeln('✓ Copiati $n file Kotlin accanto a MainActivity.kt');
  return true;
}

bool _manifest(String pacchetto) {
  final f = File('$_principale/AndroidManifest.xml');
  if (!f.existsSync()) {
    stderr.writeln('✗ Non trovo AndroidManifest.xml');
    return false;
  }
  var s = f.readAsStringSync();
  if (s.contains(_marcatore)) {
    stdout.writeln('✓ AndroidManifest.xml già configurato per i widget');
    return true;
  }
  String ricevitore(String classe, String etichetta, String info) => '''
        <receiver android:name="$pacchetto.$classe" android:label="$etichetta" android:exported="false">
            <intent-filter>
                <action android:name="android.appwidget.action.APPWIDGET_UPDATE"/>
            </intent-filter>
            <meta-data android:name="android.appwidget.provider" android:resource="@xml/$info"/>
        </receiver>
''';
  final blocco = '        <!-- $_marcatore -->\n'
      '${ricevitore('WidgetCalendarioSettimana', 'Turni – Settimana', 'widget_settimana_info')}'
      '${ricevitore('WidgetCalendarioMese', 'Turni – Mese', 'widget_mese_info')}'
      '${ricevitore('WidgetMensa', 'Mensa 30′', 'widget_mensa_info')}';
  final iFine = s.lastIndexOf('</application>');
  if (iFine < 0) {
    stderr.writeln('✗ AndroidManifest.xml non ha il formato atteso');
    return false;
  }
  s = '${s.substring(0, iFine)}$blocco    ${s.substring(iFine)}';
  f.writeAsStringSync(s);
  stdout.writeln('✓ AndroidManifest.xml: aggiunti i 3 widget');
  return true;
}
