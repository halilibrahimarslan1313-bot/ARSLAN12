import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'main.dart' show AnaEkran;

void main() => runApp(MaterialApp(
      title: 'Cim Enerji',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark, colorSchemeSeed: Colors.blue),
      home: const ProjeEkrani(),
    ));

class ProjeEkrani extends StatefulWidget {
  const ProjeEkrani({super.key});

  @override
  State<ProjeEkrani> createState() => _ProjeEkraniState();
}

class _ProjeEkraniState extends State<ProjeEkrani> {
  final List<(Offset, Offset, int)> isaretler = [];
  Uint8List? resim;
  Offset? bas, son;
  int masaSira = 2;
  String sonuc = '';

  Future<void> _yukle() async {
    final dosya = await openFile();
    if (dosya == null) return;
    final veri = await dosya.readAsBytes();
    if (!mounted) return;
    setState(() {
      resim = veri;
      isaretler.clear();
      sonuc = '';
    });
  }

  Future<int?> _sayiSor(String ilk) {
    var deger = ilk;
    return showDialog<int>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Bu sırada kaç panel var?'),
        content: TextFormField(
          initialValue: ilk,
          autofocus: true,
          keyboardType: TextInputType.number,
          onChanged: (v) => deger = v,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Vazgeç')),
          FilledButton(
              onPressed: () => Navigator.pop(c, int.tryParse(deger)),
              child: const Text('Tamam')),
        ],
      ),
    );
  }

  Future<void> _bitir() async {
    final a = bas, b = son;
    if (a == null || b == null) return;
    var tahmin = '';
    if (isaretler.isNotEmpty) {
      final (x, y, n) = isaretler.first;
      tahmin = '${((b - a).distance / (y - x).distance * n).round()}';
    }
    final adet = (b - a).distance < 5 ? null : await _sayiSor(tahmin);
    if (!mounted) return;
    setState(() {
      if (adet != null && adet > 0) {
        isaretler.add((a, b, adet));
        sonuc = '';
      }
      bas = null;
    });
  }

  void _hesapla() {
    final sira = isaretler.length;
    final panel = isaretler.fold<int>(0, (t, e) => t + e.$3);
    setState(() => sonuc = '${(sira / masaSira).ceil()} masa, $sira sıra, $panel panel');
  }

  Widget _proje(Uint8List veri) => InteractiveViewer(
        maxScale: 20,
        child: SizedBox.expand(
          child: FittedBox(
            child: Stack(children: [
              Image.memory(veri,
                  errorBuilder: (_, __, ___) => const Text('Bu dosya resim değil')),
              Positioned.fill(
                child: RawGestureDetector(
                  behavior: HitTestBehavior.opaque,
                  gestures: {
                    LongPressGestureRecognizer:
                        GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
                      () => LongPressGestureRecognizer(duration: const Duration(seconds: 2)),
                      (g) => g
                        ..onLongPressStart = ((d) => setState(() {
                              bas = d.localPosition;
                              son = d.localPosition;
                            }))
                        ..onLongPressMoveUpdate =
                            ((d) => setState(() => son = d.localPosition))
                        ..onLongPressEnd = ((_) => _bitir()),
                    ),
                  },
                  child: CustomPaint(painter: IsaretCizici(isaretler, bas, son)),
                ),
              ),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Proje'), actions: [
          TextButton(
            onPressed: () => Navigator.push(
                context, MaterialPageRoute<void>(builder: (_) => const AnaEkran())),
            child: const Text('Robot paneli'),
          ),
        ]),
        body: SafeArea(
          child: Column(children: [
            Text(sonuc.isEmpty ? 'İşaretli sıra: ${isaretler.length}' : sonuc,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                FilledButton(onPressed: _yukle, child: const Text('Proje yükle')),
                DropdownButton<int>(
                  value: masaSira,
                  items: [
                    for (var i = 1; i <= 4; i++)
                      DropdownMenuItem(value: i, child: Text('Masada $i sıra')),
                  ],
                  onChanged: (v) => setState(() {
                    masaSira = v ?? masaSira;
                    sonuc = '';
                  }),
                ),
                FilledButton.tonal(onPressed: _hesapla, child: const Text('Hesapla')),
                OutlinedButton(
                  onPressed: isaretler.isEmpty
                      ? null
                      : () => setState(() {
                            isaretler.removeLast();
                            sonuc = '';
                          }),
                  child: const Text('Geri al'),
                ),
              ],
            ),
            Expanded(
              child: resim == null
                  ? const Center(child: Text('Projenin resmini yükle'))
                  : _proje(resim!),
            ),
          ]),
        ),
      );
}

class IsaretCizici extends CustomPainter {
  IsaretCizici(this.isaretler, this.bas, this.son);

  final List<(Offset, Offset, int)> isaretler;
  final Offset? bas, son;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.longestSide / 60;
    final boya = Paint()
      ..color = Colors.red
      ..strokeWidth = k / 5;
    void ok(Offset a, Offset b) {
      final aci = (b - a).direction;
      canvas.drawLine(a, b, boya);
      canvas.drawLine(b, b - Offset.fromDirection(aci - 0.5, k), boya);
      canvas.drawLine(b, b - Offset.fromDirection(aci + 0.5, k), boya);
      canvas.drawCircle(a, k / 3, boya);
    }

    for (var i = 0; i < isaretler.length; i++) {
      final (a, b, adet) = isaretler[i];
      ok(a, b);
      TextPainter(
        text: TextSpan(
          text: '${i + 1}. sıra: $adet',
          style: TextStyle(color: Colors.white, backgroundColor: Colors.red, fontSize: k),
        ),
        textDirection: TextDirection.ltr,
      )
        ..layout()
        ..paint(canvas, a);
    }
    final a = bas, b = son;
    if (a != null && b != null) ok(a, b);
  }

  @override
  bool shouldRepaint(IsaretCizici oldDelegate) => true;
}
