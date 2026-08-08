import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import '../../profile/models/user_profile.dart';
import '../../finance/models/transaction.dart';
import '../../nutrition/models/food_models.dart';
import '../../insights/data/insights_service.dart';

class PdfReportData {
  final UserProfile? profile;
  final String periodName; // e.g. "Agustus 2026"
  final DateTime generatedAt;
  final List<Transaction> transactions;
  final Map<String, double> categoryBudgets;
  final Map<String, double> categorySpent;
  final List<FoodLog> foodLogs;
  final double totalWaterMl;
  final int waterGoalMl;
  final List<Map<String, dynamic>> supplements;
  final CrossInsightData? crossInsight;

  PdfReportData({
    required this.profile,
    required this.periodName,
    required this.generatedAt,
    required this.transactions,
    required this.categoryBudgets,
    required this.categorySpent,
    required this.foodLogs,
    required this.totalWaterMl,
    required this.waterGoalMl,
    required this.supplements,
    required this.crossInsight,
  });
}


class PdfReportService {
  /// Generate full PDF document bytes
  static Future<Uint8List> generateReport(PdfReportData data) async {
    final pdf = pw.Document(
      title: 'Laporan Jurnal Selaras - ${data.periodName}',
      author: 'Selaras App',
    );

    final currencyFormat = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    final dateFormat = DateFormat('dd MMMM yyyy', 'id_ID');

    // Theme Colors
    final primaryColor = PdfColor.fromHex('#1C4E45'); // Teal
    final nutritionColor = PdfColor.fromHex('#9C6A1F'); // Ochre
    final hydrationColor = PdfColor.fromHex('#3C5C77'); // Dusty Blue
    final paperColor = PdfColor.fromHex('#F8F6F1'); // Warm paper
    final textColor = PdfColor.fromHex('#24261F'); // Ink
    final grayColor = PdfColor.fromHex('#757575');
    final lightGrayColor = PdfColor.fromHex('#E0E0E0');

    // Calculations
    double totalIncome = 0;
    double totalExpense = 0;
    for (var tx in data.transactions) {
      if (tx.type == 'income') {
        totalIncome += tx.amount;
      } else {
        totalExpense += tx.amount;
      }
    }

    double totalCalories = 0;
    double totalProtein = 0;
    double totalCarbs = 0;
    double totalFat = 0;
    for (var log in data.foodLogs) {
      totalCalories += log.calories;
      totalProtein += log.proteinG;
      totalCarbs += log.carbsG;
      totalFat += log.fatG;
    }
    int totalDaysLogged = data.foodLogs.isNotEmpty ? 30 : 1;
    double avgDailyCalories = totalCalories / totalDaysLogged;

    final userName = data.profile?.fullName ?? 'Pengguna Selaras';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Header Title Box
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: paperColor,
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(color: primaryColor, width: 1.5),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'SELARAS JOURNAL REPORT',
                        style: pw.TextStyle(
                          color: primaryColor,
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Laporan Terpadu Keuangan & Kesehatan Personal',
                        style: pw.TextStyle(
                          color: textColor,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        data.periodName,
                        style: pw.TextStyle(
                          color: primaryColor,
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Dicetak: ${dateFormat.format(data.generatedAt)}',
                        style: pw.TextStyle(color: grayColor, fontSize: 8),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),

            // Profile Summary Card
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: lightGrayColor),
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Nama: $userName', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
                      pw.Text('Usia / Gender: ${data.profile?.age ?? 25} th / ${data.profile?.gender == 'male' ? 'Laki-laki' : 'Perempuan'}', style: const pw.TextStyle(fontSize: 10)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Berat / Tinggi: ${data.profile?.weightKg ?? 65} kg / ${data.profile?.heightCm ?? 170} cm', style: const pw.TextStyle(fontSize: 10)),
                      pw.Text('Pemasukan Bulanan: ${currencyFormat.format(data.profile?.monthlyIncome ?? 0)}', style: const pw.TextStyle(fontSize: 10)),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),

            // SECTION 1: KEUANGAN
            _buildSectionHeader('1. RINGKASAN KEUANGAN PRIBADI', primaryColor),
            pw.SizedBox(height: 8),
            pw.Row(
              children: [
                _buildStatBox('Total Pemasukan', currencyFormat.format(totalIncome), primaryColor),
                pw.SizedBox(width: 10),
                _buildStatBox('Total Pengeluaran', currencyFormat.format(totalExpense), PdfColor.fromHex('#8C3A28')),
                pw.SizedBox(width: 10),
                _buildStatBox('Net Cashflow', currencyFormat.format(totalIncome - totalExpense), totalIncome >= totalExpense ? primaryColor : PdfColor.fromHex('#8C3A28')),
              ],
            ),
            pw.SizedBox(height: 12),

            // Recent Transactions Table
            pw.Text('Riwayat Transaksi Terbaru:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
            pw.SizedBox(height: 6),
            data.transactions.isEmpty
                ? pw.Text('Belum ada transaksi tercatat pada periode ini.', style: pw.TextStyle(fontStyle: pw.FontStyle.italic, fontSize: 9))
                : pw.TableHelper.fromTextArray(
                    headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 9),
                    headerDecoration: pw.BoxDecoration(color: primaryColor),
                    cellStyle: const pw.TextStyle(fontSize: 8),
                    cellHeight: 18,
                    headers: ['Tanggal', 'Kategori', 'Keterangan', 'Jenis', 'Nominal'],
                    data: data.transactions.take(8).map((tx) {
                      return [
                        tx.transactionDate.toString().substring(0, 10),
                        tx.category?.name ?? 'Umum',
                        tx.description ?? '-',
                        tx.type == 'income' ? 'Pemasukan' : 'Pengeluaran',
                        currencyFormat.format(tx.amount),
                      ];
                    }).toList(),
                  ),

            pw.SizedBox(height: 20),

            // SECTION 2: NUTRISI & KALORI
            _buildSectionHeader('2. RINGKASAN NUTRISI & KALORI', nutritionColor),
            pw.SizedBox(height: 8),
            pw.Row(
              children: [
                _buildStatBox('Rata-rata Kalori Harian', '${avgDailyCalories.toStringAsFixed(0)} kcal', nutritionColor),
                pw.SizedBox(width: 10),
                _buildStatBox('Total Protein', '${totalProtein.toStringAsFixed(1)} g', nutritionColor),
                pw.SizedBox(width: 10),
                _buildStatBox('Total Karbo / Lemak', '${totalCarbs.toStringAsFixed(0)}g / ${totalFat.toStringAsFixed(0)}g', nutritionColor),
              ],
            ),
            pw.SizedBox(height: 12),

            // SECTION 3: HIDRASI & SUPLEMEN
            _buildSectionHeader('3. RINGKASAN HIDRASI & SUPLEMEN', hydrationColor),
            pw.SizedBox(height: 8),
            pw.Row(
              children: [
                _buildStatBox('Total Air Minum', '${(data.totalWaterMl / 1000).toStringAsFixed(1)} Liter', hydrationColor),
                pw.SizedBox(width: 10),
                _buildStatBox('Target Harian', '${(data.waterGoalMl / 1000).toStringAsFixed(1)} Liter', hydrationColor),
                pw.SizedBox(width: 10),
                _buildStatBox('Suplemen Aktif', '${data.supplements.length} Jenis', hydrationColor),
              ],
            ),
            pw.SizedBox(height: 20),

            // SECTION 4: INSIGHT GABUNGAN & REKOMENDASI PERSONAL
            _buildSectionHeader('4. INSIGHT GABUNGAN & REKOMENDASI', primaryColor),
            pw.SizedBox(height: 8),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: paperColor,
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: primaryColor),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    data.crossInsight?.insightTitle ?? 'Korelasi Pengeluaran Makanan vs Asupan Kalori',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11, color: primaryColor),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    data.crossInsight?.insightDescription ?? 'Berdasarkan data pencatatan Anda, pengeluaran untuk kategori makanan selaras dengan pola konsumsi kalori harian.',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    'Rekomendasi Selaras: ${data.crossInsight?.recommendation ?? "Jaga keseimbangan antara alokasi anggaran belanja makanan dengan pemenuhan kuota gizi seimbang harian."}',
                    style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: textColor),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 24),

            // Disclaimer & Sign-off
            pw.Divider(color: lightGrayColor),
            pw.SizedBox(height: 4),
            pw.Text(
              'Catatan: Laporan ini dibuat secara otomatis oleh Aplikasi Selaras untuk panduan pribadi dan konsultasi dengan tenaga ahli (Dokter/Ahli Gizi/Konsultan Keuangan). Data diproses secara lokal tanpa keterlibatan pihak ketiga.',
              style: pw.TextStyle(fontSize: 7, color: grayColor, fontStyle: pw.FontStyle.italic),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildSectionHeader(String title, PdfColor color) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      decoration: pw.BoxDecoration(
        color: color,
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          color: PdfColors.white,
          fontWeight: pw.FontWeight.bold,
          fontSize: 10,
        ),
      ),
    );
  }

  static pw.Widget _buildStatBox(String title, String value, PdfColor color) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: color, width: 0.8),
          borderRadius: pw.BorderRadius.circular(4),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(title, style: pw.TextStyle(fontSize: 8, color: PdfColor.fromHex('#757575'))),
            pw.SizedBox(height: 2),
            pw.Text(value, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}
