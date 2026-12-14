import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'comune.dart';

/// Elenco di aggiornamenti, novità e correzioni dell'app.
/// Per aggiungerne uno nuovo: metti una nuova voce IN CIMA alla lista.
class Versione {
  final String numero;
  final String data;
  final List<String> novita;
  final List<String> correzioni;
  const Versione(this.numero, this.data, {this.novita = const [], this.correzioni = const []});
}

const List<Versione> storicoVersioni = [
  Versione('1.11', '7 dicembre 2026', novita: [
    'Widget per la schermata Home di Android e iPhone',
    'Widget calendario: misura media con la settimana, misura grande con il mese e il nome del turno sotto ogni giorno',
    'Widget mensa: tocca "Avvia" e parte il timer di 30 minuti',
    'Nuova voce "Widget" nelle impostazioni, con le istruzioni e (su Android) il bottone per aggiungerli',
    'Menu riorganizzato con la barra in basso: Turni, Ore e paga, Altro',
    'Riquadro "Oggi" in home con il turno di oggi e di domani',
    'Mensa e fumata in due riquadri con il tempo che scende quando sono in corso',
    'Pagina "Ore e paga" con ferie, ROL, conto ore ed ex festività sempre a vista',
  ], correzioni: [
    'Profilo al primo accesso non più obbligatorio: puoi scegliere solo la squadra, solo la mansione o saltare',
    'Home: tolto il riquadro "Oggi", restano il conto per Natale e "Visualizza calendario"',
    'Busta paga: il PDF di analisi viene salvato in Documenti anche se manca il font; se non riesce, l\'app mostra il motivo',
    'Busta paga: corretto l\'errore "The character is not supported by the font" che bloccava il PDF su iPhone',
    'iPhone: all\'apertura dell\'app i widget vengono ridisegnati, così dopo un aggiornamento non resta la versione vecchia',
    'Passaggio tra le pagine più fluido: la pagina nuova non si sovrappone più in trasparenza a quella vecchia',
    'Nuove mansioni: MAXX e Controllo molding',
    'Widget calendario: frecce ‹ › per vedere le settimane e i mesi successivi, e "↺ Oggi" per tornare a oggi',
    'Widget settimana: sotto ogni giorno il nome del turno (Mattina, Pomeriggio, Notte, Riposo…)',
  ]),
  Versione('1.10', '7 dicembre 2026', novita: [
    'Esamina busta paga crea un PDF di analisi con grafica: riepilogo, dal lordo al netto con frecce, tasse, ore e ferie, tutte le voci spiegate',
    'Nuova cartella Documenti nelle impostazioni, con i PDF da aprire o eliminare',
  ], correzioni: [
    'Lettore busta paga: letta correttamente la riga "Fondi" e l\'ulteriore detrazione (cuneo fiscale)',
  ]),
  Versione('1.9', '7 dicembre 2026', novita: [
    'Profilo nelle impostazioni: mansione (S1E, Krupp, Regolatore, Carrellista) e tua squadra',
    '"Visualizza calendario" si apre direttamente sulla tua squadra',
    'Nel calendario tocca "Squadra" per guardare la turnazione delle altre squadre',
    'Esamina busta paga: legge il PDF e spiega ogni voce',
    'Ferie, ROL, conto ore ed ex festività salvati nel profilo e in "Ore e ferie"',
    'Al primo accesso l\'app chiede mansione e squadra se non sono ancora impostate',
  ]),
  Versione('1.8', '5 dicembre 2026', novita: [
    'Animazione di entrata nella pagina di accesso e passaggio alla home con dissolvenza e zoom',
    'Firma "Designed by Antonio Lavopa" nella pagina di accesso',
    'Pagina "Novità e aggiornamenti" (questa)',
    'Accesso rapido attivo di default quando salvi i dati',
  ], correzioni: [
    'App più veloce: calendario, neve e cambio pagina più fluidi',
    'Cambio username: nessuna domanda, solo "Cambio eseguito con successo"',
    'Cambio password: chiede se salvare i dati di accesso',
    'Tolto l\'interruttore "Accesso rapido" dalle impostazioni',
  ]),
  Versione('1.7', '4 dicembre 2026', novita: [
    'Cambia username (vecchio, nuovo, conferma)',
  ], correzioni: [
    'Sabato e domenica liberi: scritto "Riposo" al posto di "Libero" (colore giallo invariato)',
  ]),
  Versione('1.6', '4 dicembre 2026', novita: [
    'Impostazioni con la rotellina in home',
    'Tema del calendario chiaro (bianco) o scuro (nero)',
    'Cambia password: almeno 8 caratteri e un numero',
    'Accesso con i dati salvati toccando un campo di accesso',
    'Cambio turno: squadre a riposo in un giorno, con 2 giorni prima e 2 dopo',
    'Bottone "Controlla ore e ferie" (in sviluppo)',
  ]),
  Versione('1.5', '3 dicembre 2026', novita: [
    'Calendario in stile app Calendario di iPhone, con capsule colorate dei turni',
    'Pulsanti "Oggi", "‹ 2027", legenda e ricerca nel calendario',
  ]),
  Versione('1.4', '3 dicembre 2026', novita: [
    'Grafica grigio tortora con bordi dorati',
    'Neve leggera che scende',
    'Musica "We Wish You a Merry Christmas" con tasto per disattivarla',
    'Contatore in tempo reale dei giorni che mancano a Natale',
  ]),
  Versione('1.3', '3 dicembre 2026', novita: [
    'Schermata di accesso con username e password',
  ]),
  Versione('1.2', '3 dicembre 2026', novita: [
    'Notifiche della mensa anche con app chiusa o telefono bloccato',
    'Timer fumata da 10 minuti',
  ], correzioni: [
    'I timer si azzerano da soli a fine pausa o premendo OK / Ferma',
  ]),
  Versione('1.1', '3 dicembre 2026', novita: [
    'Trova un giorno: turno e posizione (es. "Seconda mattina su 4")',
    'Timer mensa da 30 minuti con avviso 5 minuti prima',
  ]),
  Versione('1.0', '3 dicembre 2026', novita: [
    'Calendario turni 2027 di tutte le 15 squadre',
    'Scelta della squadra e calendario da lunedì a domenica',
  ], correzioni: [
    'Squadra AS, 30 ottobre: corretto in primo turno',
  ]),
];

class NovitaPage extends StatelessWidget {
  const NovitaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barraTortora('Novità e aggiornamenti'),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        itemCount: storicoVersioni.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (_, i) => _SchedaVersione(v: storicoVersioni[i], ultima: i == 0),
      ),
    );
  }
}

class _SchedaVersione extends StatelessWidget {
  final Versione v;
  final bool ultima;
  const _SchedaVersione({required this.v, required this.ultima});

  @override
  Widget build(BuildContext context) {
    return CorniceOro(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: marrone, borderRadius: BorderRadius.circular(10)),
            child: Text('v${v.numero}',
                style: const TextStyle(color: oroChiaro, fontWeight: FontWeight.w800, fontSize: 15)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(v.data, style: const TextStyle(fontSize: 14, color: Color(0xFF6B5D50))),
          ),
          if (ultima)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: const Color(0xFF2E7D4F), borderRadius: BorderRadius.circular(8)),
              child: const Text('ATTUALE',
                  style: TextStyle(color: avorio, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
        ]),
        if (v.novita.isNotEmpty) ...[
          const SizedBox(height: 10),
          _Sezione(icona: CupertinoIcons.sparkles, titolo: 'Novità', voci: v.novita),
        ],
        if (v.correzioni.isNotEmpty) ...[
          const SizedBox(height: 10),
          _Sezione(icona: CupertinoIcons.wrench_fill, titolo: 'Correzioni', voci: v.correzioni),
        ],
      ]),
    );
  }
}

class _Sezione extends StatelessWidget {
  final IconData icona;
  final String titolo;
  final List<String> voci;
  const _Sezione({required this.icona, required this.titolo, required this.voci});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icona, size: 16, color: oro),
        const SizedBox(width: 6),
        Text(titolo.toUpperCase(),
            style: const TextStyle(
                fontSize: 12, color: Color(0xFF6B5D50), fontWeight: FontWeight.w700, letterSpacing: 0.4)),
      ]),
      const SizedBox(height: 4),
      for (final t in voci)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(
              padding: EdgeInsets.only(top: 6, right: 8),
              child: Icon(Icons.circle, size: 6, color: oro),
            ),
            Expanded(child: Text(t, style: const TextStyle(fontSize: 15, color: marrone))),
          ]),
        ),
    ]);
  }
}
