import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'tarama.dart';

const robotAdresi = '192.168.4.1';

void main() => runApp(const CimApp());

class CimApp extends StatelessWidget {
  const CimApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Cim Enerji',
        theme: ThemeData(colorSchemeSeed: const Color(0xFF0B5C8C), useMaterial3: true),
        home: const AnaEkran(),
      );
}

class AnaEkran extends StatefulWidget {
  const AnaEkran({super.key});

  @override
  State<AnaEkran> createState() => _AnaEkranState();
}

class _AnaEkranState extends State<AnaEkran> {
  final Map<String, Panel> paneller = {};
  int siraSayisi = 4;
  int panelSayisi = 20;
  int masaBasinaSira = 2;
  int aktifSira = 1;
  String durum = 'Bağlı değil';
  Timer? zamanlayici;
  bool mesgul = false;

  @override
  void initState() {
    super.initState();
    _yukle();
    zamanlayici = Timer.periodic(const Duration(seconds: 1), (_) => _esitle());
  }

  @override
  void dispose() {
    zamanlayici?.cancel();
    super.dispose();
  }

  Future<void> _yukle() async {
    final p = await SharedPreferences.getInstance();
    final kayit = p.getString('tarama');
    if (kayit == null || !mounted) return;
    setState(() {
      for (final e in jsonDecode(kayit) as List) {
        final panel = Panel.fromJson(e as Map<String, dynamic>);
        paneller[panel.anahtar] = panel;
      }
    });
  }

  String _json() => jsonEncode(paneller.values.map((e) => e.toJson()).toList());

  Future<void> _kaydet() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('tarama', _json());
  }

  Future<http.Response> _istek(String yol, [Map<String, String>? q]) => http
      .get(Uri.http(robotAdresi, yol, q))
      .timeout(const Duration(seconds: 2));

  /// Robottaki sonuçları çeker. Her istek robot için "uygulama bağlı" sinyalidir.
  Future<void> _esitle() async {
    if (mesgul) return;
    mesgul = true;
    try {
      final yanit = await _istek('/results');
      if (yanit.statusCode != 200) throw Exception('HTTP ${yanit.statusCode}');
      final veri = jsonDecode(yanit.body) as Map<String, dynamic>;
      for (final e in veri['paneller'] as List) {
        final panel = Panel.fromJson(e as Map<String, dynamic>);
        paneller[panel.anahtar] = panel;
      }
      await _kaydet();
      if (mounted) setState(() => durum = veri['durum'] as String);
    } catch (_) {
      if (mounted) setState(() => durum = 'Bağlı değil');
    } finally {
      mesgul = false;
    }
  }

  Future<void> _komut(String yol, [Map<String, String>? q]) async {
    try {
      final yanit = await _istek(yol, q);
      if (yanit.statusCode != 200) _mesaj('Robot komutu reddetti: ${yanit.body}');
    } catch (_) {
      _mesaj('Robota ulaşılamadı. Robotun Wi-Fi ağına bağlanın.');
    }
  }

  void _mesaj(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _sifirla() async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Günlük veriler silinsin mi?'),
        content: const Text('Silmeden önce yedek alınır.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Reddet')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Onayla')),
        ],
      ),
    );
    if (onay != true) return;
    try {
      final yanit = await _istek('/reset');
      if (yanit.statusCode != 200) throw Exception();
    } catch (_) {
      _mesaj('Sıfırlanmadı. Önce robota bağlanın ve robotu durdurun.');
      return;
    }
    final p = await SharedPreferences.getInstance();
    await p.setString('yedek', _json());
    await p.remove('tarama');
    if (mounted) setState(paneller.clear);
  }

  Widget _secici(String ad, int deger, int enAz, int enCok, ValueChanged<int> degisti) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$ad: $deger'),
          IconButton(
              onPressed: deger > enAz ? () => setState(() => degisti(deger - 1)) : null,
              icon: const Icon(Icons.remove)),
          IconButton(
              onPressed: deger < enCok ? () => setState(() => degisti(deger + 1)) : null,
              icon: const Icon(Icons.add)),
        ],
      );

  Widget _kutu(int sira, int no) {
    final panel = paneller['$sira-$no'];
    final renk = panel == null
        ? Colors.grey.shade400
        : (panel.hatali ? Colors.red : Colors.green);
    return GestureDetector(
      onTap: panel == null
          ? () => setState(() => aktifSira = sira)
          : () => _mesaj('${konum(sira, masaBasinaSira)}, $no. Panel: '
              '${panel.sicaklik.toStringAsFixed(1)} °C'),
      child: Container(
        width: 36,
        height: 48,
        margin: const EdgeInsets.all(2),
        color: renk,
        alignment: Alignment.center,
        child: Text('$no'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hatali = paneller.values.where((e) => e.hatali).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Cim Enerji')),
      body: SafeArea(
        child: Column(children: [
          Text('$durum. Taranan: ${paneller.length}, hatalı: $hatali'),
          Wrap(alignment: WrapAlignment.center, spacing: 12, children: [
            _secici('Sıra', siraSayisi, 1, 100, (v) {
              siraSayisi = v;
              if (aktifSira > v) aktifSira = v;
            }),
            _secici('Panel', panelSayisi, 1, 100, (v) => panelSayisi = v),
            _secici('Masadaki sıra', masaBasinaSira, 1, 4, (v) => masaBasinaSira = v),
          ]),
          Expanded(
            child: InteractiveViewer(
              constrained: false,
              minScale: 0.2,
              maxScale: 3,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var s = 1; s <= siraSayisi; s++) ...[
                      Text('${konum(s, masaBasinaSira)}${s == aktifSira ? ' (seçili)' : ''}'),
                      Row(children: [
                        for (var n = 1; n <= panelSayisi; n++) _kutu(s, n),
                      ]),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Wrap(spacing: 8, children: [
              FilledButton(
                onPressed: () =>
                    _komut('/start', {'sira': '$aktifSira', 'adet': '$panelSayisi'}),
                child: const Text('Başlat'),
              ),
              FilledButton.tonal(onPressed: () => _komut('/stop'), child: const Text('Durdur')),
              OutlinedButton(onPressed: _sifirla, child: const Text('Günlük verileri sıfırla')),
            ]),
          ),
        ]),
      ),
    );
  }
}
