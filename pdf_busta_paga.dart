import 'dart:ui' show Offset, Rect;

import 'package:flutter/services.dart' show rootBundle;
import 'package:syncfusion_flutter_pdf/pdf.dart';

import 'busta_paga.dart';
import 'comune.dart' show nomiMesi;

// ===========================================================================
// PDF "Analisi busta paga" – stile Tortora & Oro
// Pagina 1: riepilogo (card, dal lordo al netto, tasse, ore e ferie, legenda)
// Pagine seguenti: voci con freccia verso l'importo
// ===========================================================================

// ---- colori ----
final _marrone = PdfColor(0x4E, 0x3F, 0x31);
final _marrone2 = PdfColor(0x6B, 0x5D, 0x50);
final _avorio = PdfColor(0xFB, 0xF7, 0xF1);
final _oro = PdfColor(0xC9, 0xA2, 0x3F);
final _oroChiaro = PdfColor(0xF1, 0xD9, 0x8B);
final _crema = PdfColor(0xE8, 0xDC, 0xCB);
final _tortora = PdfColor(0xEF, 0xE7, 0xDA);
final _bordoVoce = PdfColor(0xE3, 0xD3, 0xA8);
final _verde = PdfColor(0x2E, 0x7D, 0x4F);
final _verdeChiaro = PdfColor(0xE3, 0xF2, 0xE8);
final _rosso = PdfColor(0xB3, 0x26, 0x1E);
final _rossoChiaro = PdfColor(0xFB, 0xE3, 0xE1);
final _grigio = PdfColor(0x8E, 0x8E, 0x93);
final _grigioChiaro = PdfColor(0xF1, 0xF1, 0xF4);
final _bianco = PdfColor(255, 255, 255);

const double _w = 595; // A4
const double _h = 842;

String _euro(double? v, [String segno = '']) {
  if (v == null) return '–';
  final parti = v.abs().toStringAsFixed(2).split('.');
  final intera = parti[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  return '$segno$intera,${parti[1]} €';
}

String _ore(double? v) {
  if (v == null) return '–';
  return '${v < 0 ? '−' : ''}${v.abs().toStringAsFixed(2).replaceAll('.', ',')} h';
}

String _n(double v) {
  final s = v.toStringAsFixed(2).replaceAll('.', ',');
  return s.endsWith(',00') ? s.substring(0, s.length - 3) : s;
}

String nomeMeseBusta(String? periodo) {
  if (periodo == null) return 'Busta paga';
  final p = periodo.split('/');
  final m = int.tryParse(p.first) ?? 0;
  return m >= 1 && m <= 12 ? '${nomiMesi[m - 1]} ${p.last}' : periodo;
}

class _Disegno {
  final PdfDocument doc;
  final List<int> fontR, fontB;
  late PdfPage pagina;
  late PdfGraphics g;
  int numeroPagina = 0;
  final String titoloBreve;
  final String etichettaProfilo;
  final Map<String, PdfFont> _cache = {};

  _Disegno(this.doc, this.fontR, this.fontB, this.titoloBreve, this.etichettaProfilo);

  PdfFont f(double size, {bool bold = false}) => _cache.putIfAbsent(
      '${bold ? 'B' : 'R'}$size',
      () => (bold ? fontB : fontR).isEmpty
          // font DejaVu non trovato: uso un font standard del PDF
          ? PdfStandardFont(PdfFontFamily.helvetica, size,
              style: bold ? PdfFontStyle.bold : PdfFontStyle.regular)
          : PdfTrueTypeFont(bold ? fontB : fontR, size));

  void nuovaPagina() {
    pagina = doc.pages.add();
    g = pagina.graphics;
    numeroPagina++;
  }

  // ---- primitive ----
  void rett(double x, double y, double w, double h, PdfColor fill,
      {PdfColor? bordo, double r = 0, double spessore = 1}) {
    final pen = bordo == null ? null : PdfPen(bordo, width: spessore);
    final brush = PdfSolidBrush(fill);
    if (r <= 0) {
      g.drawRectangle(bounds: Rect.fromLTWH(x, y, w, h), brush: brush, pen: pen);
      return;
    }
    final rr = r * 2 > h ? h / 2 : r;
    final d = rr * 2;
    final p = PdfPath();
    p.addArc(Rect.fromLTWH(x, y, d, d), 180, 90);
    p.addLine(Offset(x + rr, y), Offset(x + w - rr, y));
    p.addArc(Rect.fromLTWH(x + w - d, y, d, d), 270, 90);
    p.addLine(Offset(x + w, y + rr), Offset(x + w, y + h - rr));
    p.addArc(Rect.fromLTWH(x + w - d, y + h - d, d, d), 0, 90);
    p.addLine(Offset(x + w - rr, y + h), Offset(x + rr, y + h));
    p.addArc(Rect.fromLTWH(x, y + h - d, d, d), 90, 90);
    p.closeFigure();
    g.drawPath(p, brush: brush, pen: pen);
  }

  /// Toglie i caratteri che il font non sa disegnare (es. simboli strani
  /// letti dalla busta paga, come "⇲"), altrimenti il PDF non si crea.
  String pulisci(String s) {
    final standard = fontR.isEmpty; // font di riserva (Helvetica): set più piccolo
    final b = StringBuffer();
    for (final r in s.runes) {
      if (r == 0x09 || r == 0x0A || r == 0x0D) {
        b.write(' ');
      } else if (r < 0x20 || (r >= 0x7F && r < 0xA0)) {
        continue; // caratteri di controllo
      } else if (r < 0x0250) {
        b.writeCharCode(r); // lettere latine e accentate
      } else if (r == 0x2212) {
        b.write('-'); // segno meno
      } else if (_simboliSicuri.contains(r)) {
        if (standard && r == 0x2714) {
          b.write('v');
        } else if (standard && r == 0x2192) {
          b.write('>');
        } else {
          b.writeCharCode(r);
        }
      } else if (!standard && _frecceDejaVu.contains(r)) {
        b.writeCharCode(r);
      }
      // tutti gli altri caratteri vengono saltati
    }
    return b.toString();
  }

  static const _simboliSicuri = {
    0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2026, 0x2039, 0x203A,
    0x20AC, 0x2192, 0x2714,
  };
  static const _frecceDejaVu = {0x2190, 0x2191, 0x2192, 0x2193, 0x2194};

  /// Testo con la linea di base a [y] (come nell'anteprima).
  void testo(double x, double y, String s,
      {double size = 10, bool bold = false, PdfColor? col, String align = 'l'}) {
    s = pulisci(s);
    final font = f(size, bold: bold);
    final larg = font.measureString(s).width;
    final top = y - size * 0.93;
    double left = x;
    if (align == 'r') left = x - larg;
    if (align == 'c') left = x - larg / 2;
    g.drawString(s, font,
        brush: PdfSolidBrush(col ?? _marrone),
        bounds: Rect.fromLTWH(left, top, larg + 2, size * 1.4));
  }

  double larghezza(String s, double size, {bool bold = false}) =>
      f(size, bold: bold).measureString(pulisci(s)).width;

  List<String> aCapo(String s, double size, double maxW) {
    final righe = <String>[];
    var cur = '';
    for (final w in s.split(' ')) {
      final t = cur.isEmpty ? w : '$cur $w';
      if (larghezza(t, size) <= maxW) {
        cur = t;
      } else {
        if (cur.isNotEmpty) righe.add(cur);
        cur = w;
      }
    }
    if (cur.isNotEmpty) righe.add(cur);
    return righe;
  }

  void freccia(double x1, double y, double x2, PdfColor col) {
    g.drawLine(PdfPen(col, width: 1.2, dashStyle: PdfDashStyle.dash), Offset(x1, y),
        Offset(x2 - 5, y));
    g.drawPolygon([Offset(x2, y), Offset(x2 - 6, y - 3.5), Offset(x2 - 6, y + 3.5)],
        brush: PdfSolidBrush(col));
  }

  void frecciaGrande(double x, double y, double w, PdfColor col) {
    g.drawPolygon([
      Offset(x, y - 4),
      Offset(x + w - 8, y - 4),
      Offset(x + w - 8, y - 9),
      Offset(x + w, y),
      Offset(x + w - 8, y + 9),
      Offset(x + w - 8, y + 4),
      Offset(x, y + 4),
    ], brush: PdfSolidBrush(col));
  }

  void piePagina() {
    g.drawLine(PdfPen(_oro, width: 0.8), const Offset(36, _h - 40), const Offset(_w - 36, _h - 40));
    testo(36, _h - 28, 'Turni 2027 · Designed by Antonio Lavopa', size: 8, col: _marrone2);
    testo(_w - 36, _h - 28, 'Pagina $numeroPagina', size: 8, col: _marrone2, align: 'r');
    testo(_w / 2, _h - 15,
        "Spiegazioni indicative: per dubbi fa fede l'ufficio del personale",
        size: 7, col: _grigio, align: 'c');
  }

  /// Nuova pagina per le voci, con intestazione ridotta. Ritorna la y di partenza.
  double paginaVoci() {
    piePagina();
    nuovaPagina();
    rett(0, 0, _w, 46, _marrone);
    rett(0, 46, _w, 3, _oro);
    testo(36, 29, 'ANALISI BUSTA PAGA · ${titoloBreve.toUpperCase()}',
        size: 10, bold: true, col: _oroChiaro);
    if (etichettaProfilo.isNotEmpty) {
      testo(_w - 36, 29, etichettaProfilo, size: 9, col: _avorio, align: 'r');
    }
    return 72;
  }
}

/// Crea il PDF dell'analisi. [squadra] e [mansione] vengono dal profilo.
Future<List<int>> creaPdfBustaPaga(BustaPaga b, {String? squadra, String? mansione}) async {
  Future<List<int>> carica(String percorso) async {
    try {
      return (await rootBundle.load(percorso)).buffer.asUint8List();
    } catch (_) {
      return const <int>[];
    }
  }

  final fontR = await carica('assets/fonts/DejaVuSans.ttf');
  final fontB = await carica('assets/fonts/DejaVuSans-Bold.ttf');

  final doc = PdfDocument();
  doc.pageSettings.size = PdfPageSize.a4;
  doc.pageSettings.margins.all = 0;
  doc.documentInformation.title = 'Analisi busta paga ${nomeMeseBusta(b.periodo)}';
  doc.documentInformation.author = 'Turni 2027';

  final profilo = [
    if (squadra != null) 'Squadra $squadra',
    if (mansione != null) mansione,
  ].join(' · ');
  final d = _Disegno(doc, fontR, fontB, nomeMeseBusta(b.periodo), profilo);
  d.nuovaPagina();

  // ================= PAGINA 1: RIEPILOGO =================
  d.rett(0, 0, _w, 132, _marrone);
  d.rett(0, 132, _w, 4, _oro);
  d.testo(36, 40, 'A N A L I S I   B U S T A   P A G A', size: 9, bold: true, col: _oroChiaro);
  d.testo(36, 78, nomeMeseBusta(b.periodo), size: 30, bold: true, col: _avorio);
  final sotto1 = [
    b.azienda ?? 'Busta paga',
    if (b.reparto != null) 'Reparto ${b.reparto}',
  ].join(' · ');
  d.testo(36, 100, sotto1, size: 9.5, col: _crema);
  if (b.lavoratore != null) d.testo(36, 116, 'Lavoratore: ${b.lavoratore}', size: 9.5, col: _crema);
  if (profilo.isNotEmpty) {
    final lw = d.larghezza(profilo, 9.5, bold: true) + 34;
    d.rett(_w - 36 - lw, 36, lw, 30, _marrone, bordo: _oro, r: 15, spessore: 1.5);
    d.testo(_w - 36 - lw / 2, 56, profilo, size: 9.5, bold: true, col: _oroChiaro, align: 'c');
  }
  if (b.dataPagamento != null) {
    d.testo(_w - 36, 100, 'Pagamento: ${b.dataPagamento}', size: 9, col: _crema, align: 'r');
  }

  // ---- tre card ----
  const y0 = 160.0;
  const cw = (_w - 72 - 24) / 3;
  final card = [
    ('NETTO A PAGARE', b.netto, _marrone, _oroChiaro, 'accreditato in banca'),
    ('COMPETENZE', b.totCompetenze, _avorio, _verde, 'tutto quello che hai maturato'),
    ('TRATTENUTE', b.totTrattenute, _avorio, _rosso, 'tasse, contributi e altre voci'),
  ];
  for (var i = 0; i < card.length; i++) {
    final (tit, val, bg, col, sub) = card[i];
    final x = 36 + i * (cw + 12);
    final scuro = identical(bg, _marrone);
    d.rett(x, y0, cw, 78, bg, bordo: _oro, r: 12, spessore: 2);
    d.testo(x + 14, y0 + 20, tit, size: 8.5, bold: true, col: scuro ? _oroChiaro : _marrone2);
    d.testo(x + 14, y0 + 48, _euro(val), size: 19, bold: true, col: col);
    d.testo(x + 14, y0 + 66, sub, size: 7.5, col: scuro ? _crema : _grigio);
  }

  // ---- dal lordo al netto ----
  d.testo(36, 272, 'DAL LORDO AL NETTO', size: 10, bold: true, col: _marrone2);
  const fy = 286.0;
  const bw = 104.0;
  const gap = (_w - 72 - 4 * bw) / 3;
  final arr = (b.arrMeseCorr ?? 0) - (b.arrMesePrec ?? 0);
  final passi = [
    ('Competenze', _euro(b.totCompetenze), _verdeChiaro, _verde),
    ('Trattenute', _euro(b.totTrattenute, '− '), _rossoChiaro, _rosso),
    ('Arrotondamenti', _euro(arr, arr < 0 ? '− ' : '+ '), _grigioChiaro, _marrone2),
    ('Netto', _euro(b.netto), _marrone, _oroChiaro),
  ];
  for (var i = 0; i < passi.length; i++) {
    final (t, v, bg, col) = passi[i];
    final x = 36 + i * (bw + gap);
    d.rett(x, fy, bw, 62, bg, bordo: _oro, r: 10, spessore: 1.5);
    d.testo(x + bw / 2, fy + 22, t, size: 9, bold: true, col: col, align: 'c');
    d.testo(x + bw / 2, fy + 44, v, size: 11.5, bold: true, col: col, align: 'c');
    if (i < 3) d.frecciaGrande(x + bw + 6, fy + 31, gap - 12, _oro);
  }
  d.testo(
      36,
      366,
      '${_euro(b.totCompetenze)} − ${_euro(b.totTrattenute)} − ${_euro(b.arrMesePrec ?? 0)} '
      '(arrot. mese prec.) + ${_euro(b.arrMeseCorr ?? 0)} (arrot. mese) = ${_euro(b.netto)}',
      size: 8.5,
      col: _grigio);

  // ---- tasse e contributi (barre) ----
  d.testo(36, 398, 'TASSE E CONTRIBUTI DEL MESE', size: 10, bold: true, col: _marrone2);
  final tasse = [
    ('Contributi INPS (pensione)', b.contributiInps, false,
        'la tua parte per pensione e CIGS (circa 9,5%)'),
    ('IRPEF (tasse)', b.irpef, false, 'imposta sul reddito, già con le detrazioni lavoro'),
    ('Fondi (pensione integrativa e sanità)', b.fondi, false, 'la tua quota ai fondi di categoria'),
    if (b.ulterioreDetrazione != null)
      ('Ulteriore detrazione (cuneo fiscale)', b.ulterioreDetrazione, true,
          'sconto sulle tasse: aumenta il netto'),
  ];
  var mx = 1.0;
  for (final t in tasse) {
    if ((t.$2 ?? 0) > mx) mx = t.$2!;
  }
  const by = 414.0;
  d.rett(36, by - 6, _w - 72, tasse.length * 40.0 + 8, _avorio, bordo: _oro, r: 12, spessore: 1.5);
  for (var i = 0; i < tasse.length; i++) {
    final (t, v, positivo, sp) = tasse[i];
    final yy = by + i * 40;
    final col = positivo ? _verde : _rosso;
    d.testo(50, yy + 14, t, size: 9.5, bold: true);
    d.testo(50, yy + 27, sp, size: 7.5, col: _grigio);
    d.rett(300, yy + 8, 180, 12, _tortora, r: 6);
    if (v != null && v > 0) d.rett(300, yy + 8, 180 * v / mx, 12, col, r: 6);
    d.testo(_w - 50, yy + 18, _euro(v, positivo ? '+ ' : '− '), size: 10, bold: true, col: col, align: 'r');
  }

  // ---- ore e ferie ----
  d.testo(36, 600, 'ORE E FERIE (SALDO A FINE MESE)', size: 10, bold: true, col: _marrone2);
  const tw = (_w - 72 - 30) / 4;
  final saldi = [
    ('FERIE', b.ferie, 'ore da godere'),
    ('R.O.L.', b.rol, 'permessi riduzione orario'),
    ('CONTO ORE', b.contoOre, 'ore accantonate'),
    ('EX FESTIVITÀ', b.exFest, 'permessi festività soppresse'),
  ];
  for (var i = 0; i < saldi.length; i++) {
    final (t, v, sp) = saldi[i];
    final x = 36 + i * (tw + 10);
    final neg = (v ?? 0) < 0;
    d.rett(x, 614, tw, 72, neg ? _rossoChiaro : _tortora, bordo: _oro, r: 10, spessore: 1.5);
    d.testo(x + tw / 2, 634, t, size: 8.5, bold: true, col: _marrone2, align: 'c');
    d.testo(x + tw / 2, 660, _ore(v), size: 17, bold: true, col: neg ? _rosso : _marrone, align: 'c');
    d.testo(x + tw / 2, 677, sp, size: 6.8, col: _grigio, align: 'c');
  }
  d.testo(36, 706, 'Valori negativi (in rosso) = ore già usate oltre quelle maturate finora.',
      size: 8, col: _grigio);

  // ---- legenda ----
  d.rett(36, 724, _w - 72, 58, _avorio, bordo: _oro, r: 10);
  d.testo(50, 744, 'Come leggere le pagine seguenti', size: 9.5, bold: true);
  d.rett(50, 754, 40, 14, _marrone, r: 4);
  d.testo(70, 764, '2757', size: 7.5, bold: true, col: _oroChiaro, align: 'c');
  d.testo(96, 764, 'codice della voce', size: 8, col: _marrone2);
  d.freccia(190, 761, 240, _oro);
  d.testo(246, 764, "porta all'importo", size: 8, col: _marrone2);
  d.rett(330, 754, 62, 14, _verdeChiaro, r: 7);
  d.testo(361, 764, '+ guadagno', size: 7, bold: true, col: _verde, align: 'c');
  d.rett(400, 754, 62, 14, _rossoChiaro, r: 7);
  d.testo(431, 764, '− trattenuta', size: 7, bold: true, col: _rosso, align: 'c');
  d.rett(470, 754, 72, 14, _grigioChiaro, r: 7);
  d.testo(506, 764, 'informativa', size: 7, bold: true, col: _marrone2, align: 'c');

  // ================= PAGINE DELLE VOCI =================
  var y = d.paginaVoci();

  double sezione(double y, String tit, String? tot, PdfColor col) {
    d.rett(36, y, _w - 72, 30, col, r: 8);
    d.testo(50, y + 20, tit, size: 11, bold: true, col: _bianco);
    if (tot != null) d.testo(_w - 50, y + 20, tot, size: 11, bold: true, col: _bianco, align: 'r');
    return y + 40;
  }

  double riga(double y, VoceBusta v, double? importo, PdfColor col, PdfColor colChiaro, String segno) {
    final spiegazione = d.aCapo(spiegaVoce(v), 8, 330);
    var det = '';
    if (v.numero != null && v.unitario != null) {
      det = '${_n(v.numero!)} × ${v.unitario!.toStringAsFixed(2).replaceAll('.', ',')} €';
    } else if (v.numero != null) {
      det = 'quantità: ${_n(v.numero!)}';
    }
    final h = 26 + 11.0 * spiegazione.length;
    if (y + h > _h - 60) y = d.paginaVoci();
    d.rett(36, y, _w - 72, h, _avorio, bordo: _bordoVoce, r: 8, spessore: 0.8);
    d.rett(36, y, 4, h, col);
    d.rett(48, y + 8, 38, 14, _marrone, r: 4);
    d.testo(67, y + 18, v.codice, size: 7.5, bold: true, col: _oroChiaro, align: 'c');
    d.testo(94, y + 18, v.descrizione, size: 9.5, bold: true);
    final dw = d.larghezza(v.descrizione, 9.5, bold: true);
    if (det.isNotEmpty) d.testo(94 + dw + 8, y + 18, det, size: 7.5, col: _grigio);
    for (var k = 0; k < spiegazione.length; k++) {
      d.testo(94, y + 31 + 11.0 * k, spiegazione[k], size: 8, col: _marrone2);
    }
    const pw = 86.0;
    const px = _w - 48 - pw;
    var sx = 94 + dw + (det.isNotEmpty ? d.larghezza(det, 7.5) + 16 : 8);
    if (sx < 94 + 335) sx = 94 + 335;
    if (sx > px - 20) sx = px - 20;
    d.freccia(sx, y + 15, px - 4, col);
    d.rett(px, y + 6, pw, 18, colChiaro, r: 9);
    final lab = importo != null
        ? '$segno${_euro(importo.abs())}'
        : (v.numero != null ? 'qtà ${_n(v.numero!)}' : '—');
    d.testo(px + pw / 2, y + 18.5, lab, size: 9, bold: true, col: col, align: 'c');
    return y + h + 6;
  }

  final competenze = b.voci.where((v) => v.competenza != null).toList();
  final trattenute = b.voci.where((v) => v.trattenuta != null).toList();
  final informative = b.voci.where((v) => v.competenza == null && v.trattenuta == null).toList();

  if (competenze.isNotEmpty) {
    final tot = competenze.fold<double>(0, (s, v) => s + v.competenza!);
    y = sezione(y, 'COSA HAI GUADAGNATO  ( + )', _euro(tot, '+ '), _verde);
    for (final v in competenze) {
      y = riga(y, v, v.competenza, _verde, _verdeChiaro, '+ ');
    }
  }
  if (trattenute.isNotEmpty) {
    if (y > _h - 140) y = d.paginaVoci();
    final tot = trattenute.fold<double>(0, (s, v) => s + v.trattenuta!);
    y = sezione(y + 6, 'COSA TI È STATO TOLTO  ( − )', _euro(tot, '− '), _rosso);
    for (final v in trattenute) {
      y = riga(y, v, v.trattenuta, _rosso, _rossoChiaro, '− ');
    }
    final tasseTot = (b.contributiInps ?? 0) +
        (b.irpef ?? 0) +
        (b.fondi ?? 0) -
        (b.ulterioreDetrazione ?? 0);
    if (y + 44 > _h - 60) y = d.paginaVoci();
    d.rett(36, y, _w - 72, 38, _rossoChiaro, bordo: _rosso, r: 8);
    d.testo(50, y + 16,
        '+ Tasse e contributi (INPS, IRPEF, fondi − ulteriore detrazione, vedi pagina 1): ${_euro(tasseTot)}',
        size: 8.5);
    d.testo(50, y + 30, '= Totale trattenute della busta', size: 9.5, bold: true, col: _rosso);
    d.testo(_w - 50, y + 30, _euro(b.totTrattenute, '− '), size: 11, bold: true, col: _rosso, align: 'r');
    y += 46;
  }
  if (informative.isNotEmpty) {
    if (y > _h - 140) y = d.paginaVoci();
    y = sezione(y + 6, 'VOCI INFORMATIVE  (non cambiano il netto)', null, _marrone2);
    for (final v in informative) {
      y = riga(y, v, v.valore, _marrone2, _grigioChiaro, '');
    }
  }
  d.piePagina();

  final bytes = await doc.save();
  doc.dispose();
  return bytes;
}
