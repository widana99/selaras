class AppStrings {

  final String languageCode;

  AppStrings(this.languageCode);

  bool get isIndonesian => languageCode == 'id';

  // Navigation / Shell
  String get navHome => isIndonesian ? 'Beranda' : 'Home';
  String get navFinance => isIndonesian ? 'Keuangan' : 'Finance';
  String get navNutrition => isIndonesian ? 'Nutrisi' : 'Nutrition';
  String get navInsights => isIndonesian ? 'Insights' : 'Insights';
  String get navProfile => isIndonesian ? 'Profil' : 'Profile';

  // General Actions & Headings
  String get appTitle => 'Selaras';
  String get todayJournal => isIndonesian ? 'Jurnal Hari Ini' : "Today's Journal";
  String get settingsAndFeatures => isIndonesian ? 'Pengaturan & Fitur Lanjutan' : 'Settings & Advanced Features';
  String get themeAndLanguage => isIndonesian ? 'Tampilan & Bahasa' : 'Theme & Language';
  String get darkMode => isIndonesian ? 'Mode Gelap (Dark Mode)' : 'Dark Mode';
  String get darkModeDesc => isIndonesian ? 'Mengubah nuansa tampilan menjadi arang hangat' : 'Switch UI color scheme to warm dark charcoal';
  String get appLanguage => isIndonesian ? 'Bahasa Aplikasi' : 'App Language';
  String get indonesian => 'Bahasa Indonesia';
  String get english => 'English';
  String get pdfReportExport => isIndonesian ? 'Ekspor Laporan Jurnal (PDF)' : 'Export Journal Report (PDF)';
  String get pdfReportDesc => isIndonesian ? 'Cetak ringkasan terpadu keuangan & kesehatan' : 'Print integrated summary of finance & health';
  String get susTest => isIndonesian ? 'Pengujian Usability (SUS Test)' : 'Usability Evaluation (SUS Test)';
  String get susTestDesc => isIndonesian ? 'Evaluasi kenyamanan aplikasi (Target SUS ≥ 70)' : 'App usability evaluation (Target SUS ≥ 70)';

  // Quick Action Buttons
  String get addTransaction => isIndonesian ? '+ Transaksi' : '+ Transaction';
  String get addFood => isIndonesian ? '+ Makanan' : '+ Food';
  String get addWater => isIndonesian ? '+ Air' : '+ Water';

  // Finance
  String get totalIncome => isIndonesian ? 'Total Pemasukan' : 'Total Income';
  String get totalExpense => isIndonesian ? 'Total Pengeluaran' : 'Total Expense';
  String get remainingBudget => isIndonesian ? 'Sisa Anggaran' : 'Remaining Budget';
  String get savingsGoals => isIndonesian ? 'Target Tabungan' : 'Savings Goals';

  // Nutrition & Health
  String get calorieSummary => isIndonesian ? 'Ringkasan Kalori' : 'Calorie Summary';
  String get waterIntake => isIndonesian ? 'Asupan Air Minum' : 'Water Intake';
  String get vitaminReminders => isIndonesian ? 'Pengingat Vitamin' : 'Vitamin Reminders';
}
