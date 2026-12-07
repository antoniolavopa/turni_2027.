import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import 'comune.dart';

// ===========================================================================
// DOCUMENTI: i PDF creati dall'app (es. analisi busta paga),
// salvati nella memoria dell'app sul telefono.
// ===========================================================================

class Documenti {
  Documenti._();

  /// Avvisa le schermate quando un documento viene aggiunto o eliminato.
  static final ValueNotifier<int> cambiamenti = ValueNotifier(0);

  static Future<Directory> cartella() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/Documenti');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Salva (o sovrascrive) un PDF e restituisce il file.
  static Future<File> salva(String nome, List<int> bytes) async {
    final dir = await cartella();
    final file = File('${dir.path}/$nome.pdf');
    await file.writeAsBytes(bytes, flush: true);
    cambiamenti.value++;
    return file;
  }

  static Future<List<File>> elenco() async {
    if (kIsWeb) return [];
    final dir = await cartella();
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.pdf'))
        .toList();
    files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    return files;
  }

  static Future<void> elimina(File f) async {
    if (await f.exists()) await f.delete();
    cambiamenti.value++;
  }

  static String nome(File f) {
    final n = f.uri.pathSegments.last;
    return n.toLowerCase().endsWith('.pdf') ? n.substring(0, n.length - 4) : n;
  }
}

String _dataBreve(DateTime d) {
  const mesi = ['gen', 'feb', 'mar', 'apr', 'mag', 'giu', 'lug', 'ago', 'set', 'ott', 'nov', 'dic'];
  return '${d.day} ${mesi[d.month - 1]} ${d.year}';
}

void apriDocumento(BuildContext context, File f) {
  Navigator.of(context).push(CupertinoPageRoute(builder: (_) => VisualizzaPdfPage(file: f)));
}

// ---------------------------------------------------------------------------
// Elenco documenti
// ---------------------------------------------------------------------------

class DocumentiPage extends StatelessWidget {
  const DocumentiPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barraTortora('Documenti'),
      body: ValueListenableBuilder<int>(
        valueListenable: Documenti.cambiamenti,
        builder: (context, _, _) => FutureBuilder<List<File>>(
          future: Documenti.elenco(),
          builder: (context, snap) {
            if (!snap.hasData) {
              return const Center(child: CupertinoActivityIndicator(radius: 14));
            }
            final files = snap.data!;
            if (files.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(28),
                child: Center(
                  child: Text(
                      'Nessun documento.\nUsa "Esamina busta paga": l\'analisi in PDF verrà salvata qui.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: marrone, height: 1.4)),
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(6, 6, 6, 8),
                  child: Text('ANALISI BUSTE PAGA',
                      style: TextStyle(fontSize: 13, color: Color(0xFF6B5D50), letterSpacing: 0.3)),
                ),
                for (final f in files)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Dismissible(
                      key: ValueKey(f.path),
                      direction: DismissDirection.endToStart,
                      confirmDismiss: (_) async =>
                          await showCupertinoDialog<bool>(
                            context: context,
                            builder: (c) => CupertinoAlertDialog(
                              title: const Text('Eliminare il documento?'),
                              content: Text(Documenti.nome(f)),
                              actions: [
                                CupertinoDialogAction(
                                    onPressed: () => Navigator.pop(c, false),
                                    child: const Text('Annulla')),
                                CupertinoDialogAction(
                                    isDestructiveAction: true,
                                    onPressed: () => Navigator.pop(c, true),
                                    child: const Text('Elimina')),
                              ],
                            ),
                          ) ??
                          false,
                      onDismissed: (_) => Documenti.elimina(f),
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 24),
                        decoration: BoxDecoration(
                            color: const Color(0xFFB3261E), borderRadius: BorderRadius.circular(14)),
                        child: const Icon(CupertinoIcons.trash_fill, color: Colors.white),
                      ),
                      child: GestureDetector(
                        onTap: () => apriDocumento(context, f),
                        child: CorniceOro(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(children: [
                            Container(
                              width: 38,
                              height: 46,
                              alignment: Alignment.bottomCenter,
                              padding: const EdgeInsets.only(bottom: 6),
                              decoration: BoxDecoration(
                                  color: const Color(0xFFB3261E),
                                  borderRadius: BorderRadius.circular(6)),
                              child: const Text('PDF',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(Documenti.nome(f),
                                    style: const TextStyle(
                                        fontSize: 15, fontWeight: FontWeight.w700, color: marrone)),
                                Text('creato il ${_dataBreve(f.lastModifiedSync())}',
                                    style: const TextStyle(fontSize: 12, color: Color(0xFF6B5D50))),
                              ]),
                            ),
                            const Icon(CupertinoIcons.chevron_forward,
                                color: Color(0xFF6B5D50), size: 18),
                          ]),
                        ),
                      ),
                    ),
                  ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(6, 4, 6, 0),
                  child: Text('Tocca un documento per aprirlo. Scorri verso sinistra per eliminarlo.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF6B5D50))),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Visualizzatore PDF
// ---------------------------------------------------------------------------

class VisualizzaPdfPage extends StatelessWidget {
  final File file;
  const VisualizzaPdfPage({super.key, required this.file});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barraTortora(Documenti.nome(file)),
      body: FutureBuilder<Uint8List>(
        future: file.readAsBytes(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CupertinoActivityIndicator(radius: 14));
          }
          return Container(
            color: const Color(0xFFE9E4DC),
            child: SfPdfViewer.memory(snap.data!, pageSpacing: 8),
          );
        },
      ),
    );
  }
}
