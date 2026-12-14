import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'turni_data.dart';

// ---------------------------------------------------------------------------
// Dati
// ---------------------------------------------------------------------------

final DateTime inizioAnno = DateTime(2027, 1, 1);

const List<String> squadreTreTurni = ['AS', 'AO', 'BS', 'BO', 'CS', 'CO', 'DS', 'DO', 'ES'];
const List<String> squadreDueTurni = ['AS-12', 'AO-12', 'BS-12'];
const List<String> squadreCentrale = ['AS-C', 'AO-C', 'BS-C'];

const List<String> nomiMesi = [
  'Gennaio', 'Febbraio', 'Marzo', 'Aprile', 'Maggio', 'Giugno',
  'Luglio', 'Agosto', 'Settembre', 'Ottobre', 'Novembre', 'Dicembre'
];
const List<String> mesiBrevi = [
  'GEN', 'FEB', 'MAR', 'APR', 'MAG', 'GIU', 'LUG', 'AGO', 'SET', 'OTT', 'NOV', 'DIC'
];
const List<String> giorniBrevi = ['L', 'M', 'M', 'G', 'V', 'S', 'D'];
const List<String> nomiGiorni = [
  'Lunedì', 'Martedì', 'Mercoledì', 'Giovedì', 'Venerdì', 'Sabato', 'Domenica'
];

/// Turni della squadra: un codice per ogni giorno del 2027.
final Map<String, List<String>> _cacheTurni = {};
List<String> turniDi(String squadra) =>
    _cacheTurni.putIfAbsent(squadra, () => turni2027[squadra]!.split(' '));

class InfoTurno {
  final String etichetta; // testo nella casella
  final String descrizione;
  final Color sfondo;
  final Color testo;
  const InfoTurno(this.etichetta, this.descrizione, this.sfondo, this.testo);
}

InfoTurno infoTurno(String codice) {
  switch (codice) {
    case '1':
      return const InfoTurno('1', 'Primo turno', Color(0xFFFFE0B2), Color(0xFFB45309));
    case '2':
      return const InfoTurno('2', 'Secondo turno', Color(0xFFD6E4FF), Color(0xFF1D4ED8));
    case '3':
      return const InfoTurno('3', 'Turno notturno', Color(0xFF3B3B98), Colors.white);
    case 'C':
      return const InfoTurno('C', 'Centrale', Color(0xFFD1F2EB), Color(0xFF0F766E));
    case 'R':
      return const InfoTurno('R', 'Riposo', Color(0xFFF1F1F4), Color(0xFF6B7280));
    case 'RO':
      return const InfoTurno('RO', 'Riduzione orario', Color(0xFFDCEFD9), Color(0xFF3F6212));
    case 'S':
      return const InfoTurno('S', 'Riposo (sabato)', Color(0xFFFFF6C7), Color(0xFF92400E));
    case 'D':
      return const InfoTurno('D', 'Riposo (domenica)', Color(0xFFFFE866), Color(0xFF92400E));
    case 'F':
      return const InfoTurno('F', 'Fermata (shut-down)', Color(0xFFB7DFB0), Color(0xFF166534));
    case 'FES':
      return const InfoTurno('FES', 'Festivo', Color(0xFFE5484D), Colors.white);
    case 'ExFest':
      return const InfoTurno('XF', 'Ex festività', Color(0xFFE2E4E9), Color(0xFF374151));
    default:
      return InfoTurno(codice, codice, const Color(0xFFEEEEEE), Colors.black);
  }
}

const List<String> codiciLegenda = ['1', '2', '3', 'C', 'R', 'RO', 'S', 'D', 'F', 'FES', 'ExFest'];


int indiceGiorno(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(2027, 1, 1)).inDays;

int giorniNelMese(int mese, {int anno = 2027}) => DateTime(anno, mese + 1, 0).day;

/// Nome del turno di lavoro al plurale/singolare per le frasi.
const Map<String, List<String>> nomiLavoro = {
  '1': ['mattina', 'mattine', 'Primo turno (mattina)'],
  '2': ['pomeriggio', 'pomeriggi', 'Secondo turno (pomeriggio)'],
  '3': ['notte', 'notti', 'Turno notturno'],
  'C': ['giorno di centrale', 'giorni di centrale', 'Centrale'],
};

bool eLavoro(String c) => nomiLavoro.containsKey(c);
bool eStacco(String c) => c == 'R' || c == 'S' || c == 'D';

String ordinale(int n, {bool femminile = false}) {
  const m = ['primo', 'secondo', 'terzo', 'quarto', 'quinto', 'sesto', 'settimo', 'ottavo', 'nono', 'decimo'];
  const f = ['prima', 'seconda', 'terza', 'quarta', 'quinta', 'sesta', 'settima', 'ottava', 'nona', 'decima'];
  if (n >= 1 && n <= 10) return femminile ? f[n - 1] : m[n - 1];
  return '$n°';
}

class Posizione {
  final int numero; // es. 2 -> seconda mattina
  final int totale; // es. 4 -> su 4
  const Posizione(this.numero, this.totale);
}

/// Conta a che punto della sequenza è il giorno [i] nella lista [turni]:
/// stesso turno consecutivo per i giorni di lavoro, giorni di stacco consecutivi
/// (R, S, D) per il riposo, stesso codice per gli altri.
Posizione posizioneNellaSequenza(List<String> turni, int i) {
  bool stessoGruppo(String a, String b) {
    if (eLavoro(a) || eLavoro(b)) return a == b;
    if (eStacco(a) && eStacco(b)) return true;
    return a == b;
  }
  final c = turni[i];
  int inizio = i, fine = i;
  while (inizio > 0 && stessoGruppo(turni[inizio - 1], c)) {
    inizio--;
  }
  while (fine < turni.length - 1 && stessoGruppo(turni[fine + 1], c)) {
    fine++;
  }
  return Posizione(i - inizio + 1, fine - inizio + 1);
}

/// Frase completa per un giorno, es. "Seconda mattina su 4".
String frasePosizione(List<String> turni, int i) {
  final c = turni[i];
  final p = posizioneNellaSequenza(turni, i);
  String cap(String s) => s[0].toUpperCase() + s.substring(1);
  if (eLavoro(c)) {
    final n = nomiLavoro[c]!;
    final femm = c == '1' || c == '3';
    if (c == 'C') return '${cap(ordinale(p.numero))} giorno di centrale di fila (su ${p.totale})';
    return '${cap(ordinale(p.numero, femminile: femm))} ${n[0]} (su ${p.totale})';
  }
  if (eStacco(c)) {
    final extra = c == 'S' ? ' – sabato' : c == 'D' ? ' – domenica' : '';
    return '${cap(ordinale(p.numero))} giorno di riposo (su ${p.totale})$extra';
  }
  if (c == 'F') return '${cap(ordinale(p.numero))} giorno di fermata impianto (su ${p.totale})';
  if (c == 'FES') return 'Giorno festivo';
  if (c == 'RO') return 'Giornata di riduzione orario (RO)';
  if (c == 'ExFest') return 'Ex festività';
  return '';
}

// ---------------------------------------------------------------------------
// Stile: grigio tortora e oro
// ---------------------------------------------------------------------------

const Color tortoraChiaro = Color(0xFFDCD3C8);
const Color tortora = Color(0xFFC4B9AC);
const Color tortoraScuro = Color(0xFFA89C8E);
const Color marrone = Color(0xFF4E3F31);
const Color avorio = Color(0xFFFBF7F1);
const Color oro = Color(0xFFC9A23F);
const Color oroChiaro = Color(0xFFF1D98B);

const LinearGradient gradienteOro = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFB8892B), oroChiaro, Color(0xFFC9A23F), Color(0xFF9C7420)],
  stops: [0.0, 0.35, 0.65, 1.0],
);

/// Sfondo grigio tortora sfumato, da mettere dietro a ogni schermata.
class SfondoTortora extends StatelessWidget {
  final Widget child;
  const SfondoTortora({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tortoraChiaro, tortora, tortoraScuro],
        ),
      ),
      child: child,
    );
  }
}

/// Passaggio tra le pagine (stile iPhone) con lo sfondo tortora pieno:
/// così durante l'animazione la pagina nuova non si sovrappone in
/// trasparenza a quella vecchia (effetto "lag" tra le pagine).
class RottaTortora<T> extends CupertinoPageRoute<T> {
  RottaTortora({required WidgetBuilder builder, super.settings, super.fullscreenDialog})
      : super(builder: (context) => SfondoTortora(child: builder(context)));
}

/// Riquadro con bordo dorato (gradiente oro) e interno pieno.
class CorniceOro extends StatelessWidget {
  final Widget child;
  final Color colore;
  final double raggio;
  final double spessore;
  final EdgeInsetsGeometry? padding;
  const CorniceOro({
    super.key,
    required this.child,
    this.colore = avorio,
    this.raggio = 14,
    this.spessore = 2,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: gradienteOro,
        borderRadius: BorderRadius.circular(raggio),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      padding: EdgeInsets.all(spessore),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: colore,
          borderRadius: BorderRadius.circular(raggio - spessore),
        ),
        child: child,
      ),
    );
  }
}

/// Icona quadrata dell'app con bordo dorato.
class IconaOro extends StatelessWidget {
  final IconData icona;
  final double lato;
  const IconaOro({super.key, required this.icona, this.lato = 84});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: lato,
      height: lato,
      child: CorniceOro(
        colore: marrone,
        raggio: lato * 0.26,
        spessore: 3,
        child: Center(
          child: ShaderMask(
            shaderCallback: (r) => gradienteOro.createShader(r),
            child: Icon(icona, size: lato * 0.55, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

/// Bottone con bordo dorato. [principale] = pieno marrone, testo avorio.
class BottoneOro extends StatelessWidget {
  final String testo;
  final IconData? icona;
  final VoidCallback? onTap;
  final bool principale;
  final Color? colore;
  final double altezza;
  const BottoneOro({
    super.key,
    required this.testo,
    this.icona,
    this.onTap,
    this.principale = false,
    this.colore,
    this.altezza = 56,
  });

  @override
  Widget build(BuildContext context) {
    final sfondo = colore ?? (principale ? marrone : avorio);
    final testoColore = (colore != null || principale) ? avorio : marrone;
    return SizedBox(
      height: altezza,
      width: double.infinity,
      child: CorniceOro(
        colore: sfondo,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (icona != null) ...[
                      Icon(icona, size: 22, color: principale ? oroChiaro : oro),
                      const SizedBox(width: 10),
                    ],
                    Text(testo,
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w600, color: testoColore)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Barra in alto trasparente sopra lo sfondo tortora.
PreferredSizeWidget barraTortora(String titolo, {List<Widget>? azioni}) => AppBar(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      foregroundColor: marrone,
      centerTitle: true,
      elevation: 0,
      title: Text(titolo,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: marrone)),
      actions: azioni,
    );
