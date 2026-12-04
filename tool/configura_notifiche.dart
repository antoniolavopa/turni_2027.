// Configura Android e iOS per le notifiche del timer mensa.
// Da eseguire UNA volta, dalla cartella del progetto, dopo "flutter create":
//
//   dart run tool/configura_notifiche.dart
//
// Si può rilanciare senza problemi: se una modifica c'è già, la salta.

import 'dart:io';

void main() {
  var ok = true;
  ok &= _gradle();
  ok &= _manifest();
  ok &= _appDelegate();
  stdout.writeln(ok
      ? '\nFatto. Ora: flutter clean  e poi  flutter run'
      : '\nAlcuni file non sono stati trovati: guarda i messaggi sopra.');
}

const _marcatore = 'turni2027-notifiche';

bool _gradle() {
  final kts = File('android/app/build.gradle.kts');
  final groovy = File('android/app/build.gradle');
  if (kts.existsSync()) {
    var s = kts.readAsStringSync();
    if (s.contains('isCoreLibraryDesugaringEnabled')) {
      stdout.writeln('✓ build.gradle.kts già configurato');
      return true;
    }
    s = s.replaceFirst('compileOptions {',
        'compileOptions {\n        isCoreLibraryDesugaringEnabled = true // $_marcatore');
    s = s.replaceFirst('compileSdk = flutter.compileSdkVersion',
        'compileSdk = maxOf(flutter.compileSdkVersion, 36)');
    s = s.replaceFirst('minSdk = flutter.minSdkVersion',
        'minSdk = maxOf(flutter.minSdkVersion, 24)');
    s += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4") // $_marcatore\n}\n';
    kts.writeAsStringSync(s);
    stdout.writeln('✓ android/app/build.gradle.kts aggiornato');
    return true;
  }
  if (groovy.existsSync()) {
    var s = groovy.readAsStringSync();
    if (s.contains('coreLibraryDesugaringEnabled')) {
      stdout.writeln('✓ build.gradle già configurato');
      return true;
    }
    s = s.replaceFirst('compileOptions {',
        'compileOptions {\n        coreLibraryDesugaringEnabled true // $_marcatore');
    s = s.replaceFirst('compileSdk = flutter.compileSdkVersion',
        'compileSdk = Math.max(flutter.compileSdkVersion, 36)');
    s = s.replaceFirst('minSdk = flutter.minSdkVersion',
        'minSdk = Math.max(flutter.minSdkVersion, 24)');
    s += "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4' // $_marcatore\n}\n";
    groovy.writeAsStringSync(s);
    stdout.writeln('✓ android/app/build.gradle aggiornato');
    return true;
  }
  stderr.writeln('✗ Non trovo android/app/build.gradle(.kts): hai fatto "flutter create"?');
  return false;
}

bool _manifest() {
  final f = File('android/app/src/main/AndroidManifest.xml');
  if (!f.existsSync()) {
    stderr.writeln('✗ Non trovo AndroidManifest.xml');
    return false;
  }
  var s = f.readAsStringSync();
  if (s.contains(_marcatore)) {
    stdout.writeln('✓ AndroidManifest.xml già configurato');
    return true;
  }
  const permessi = '''
    <!-- $_marcatore -->
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.VIBRATE"/>
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
    <uses-permission android:name="android.permission.USE_EXACT_ALARM"/>
    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" android:maxSdkVersion="32"/>
''';
  const ricevitori = '''
        <!-- $_marcatore -->
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
''';
  final iApp = s.indexOf('<application');
  final iFine = s.lastIndexOf('</application>');
  if (iApp < 0 || iFine < 0) {
    stderr.writeln('✗ AndroidManifest.xml non ha il formato atteso');
    return false;
  }
  s = s.substring(0, iFine) + ricevitori + '    ' + s.substring(iFine);
  s = s.substring(0, iApp) + permessi.trimLeft() + '    ' + s.substring(iApp);
  f.writeAsStringSync(s);
  stdout.writeln('✓ AndroidManifest.xml aggiornato');
  return true;
}

bool _appDelegate() {
  final f = File('ios/Runner/AppDelegate.swift');
  if (!f.existsSync()) {
    stderr.writeln('✗ Non trovo ios/Runner/AppDelegate.swift');
    return false;
  }
  var s = f.readAsStringSync();
  if (s.contains('UNUserNotificationCenter.current().delegate')) {
    stdout.writeln('✓ AppDelegate.swift già configurato');
    return true;
  }
  final i = s.indexOf('-> Bool {');
  if (i < 0) {
    stderr.writeln('✗ AppDelegate.swift non ha il formato atteso');
    return false;
  }
  final dopo = i + '-> Bool {'.length;
  s = '${s.substring(0, dopo)}\n    UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate // $_marcatore${s.substring(dopo)}';
  if (!s.contains('import UserNotifications')) {
    s = s.replaceFirst('import UIKit', 'import UIKit\nimport UserNotifications');
  }
  f.writeAsStringSync(s);
  stdout.writeln('✓ ios/Runner/AppDelegate.swift aggiornato');
  return true;
}
