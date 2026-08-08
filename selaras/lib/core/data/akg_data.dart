class AKGItem {
  final String nutrient;
  final String dailyRequirement;
  final String unit;
  final String primarySource;
  final String healthFunction;

  const AKGItem({
    required this.nutrient,
    required this.dailyRequirement,
    required this.unit,
    required this.primarySource,
    required this.healthFunction,
  });
}

class AKGData {
  AKGData._();

  /// Mendapatkan referensi Angka Kecukupan Gizi (AKG) berdasarkan usia & gender
  static List<AKGItem> getAKGForUser({required int age, required String gender}) {
    final isMale = gender == 'male';

    return [
      AKGItem(
        nutrient: 'Vitamin A',
        dailyRequirement: isMale ? '650' : '600',
        unit: 'mcg RE',
        primarySource: 'Wortel, Hati Ayam, Bayam, Telur',
        healthFunction: 'Menjaga kesehatan mata, imun, dan pertumbuhan sel.',
      ),
      AKGItem(
        nutrient: 'Vitamin C',
        dailyRequirement: isMale ? '90' : '75',
        unit: 'mg',
        primarySource: 'Jeruk, Jambu Biji, Brokoli, Cabai',
        healthFunction: 'Antioksidan, pembentukan kolagen, imunitas tubuh.',
      ),
      AKGItem(
        nutrient: 'Vitamin D',
        dailyRequirement: '15',
        unit: 'mcg (600 IU)',
        primarySource: 'Sinar Matahari Pagi, Ikan Salmon, Susu, Telur',
        healthFunction: 'Penyerapan kalsium, kesehatan tulang & gigi.',
      ),
      AKGItem(
        nutrient: 'Vitamin E',
        dailyRequirement: '15',
        unit: 'mg',
        primarySource: 'Kacang Almond, Biji Bunga Matahari, Minyak Zaitun',
        healthFunction: 'Melindungi sel dari radikal bebas & penuaan dini.',
      ),
      AKGItem(
        nutrient: 'Vitamin B12',
        dailyRequirement: '4.0',
        unit: 'mcg',
        primarySource: 'Daging Sapi, Ikan, Susu, Tempe (fermentasi)',
        healthFunction: 'Pembentukan sel darah merah & fungsi saraf.',
      ),
      AKGItem(
        nutrient: 'Kalsium',
        dailyRequirement: age >= 50 ? '1200' : '1000',
        unit: 'mg',
        primarySource: 'Susu, Keju, Tahu, Yoghurt, Ikan Teri',
        healthFunction: 'Kepadatan tulang & otot.',
      ),
      AKGItem(
        nutrient: 'Zat Besi (Iron)',
        dailyRequirement: isMale ? '9' : (age <= 49 ? '18' : '8'),
        unit: 'mg',
        primarySource: 'Daging Merah, Bayam, Hati, Kacang Merah',
        healthFunction: 'Mencegah anemia & pembentukan hemoglobin.',
      ),
      AKGItem(
        nutrient: 'Zinc (Seng)',
        dailyRequirement: isMale ? '11' : '8',
        unit: 'mg',
        primarySource: 'Kerang, Daging Ayam, Kacang-kacangan',
        healthFunction: 'Penyembuhan luka & metabolisme imun.',
      ),
    ];
  }
}
