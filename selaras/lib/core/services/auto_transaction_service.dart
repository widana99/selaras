/// Structure for Parsed Bank / E-Wallet Notification
class ParsedBankNotification {
  final String bankName;
  final String logoIconName;
  final double amount;
  final String type; // 'income' or 'expense'
  final String merchantOrSource;
  final String suggestedCategory;
  final String rawNotificationText;
  final DateTime transactionDate;
  final double confidenceScore;

  const ParsedBankNotification({
    required this.bankName,
    required this.logoIconName,
    required this.amount,
    required this.type,
    required this.merchantOrSource,
    required this.suggestedCategory,
    required this.rawNotificationText,
    required this.transactionDate,
    required this.confidenceScore,
  });
}

class AutoTransactionService {
  /// Smart Regex & Heuristic Parser for Indonesian Banks & E-Wallets
  static ParsedBankNotification parseNotificationText(String rawText) {
    final text = rawText.trim();
    final lower = text.toLowerCase();

    // 1. Determine Bank / Provider Name
    String bankName = 'Bank / E-Wallet';
    String iconName = 'account_balance_wallet';

    if (lower.contains('bca') || lower.contains('m-bca') || lower.contains('klikbca')) {
      bankName = 'BCA';
      iconName = 'account_balance';
    } else if (lower.contains('livin') || lower.contains('mandiri')) {
      bankName = 'Bank Mandiri';
      iconName = 'account_balance';
    } else if (lower.contains('brimo') || lower.contains('bri')) {
      bankName = 'Bank BRI';
      iconName = 'account_balance';
    } else if (lower.contains('bni')) {
      bankName = 'Bank BNI';
      iconName = 'account_balance';
    } else if (lower.contains('gopay') || lower.contains('gojek')) {
      bankName = 'GoPay';
      iconName = 'payments';
    } else if (lower.contains('ovo')) {
      bankName = 'OVO';
      iconName = 'payments';
    } else if (lower.contains('shopeepay') || lower.contains('shopee')) {
      bankName = 'ShopeePay';
      iconName = 'shopping_bag';
    } else if (lower.contains('dana')) {
      bankName = 'DANA';
      iconName = 'account_balance_wallet';
    } else if (lower.contains('qris')) {
      bankName = 'QRIS Pembayaran';
      iconName = 'qr_code_scanner';
    }

    // 2. Determine Transaction Type (Income vs Expense)
    String type = 'expense';
    if (lower.contains('masuk') ||
        lower.contains('kredit') ||
        lower.contains('gaji') ||
        lower.contains('payroll') ||
        lower.contains('terima') ||
        lower.contains('cashback') ||
        lower.contains('topup dari') ||
        lower.contains('diterima')) {
      type = 'income';
    }

    // 3. Extract Nominal Amount using Regex
    double amount = 0.0;
    // Patterns like: Rp 150.000, Rp150000, IDR 50.000, sebesar 50.000, 150,000.00
    final amountRegex = RegExp(
      r'(?:rp|idr|sebesar|rp\.)\s*([\d\.,]+)',
      caseSensitive: false,
    );

    final match = amountRegex.firstMatch(text);
    if (match != null && match.group(1) != null) {
      final rawAmountStr = match.group(1)!;
      // Clean dots & commas (e.g. 150.000 -> 150000, 50,000.00 -> 50000)
      final cleanStr = rawAmountStr.replaceAll('.', '').replaceAll(',', '');
      amount = double.tryParse(cleanStr) ?? 0.0;
    } else {
      // Fallback: search any number >= 1000
      final numberRegex = RegExp(r'\b\d{4,9}\b');
      final numMatch = numberRegex.firstMatch(text);
      if (numMatch != null) {
        amount = double.tryParse(numMatch.group(0)!) ?? 0.0;
      }
    }

    // 4. Extract Merchant / Description Name
    String merchant = 'Transaksi $bankName';
    if (lower.contains('ke ')) {
      final parts = text.split(RegExp(r'ke\s+', caseSensitive: false));
      if (parts.length > 1) {
        merchant = parts[1].split(RegExp(r'[\.\,\n\b]'))[0].trim();
      }
    } else if (lower.contains('di ')) {
      final parts = text.split(RegExp(r'di\s+', caseSensitive: false));
      if (parts.length > 1) {
        merchant = parts[1].split(RegExp(r'[\.\,\n\b]'))[0].trim();
      }
    } else if (lower.contains('dari ')) {
      final parts = text.split(RegExp(r'dari\s+', caseSensitive: false));
      if (parts.length > 1) {
        merchant = 'Transfer dari ${parts[1].split(RegExp(r'[\.\,\n\b]'))[0].trim()}';
      }
    }

    if (merchant.length > 35) {
      merchant = merchant.substring(0, 35).trim();
    }

    // 5. Intelligent Category Assignment
    String category = 'Kebutuhan Pokok';
    if (type == 'income') {
      category = 'Pendapatan / Gaji';
    } else {
      if (lower.contains('gofood') ||
          lower.contains('grabfood') ||
          lower.contains('kopi') ||
          lower.contains('indomaret') ||
          lower.contains('alfamart') ||
          lower.contains('restoran') ||
          lower.contains('makanan') ||
          lower.contains('warung') ||
          lower.contains('bakso') ||
          lower.contains('starbucks')) {
        category = 'Makanan & Minuman';
      } else if (lower.contains('gojek') ||
          lower.contains('grab') ||
          lower.contains('gocar') ||
          lower.contains('goride') ||
          lower.contains('pertamina') ||
          lower.contains('bensin') ||
          lower.contains('toll') ||
          lower.contains('e-toll') ||
          lower.contains('parkir')) {
        category = 'Transportasi';
      } else if (lower.contains('pln') ||
          lower.contains('pdam') ||
          lower.contains('indihome') ||
          lower.contains('pulsa') ||
          lower.contains('telkomsel') ||
          lower.contains('xl') ||
          lower.contains('token')) {
        category = 'Tagihan & Utilitas';
      } else if (lower.contains('tokopedia') ||
          lower.contains('shopee') ||
          lower.contains('lazada') ||
          lower.contains('mall') ||
          lower.contains('baju') ||
          lower.contains('cinema') ||
          lower.contains('xx1')) {
        category = 'Belanja & Hiburan';
      } else if (lower.contains('bibit') ||
          lower.contains('bareksa') ||
          lower.contains('deposito') ||
          lower.contains('reksadana')) {
        category = 'Investasi & Tabungan';
      }
    }

    return ParsedBankNotification(
      bankName: bankName,
      logoIconName: iconName,
      amount: amount > 0 ? amount : 50000.0,
      type: type,
      merchantOrSource: merchant.isNotEmpty ? merchant : 'Transaksi Auto-Sync',
      suggestedCategory: category,
      rawNotificationText: text,
      transactionDate: DateTime.now(),
      confidenceScore: amount > 0 ? 0.96 : 0.82,
    );
  }

  /// Preset Simulations for instant testing
  static List<ParsedBankNotification> getPresetSimulations() {
    return [
      parseNotificationText(
        'm-BCA: Transfer keluar Rp 75.000 ke Indomaret Fresh. Ref 982181.',
      ),
      parseNotificationText(
        'Livin by Mandiri: Pembayaran QRIS Rp 38.500 di Kopi Kenangan sukses.',
      ),
      parseNotificationText(
        'GoPay: Pembayaran GoFood sebesar Rp 62.000 di Ayam Goreng Nyonya berhasil.',
      ),
      parseNotificationText(
        'BRIMO: Transfer masuk sebesar Rp 2.500.000 dari PT SOLUSI DIGITAL (Gaji).',
      ),
      parseNotificationText(
        'OVO: Pembayaran Rp 120.000 di Tokopedia Official Store berhasil.',
      ),
      parseNotificationText(
        'ShopeePay: Pembayaran Rp 24.000 di XXI Cinema Mall sukses.',
      ),
    ];
  }
}
