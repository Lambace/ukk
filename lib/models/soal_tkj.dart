enum TipeSoalTkj { pilihanGanda, essay, pencocokan }

enum LevelTkj { mudah, sedang, sulit }

class PasanganTkj {
  final String kiri;
  final String kanan;

  const PasanganTkj(this.kiri, this.kanan);

  Map<String, dynamic> toJson() => {'kiri': kiri, 'kanan': kanan};

  factory PasanganTkj.fromJson(Map<String, dynamic> json) =>
      PasanganTkj(json['kiri'] as String, json['kanan'] as String);
}

class SoalTkj {
  final String pertanyaan;
  final TipeSoalTkj tipe;
  final String kategori;
  final LevelTkj level;
  final List<String> options;
  final int correctIndex;
  final String penjelasan;
  final List<String> kataKunci;
  final List<PasanganTkj> pasangan;

  const SoalTkj({
    required this.pertanyaan,
    required this.tipe,
    required this.kategori,
    required this.level,
    this.options = const [],
    this.correctIndex = 0,
    this.penjelasan = '',
    this.kataKunci = const [],
    this.pasangan = const [],
  });

  Map<String, dynamic> toJson() => {
    'pertanyaan': pertanyaan,
    'tipe': tipe.name,
    'kategori': kategori,
    'level': level.name,
    'options': options,
    'correctIndex': correctIndex,
    'penjelasan': penjelasan,
    'kataKunci': kataKunci,
    'pasangan': pasangan.map((e) => e.toJson()).toList(),
  };

  factory SoalTkj.fromJson(Map<String, dynamic> json) => SoalTkj(
    pertanyaan: json['pertanyaan']?.toString() ?? '',
    tipe: TipeSoalTkj.values.firstWhere(
      (e) => e.name == json['tipe'],
      orElse: () => TipeSoalTkj.pilihanGanda,
    ),
    kategori: json['kategori']?.toString() ?? '',
    level: LevelTkj.values.firstWhere(
      (e) => e.name == json['level'],
      orElse: () => LevelTkj.sedang,
    ),
    options: (json['options'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList(),
    correctIndex: json['correctIndex'] is int
        ? json['correctIndex'] as int
        : int.tryParse('${json['correctIndex']}') ?? 0,
    penjelasan: json['penjelasan']?.toString() ?? '',
    kataKunci: (json['kataKunci'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList(),
    pasangan: (json['pasangan'] as List<dynamic>? ?? [])
        .map((e) => PasanganTkj.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
  );
}

class LangkahKerjaTkj {
  final String judul;
  final String isi;
  bool dipilih;

  LangkahKerjaTkj({
    required this.judul,
    required this.isi,
    this.dipilih = true,
  });

  Map<String, dynamic> toJson() => {'judul': judul, 'isi': isi};

  factory LangkahKerjaTkj.fromJson(Map<String, dynamic> json) =>
      LangkahKerjaTkj(
        judul: json['judul'] as String,
        isi: json['isi'] as String,
      );
}
