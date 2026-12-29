/// Tarama verisi: masa/sıra eşlemesi ve panel durumları.
class Panel {
  Panel({required this.sira, required this.no, required this.hatali, required this.sicaklik});

  final int sira; // 1'den başlayan genel sıra numarası
  final int no; // sıra içindeki panel numarası
  final bool hatali;
  final double sicaklik;

  String get anahtar => '$sira-$no';

  Map<String, dynamic> toJson() =>
      {'sira': sira, 'no': no, 'hatali': hatali, 'sicaklik': sicaklik};

  factory Panel.fromJson(Map<String, dynamic> j) => Panel(
        sira: (j['sira'] as num).toInt(),
        no: (j['no'] as num).toInt(),
        hatali: j['hatali'] as bool,
        sicaklik: (j['sicaklik'] as num).toDouble(),
      );
}

String konum(int sira, int masaBasinaSira) {
  final masa = (sira - 1) ~/ masaBasinaSira + 1;
  final ic = (sira - 1) % masaBasinaSira + 1;
  return '$masa. Masa, $ic. Sıra';
}
