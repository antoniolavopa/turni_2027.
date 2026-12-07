# Turni 2027 – app Flutter

Squadre incluse (dal Verbale 3/12/2026, Allegato 2):
- Tre turni: AS, AO, BS, BO, CS, CO, DS, DO, ES
- Due turni: AS-12, AO-12, BS-12
- Centrale: AS-C, AO-C, BS-C

## Funzioni
- Visualizza calendario: scegli la squadra e vedi tutto il 2027, una riga per settimana (lun–dom).
- Trova un giorno: scegli la squadra, scorri giorno e mese, premi Visualizza.
  Ti dice il turno e a che punto sei (es. "Seconda mattina (su 4)", "Primo giorno di riposo (su 2)").
- Timer mensa (30 min): notifica quando mancano 5 minuti e alla fine.
- Timer fumata (10 min): notifica alla fine.
  Le notifiche arrivano anche con app in sottofondo, chiusa o telefono bloccato.
  Finito il tempo (o premendo OK / Ferma) il timer si azzera: il giorno dopo si riparte da capo.

- Grafica: sfondo grigio tortora, icone e bottoni con bordi dorati, neve leggera che scende e si scioglie.
- Contatore dei giorni che mancano a Natale (in home, si aggiorna ogni secondo).
- Musica: "We Wish You a Merry Christmas" (melodia tradizionale, versione carillon) in loop.
  Il bottone con la nota in alto a destra della home la spegne o la riaccende.
  Rispetta il tasto silenzioso dell'iPhone e si ferma quando l'app va in sottofondo.

## Come metterla nel tuo progetto (Windows + VS Code)
1. In un terminale:  `flutter create turni_2027`
2. Copia dentro la cartella appena creata, sovrascrivendo:
   - `pubspec.yaml`
   - la cartella `lib/` (main.dart, comune.dart, trova_giorno.dart, timer_mensa.dart, turni_data.dart)
   - la cartella `test/`
   - la cartella `tool/`
   - la cartella `assets/` (contiene la musica)
3. `flutter pub get`
4. Configura le notifiche (una volta sola):
   `dart run tool/configura_notifiche.dart`
   Modifica da solo: android/app/build.gradle.kts, AndroidManifest.xml
   e ios/Runner/AppDelegate.swift.
   (Se l'avevi già lanciato con la versione precedente, non serve rilanciarlo.)
5. `flutter clean` e poi prova: `flutter run`

Al primo avvio del timer il telefono chiede il permesso per le notifiche: tocca Consenti.
Serve Flutter 3.38 o più recente (`flutter --version`, se serve `flutter upgrade`).

### Se la notifica non arriva
- iPhone: Impostazioni > Notifiche > Turni 2027 > Consenti notifiche.
  Con "Full immersion/Non disturbare" attivo le notifiche vengono silenziate.
- Android: Impostazioni > App > Turni 2027 > Notifiche attive;
  e in Batteria scegli "Senza restrizioni" (alcuni Samsung/Xiaomi bloccano le app in sottofondo).

## Esportare
- Android (APK): `flutter build apk --release`
  → file in `build/app/outputs/flutter-apk/app-release.apk`
- iPhone (IPA): `flutter build ipa` funziona solo su un Mac con Xcode
  (oppure con un servizio cloud tipo Codemagic) e serve un account Apple Developer.

## Modificare i turni
Tutti i turni stanno in `lib/turni_data.dart`: una riga per squadra,
365 codici separati da spazio, dal 1 gennaio al 31 dicembre 2027.
