import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import 'comune.dart';
import 'documenti.dart';
import 'impostazioni.dart';
import 'pdf_busta_paga.dart';

// ===========================================================================
// LETTURA DEL PDF
// La busta paga viene letta SOLO sul telefono: non viene inviata a nessuno
// e non viene salvata. Si salvano solo i saldi di ferie, ROL, conto ore
// ed ex festività nel profilo.
// ===========================================================================

class VoceBusta {
  final String codice;
  final String descrizione;
  double? valore; // colonna "valori / imponibili"
  double? numero; // colonna "numeri / base calc." (ore, giorni, quantità)
  double? unitario; // colonna "comp. unitari" (€ per ora)
  double? trattenuta;
  double? competenza;
  VoceBusta(this.codice, this.descrizione);
}

class BustaPaga {
  String? azienda; // "Bridgestone Italia Manufacturing S.p.A."
  String? reparto;
  String? lavoratore; // "LAVOPA ANTONIO"
  String? dataPagamento; // "27.01.2026"
  String? periodo; // "01/2026"
  double? netto;
  double? totCompetenze;
  double? totTrattenute;
  double? contributiInps;
  double? fondi;
  double? irpef;
  double? ulterioreDetrazione; // taglio cuneo fiscale: riduce le tasse
  double? arrMesePrec, arrMeseCorr; // arrotondamenti del netto
  double? ferie, rol, contoOre, exFest;
  final List<VoceBusta> voci = [];
}

class _Parola {
  final String t;
  final double x0, x1, y; // x in proporzione alla larghezza pagina (0–1)
  _Parola(this.t, this.x0, this.x1, this.y);
}

final RegExp _soldi = RegExp(r'^-?[\d.]+,\d{2,5}-?$');
final RegExp _codice = RegExp(r'^[0-9A-Z]{4}$');

double _num(String s) {
  final neg = s.endsWith('-') || s.startsWith('-');
  final v = double.parse(s.replaceAll('-', '').replaceAll('.', '').replaceAll(',', '.'));
  return neg ? -v : v;
}

/// Legge la busta paga Bridgestone (formato PDF con testo).
BustaPaga leggiBustaPaga(List<int> bytes) {
  final doc = PdfDocument(inputBytes: bytes);
  try {
    final larghezza = doc.pages[0].size.width;
    final altezza = doc.pages[0].size.height;
    final righeTesto = PdfTextExtractor(doc).extractTextLines(startPageIndex: 0, endPageIndex: 0);
    final parole = <_Parola>[];
    for (final l in righeTesto) {
      for (final w in l.wordCollection) {
        final t = w.text.trim();
        if (t.isEmpty) continue;
        parole.add(_Parola(t, w.bounds.left / larghezza, w.bounds.right / larghezza,
            w.bounds.top + w.bounds.height / 2));
      }
    }
    // raggruppa in righe secondo la posizione verticale
    parole.sort((a, b) => a.y != b.y ? a.y.compareTo(b.y) : a.x0.compareTo(b.x0));
    final righe = <List<_Parola>>[];
    final yRighe = <double>[];
    for (final p in parole) {
      if (righe.isNotEmpty && (yRighe.last - p.y).abs() < 3) {
        righe.last.add(p);
      } else {
        righe.add([p]);
        yRighe.add(p.y);
      }
    }
    for (final r in righe) {
      r.sort((a, b) => a.x0.compareTo(b.x0));
    }

    final b = BustaPaga();
    final tutto = parole.map((p) => p.t).join(' ');
    b.periodo = RegExp(r'\b(\d{2}/\d{4})\b').firstMatch(tutto)?.group(1);
    b.dataPagamento =
        RegExp(r'Esecuzione\s+(\d{2}\.\d{2}\.\d{4})').firstMatch(tutto)?.group(1);
    // intestazione: azienda (in alto a sinistra), reparto, nome del lavoratore
    final azienda = parole
        .where((p) => p.y < altezza * 0.04 && p.x1 < 0.25)
        .map((p) => p.t)
        .join(' ');
    if (azienda.isNotEmpty) b.azienda = azienda;
    final intestReparto = parole.where((p) => p.t == 'Reparto').toList();
    if (intestReparto.isNotEmpty) {
      final h = intestReparto.first;
      final sotto = parole.where((p) =>
          p.y > h.y + 2 && p.y < h.y + 14 && p.x0 > h.x0 - 0.03 && p.x0 < h.x1 + 0.02);
      if (sotto.isNotEmpty) b.reparto = sotto.first.t;
    }
    final nome = parole
        .where((p) =>
            p.y > altezza * 0.05 &&
            p.y < altezza * 0.085 &&
            p.x0 > 0.52 &&
            p.x0 < 0.56 &&
            RegExp(r"^[A-ZÀ-Ü']+$").hasMatch(p.t))
        .map((p) => p.t)
        .join(' ');
    if (nome.isNotEmpty) b.lavoratore = nome;

    double? yPagare;
    for (var i = 0; i < righe.length; i++) {
      final r = righe[i];
      final primo = r.first;

      // ---- voci della busta (codice a 4 caratteri a sinistra) ----
      if (_codice.hasMatch(primo.t) && primo.x0 < 0.05 && r.length > 1) {
        final desc = r
            .skip(1)
            .where((p) => p.x0 > 0.1 && p.x0 < 0.42 && p.t != 'X')
            .map((p) => p.t)
            .join(' ');
        if (desc.isNotEmpty) {
          final v = VoceBusta(primo.t, desc);
          for (final p in r.skip(1)) {
            if (!_soldi.hasMatch(p.t) || p.x0 < 0.42) continue;
            final n = _num(p.t);
            if (p.x1 < 0.55) {
              v.valore = n;
            } else if (p.x1 < 0.65) {
              v.numero = n;
            } else if (p.x1 < 0.76) {
              v.unitario = n;
            } else if (p.x1 < 0.88) {
              v.trattenuta = n;
            } else {
              v.competenza = n;
            }
          }
          b.voci.add(v);
          continue;
        }
      }

      // ---- etichetta a sinistra (anche se scritta lettera per lettera) ----
      final etichetta = r.where((p) => p.x1 < 0.12).map((p) => p.t).join().toLowerCase();

      // ---- saldi ore: Ferie, R.O.L., Conto Ore, Ex Festiv. ----
      double? saldo() {
        final numeri = r.where((p) => _soldi.hasMatch(p.t) && p.x1 < 0.45).toList();
        final colSaldo = numeri.where((p) => p.x1 > 0.3).toList();
        if (colSaldo.isNotEmpty) return _num(colSaldo.last.t);
        return numeri.isNotEmpty ? _num(numeri.last.t) : null;
      }

      if (etichetta.startsWith('ferie')) b.ferie = saldo();
      if (etichetta.startsWith('r.o.l')) b.rol = saldo();
      if (etichetta.startsWith('contoore')) b.contoOre = saldo();
      if (etichetta.startsWith('exfestiv')) b.exFest = saldo();

      // ---- importo del mese di contributi, fondi, IRPEF ----
      double? importoTrattenute() {
        for (var j = i; j < righe.length && j <= i + 3; j++) {
          for (final p in righe[j]) {
            if (_soldi.hasMatch(p.t) && p.x1 > 0.78 && p.x1 < 0.88) return _num(p.t);
          }
        }
        return null;
      }

      if (etichetta.startsWith('contrib')) b.contributiInps = importoTrattenute();
      if (etichetta.startsWith('fondi')) b.fondi = importoTrattenute();
      if (etichetta.startsWith('irpef')) b.irpef = importoTrattenute();
      if (etichetta.startsWith('detraz') && b.ulterioreDetrazione == null) {
        for (var j = i; j < righe.length && j <= i + 3 && b.ulterioreDetrazione == null; j++) {
          for (final p in righe[j]) {
            if (_soldi.hasMatch(p.t) && p.x1 > 0.55 && p.x1 < 0.62) {
              b.ulterioreDetrazione = _num(p.t);
              break;
            }
          }
        }
      }

      // ---- arrotondamenti del netto ----
      if (r.any((p) => p.t == 'Arr.Mese.Prec.')) {
        for (var j = i + 1; j < righe.length && j <= i + 3; j++) {
          for (final p in righe[j]) {
            if (!_soldi.hasMatch(p.t)) continue;
            if (p.x0 > 0.74 && p.x0 < 0.86) b.arrMesePrec = _num(p.t);
            if (p.x0 > 0.86) b.arrMeseCorr = _num(p.t);
          }
          if (b.arrMesePrec != null) break;
        }
      }

      // ---- totali ----
      if (r.any((p) => p.t == 'TOT.TRATTENUTE')) {
        for (var j = i + 1; j < righe.length && j <= i + 3; j++) {
          for (final p in righe[j]) {
            if (!_soldi.hasMatch(p.t)) continue;
            if (p.x0 > 0.74 && p.x0 < 0.86) b.totTrattenute = _num(p.t);
            if (p.x0 > 0.86) b.totCompetenze = _num(p.t);
          }
          if (b.totTrattenute != null) break;
        }
      }

      // ---- netto a pagare ----
      if (r.any((p) => p.t == 'PAGARE')) yPagare = yRighe[i];
      if (yPagare != null && b.netto == null && yRighe[i] > yPagare) {
        for (final p in r) {
          if (_soldi.hasMatch(p.t) && p.x0 > 0.85) b.netto = _num(p.t);
        }
      }
    }
    return b;
  } finally {
    doc.dispose();
  }
}

// ===========================================================================
// SPIEGAZIONI DELLE VOCI
// Spiegazioni indicative scritte per la busta Bridgestone: per i dubbi
// fa sempre fede l'ufficio del personale.
// ===========================================================================

const Map<String, String> spiegazioniCodici = {
  '1000': 'La tua paga base del mese: minimo contrattuale + scatti di anzianità. '
      'Il numero accanto sono le ore mensili convenzionali, il valore unitario è la paga oraria.',
  '1100': 'Quota di tredicesima legata a questo mese (12/25 indica la frazione di giorni usata '
      'nel calcolo). La tredicesima matura un po\' ogni mese.',
  '1140': 'Piccola riduzione della tredicesima, di solito per assenze che non la fanno maturare '
      '(per esempio cassa integrazione).',
  '2A60': 'Ore di malattia: vengono tolte dalla paga normale, ma te le restituisce subito '
      'la voce "Integrazione malattia azienda", quindi alla fine non perdi soldi.',
  '2D70': 'Ore di cassa integrazione ordinaria (CIG): l\'azienda non le paga come lavoro e le '
      'toglie, perché te le paga l\'INPS (voce "Quota INPS CIG") più l\'integrazione dell\'azienda.',
  '53J7': 'Integrazione dell\'azienda sulla cassa integrazione: aggiunge soldi per avvicinare '
      'quello che prendi in CIG alla paga normale.',
  '5J58': 'Integrazione malattia pagata dall\'azienda: ti restituisce quello tolto per le ore '
      'di malattia.',
  '5X04': 'Quota della cassa integrazione pagata dall\'INPS. L\'azienda te la anticipa in busta '
      'paga e poi la recupera dall\'INPS.',
  '2610': 'Maggiorazione del 25% sulla paga oraria per le ore indicate (ore lavorate in orari '
      'o giorni che il contratto paga di più).',
  '2687': 'Maggiorazione del 50% sulla paga oraria per le ore indicate (es. lavoro in giorni '
      'o orari particolari, come domenica o festivi).',
  '27B7': 'Maggiorazione del 40% sulla paga oraria per le ore indicate.',
  '2710': 'Maggiorazione del 4% per le ore lavorate nei turni di giorno (primo e secondo turno).',
  '2757': 'Maggiorazione del 40% per le ore lavorate di notte (terzo turno).',
  '2900': 'Maggiorazioni medie riconosciute anche nelle ore di assenza retribuita (ferie, '
      'permessi...), così non perdi le maggiorazioni dei turni.',
  '54H7': 'Indennità per i turni di notte: cifra fissa aggiunta per le notti lavorate.',
  '5677': 'Trattenuta per una copertura assicurativa/sanitaria aggiuntiva che hai scelto.',
  '5PG7': 'Quota del CRAL, il circolo ricreativo aziendale.',
  '6800': 'Voce informativa: ore di turno usate come base per calcolare le medie '
      '(non aggiunge e non toglie soldi).',
  '5577': 'Valore dei buoni pasto elettronici del mese. Li ricevi sulla card, non in soldi in '
      'busta: per questo non è nelle competenze.',
  '22W7': 'Voce informativa: ore di riduzione orario (R.O.) non maturate nel mese.',
  '2E20': 'Ore di permesso Ex festività che hai usato: sono già pagate dentro la paga base, '
      'qui vengono solo registrate (e scalate dal saldo Ex festività).',
  '7P40': 'Contributi al fondo pensione che non vengono tassati: questa cifra viene tolta dal '
      'reddito su cui si calcola l\'IRPEF. Ti fa pagare meno tasse.',
  '7P70': 'Contributi al fondo sanitario che non vengono tassati: riducono il reddito su cui '
      'paghi l\'IRPEF.',
  'YSIN': 'Quota di iscrizione al sindacato.',
  '5PG0': 'Cessione: rata trattenuta per un prestito (es. cessione del quinto) e versata '
      'direttamente alla finanziaria.',
  'Y4C1': 'Rata dell\'addizionale regionale IRPEF (Puglia) dell\'anno precedente.',
  'Y4N1': 'Rata dell\'addizionale comunale IRPEF (Bari) dell\'anno precedente.',
  'YARR': 'Piccolo arrotondamento della base su cui si calcolano i contributi INPS.',
  'YINR': 'Base per i contributi INPS prima dell\'arrotondamento: il totale su cui si '
      'calcolano i contributi pensionistici.',
};

/// Spiegazione di una voce: prima per codice, poi per parole chiave.
String spiegaVoce(VoceBusta v) {
  final s = spiegazioniCodici[v.codice];
  if (s != null) return s;
  final d = v.descrizione.toUpperCase();
  if (d.contains('STRAORD')) return 'Ore di lavoro straordinario, pagate con maggiorazione.';
  if (d.contains('FERIE')) return 'Voce legata alle ferie (godute, maturate o pagate).';
  if (d.contains('FESTIV')) return 'Voce legata a festività o ex festività.';
  if (d.contains('MAGG')) return 'Maggiorazione sulla paga oraria per le ore indicate.';
  if (d.contains('ROL') || d.contains('R.O.')) {
    return 'Voce legata ai permessi ROL / riduzione orario.';
  }
  if (d.contains('MALATTIA')) return 'Voce legata alla malattia.';
  if (d.contains('CIG')) return 'Voce legata alla cassa integrazione.';
  if (d.contains('TRATTENUTA')) return 'Trattenuta sulla busta paga.';
  if (d.contains('PREMIO')) return 'Premio (es. premio di risultato o di produzione).';
  if (d.contains('ARRETRAT')) return 'Arretrati: soldi di mesi precedenti pagati ora.';
  if (d.contains('ADD') && d.contains('REG')) return 'Addizionale regionale IRPEF.';
  if (d.contains('ADD') && d.contains('COM')) return 'Addizionale comunale IRPEF.';
  if (v.competenza != null) return 'Somma aggiunta alla tua paga.';
  if (v.trattenuta != null) return 'Somma tolta dalla tua paga.';
  return 'Voce informativa: non aggiunge e non toglie soldi.';
}

String euro(double? v) {
  if (v == null) return '–';
  final neg = v < 0;
  final parti = v.abs().toStringAsFixed(2).split('.');
  final intera = parti[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  return '${neg ? '−' : ''}$intera,${parti[1]} €';
}


// ===========================================================================
// PAGINA
// ===========================================================================

class BustaPagaPage extends StatefulWidget {
  const BustaPagaPage({super.key});
  @override
  State<BustaPagaPage> createState() => _BustaPagaPageState();
}

class _BustaPagaPageState extends State<BustaPagaPage> {
  BustaPaga? busta;
  File? pdf; // analisi creata
  String? erronePdf; // perché il PDF non è stato creato
  bool caricamento = false;
  String? errore;

  Future<void> _scegli() async {
    setState(() {
      errore = null;
    });
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (file == null) return;
      setState(() => caricamento = true);
      final bytes = await file.readAsBytes();
      final b = leggiBustaPaga(bytes);
      if (b.voci.isEmpty) {
        setState(() {
          caricamento = false;
          errore = 'Non riesco a leggere questa busta paga. Deve essere il PDF originale '
              '(non una foto o una scansione).';
        });
        return;
      }
      // salva i saldi nel profilo
      await Impostazioni.istanza.impostaSaldi(
        ferie: b.ferie,
        rol: b.rol,
        contoOre: b.contoOre,
        exFest: b.exFest,
        periodo: b.periodo ?? '',
      );
      // crea il PDF di analisi e lo salva in Documenti
      final imp = Impostazioni.istanza;
      File? creato;
      String? motivo;
      try {
        final bytesPdf =
            await creaPdfBustaPaga(b, squadra: imp.squadraProfilo, mansione: imp.mansione);
        // niente caratteri vietati nei nomi dei file (es. "/")
        final nome = 'Busta paga ${nomeMeseBusta(b.periodo)}'
            .replaceAll(RegExp(r'[\\/:*?"<>|]'), '-')
            .trim();
        creato = await Documenti.salva(nome, bytesPdf);
        if (!await creato.exists()) {
          motivo = 'il file non risulta salvato';
          creato = null;
        }
      } catch (e) {
        creato = null;
        motivo = e.toString();
      }
      HapticFeedback.lightImpact();
      setState(() {
        busta = b;
        pdf = creato;
        erronePdf = motivo;
        caricamento = false;
      });
    } catch (e) {
      setState(() {
        caricamento = false;
        errore = 'Errore nella lettura del PDF. Riprova con il file originale della busta paga.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = busta;
    return Scaffold(
      appBar: barraTortora('Esamina busta paga'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          if (b == null) ...[
            CorniceOro(
              padding: const EdgeInsets.all(16),
              child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(CupertinoIcons.doc_text_search, color: oro, size: 26),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text('Come funziona',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700, color: marrone)),
                  ),
                ]),
                SizedBox(height: 10),
                Text(
                    '1. Tocca il bottone e scegli il PDF della busta paga.\n'
                    '2. L\'app legge ogni voce e ti spiega cosa significa.\n'
                    '3. Ferie, ROL, conto ore ed ex festività vengono salvati nel tuo profilo.',
                    style: TextStyle(fontSize: 15, color: marrone, height: 1.4)),
                SizedBox(height: 10),
                Text(
                    '🔒 La busta paga viene letta solo sul telefono: non viene inviata '
                    'a nessuno e non viene conservata.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF6B5D50))),
              ]),
            ),
            const SizedBox(height: 20),
          ],
          if (caricamento)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: CupertinoActivityIndicator(radius: 16)),
            ),
          if (errore != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(errore!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFB3261E), fontSize: 15)),
            ),
          if (b != null) ..._risultato(b),
          const SizedBox(height: 8),
          BottoneOro(
            testo: b == null ? 'Scegli la busta paga (PDF)' : 'Esamina un\'altra busta paga',
            icona: CupertinoIcons.doc_on_doc_fill,
            principale: b == null,
            onTap: caricamento ? null : _scegli,
          ),
        ],
      ),
    );
  }

  List<Widget> _risultato(BustaPaga b) {
    return [
      // ---- riepilogo ----
      CorniceOro(
        colore: marrone,
        raggio: 18,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Busta paga ${nomePeriodo(b.periodo)} · Netto a pagare',
              style: const TextStyle(fontSize: 14, color: Color(0xFFE8DCCB))),
          ShaderMask(
            shaderCallback: (r) => gradienteOro.createShader(r),
            child: Text(euro(b.netto),
                style: const TextStyle(
                    fontSize: 36, fontWeight: FontWeight.w800, color: Colors.white)),
          ),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: _riga('Competenze', euro(b.totCompetenze), const Color(0xFF9FD9B4))),
            Expanded(child: _riga('Trattenute', euro(b.totTrattenute), const Color(0xFFF4A9A3))),
          ]),
        ]),
      ),
      const SizedBox(height: 12),
      const SaldiOreCard(),
      const SizedBox(height: 12),
      // ---- PDF creato ----
      if (pdf != null)
        Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: const Color(0xFFE3F2E8),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF2E7D4F), width: 2),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('✔ Analisi completa creata: "${Documenti.nome(pdf!)}.pdf"',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF2E7D4F))),
            const SizedBox(height: 2),
            const Text('Salvata in Impostazioni › Documenti. Saldi ore salvati nel profilo.',
                style: TextStyle(fontSize: 13, color: Color(0xFF2E7D4F))),
          ]),
        )
      else
        Text(
            'Non è stato possibile creare il PDF di analisi. Riprova.'
            '${erronePdf == null ? '' : '\nDettaglio (mandalo a chi sviluppa l\'app): $erronePdf'}',
            style: const TextStyle(fontSize: 14, color: Color(0xFFB3261E))),
      const SizedBox(height: 12),
      if (pdf != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: BottoneOro(
            testo: 'Apri il PDF',
            icona: CupertinoIcons.doc_richtext,
            principale: true,
            onTap: () => apriDocumento(context, pdf!),
          ),
        ),
    ];
  }

  Widget _riga(String nome, String valore, Color colore) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(nome, style: const TextStyle(fontSize: 12, color: Color(0xFFE8DCCB))),
        Text(valore, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: colore)),
      ]);
}

// ===========================================================================
// ORE E FERIE (bottone in home)
// ===========================================================================

class OreFeriePage extends StatelessWidget {
  const OreFeriePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barraTortora('Ore e ferie'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          const SaldiOreCard(),
          const SizedBox(height: 14),
          const CorniceOro(
            padding: EdgeInsets.all(14),
            child: Text(
                '• Ferie: ore di ferie ancora da godere.\n'
                '• ROL: permessi di riduzione orario. Se è negativo (−) hai usato più ore '
                'di quelle maturate finora.\n'
                '• Conto ore: ore accantonate che puoi recuperare.\n'
                '• Ex festività: permessi per le festività soppresse. Negativo = già usate '
                'più di quelle maturate.',
                style: TextStyle(fontSize: 14, color: marrone, height: 1.45)),
          ),
          const SizedBox(height: 18),
          BottoneOro(
            testo: 'Aggiorna da una busta paga',
            icona: CupertinoIcons.doc_text_search,
            principale: true,
            onTap: () => Navigator.of(context)
                .push(CupertinoPageRoute(builder: (_) => const BustaPagaPage())),
          ),
        ],
      ),
    );
  }
}
