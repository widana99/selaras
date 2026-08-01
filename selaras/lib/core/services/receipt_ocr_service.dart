class ScannedReceiptItem {
  final String name;
  final double price;
  final int qty;

  ScannedReceiptItem({
    required this.name,
    required this.price,
    this.qty = 1,
  });
}

class ScannedReceiptData {
  final String merchantName;
  final double totalAmount;
  final DateTime date;
  final String suggestedCategory;
  final List<ScannedReceiptItem> items;

  ScannedReceiptData({
    required this.merchantName,
    required this.totalAmount,
    required this.date,
    required this.suggestedCategory,
    required this.items,
  });
}

class ReceiptOcrService {
  /// Parses raw OCR-extracted text from an Indonesian retail receipt.
  /// Works with both clean template text and noisy ML Kit OCR output.
  static ScannedReceiptData parseReceiptText(String rawText) {
    final lines = rawText
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    String merchant = 'Toko / Merchant';
    double total = 0;
    DateTime date = DateTime.now();
    List<ScannedReceiptItem> items = [];

    // ═══ MERCHANT NAME EXTRACTION ═══
    // First non-empty line that looks like a name (not a separator or number)
    for (final line in lines) {
      if (line.contains(RegExp(r'^[-=]{3,}$'))) continue; // skip separators
      if (line.startsWith(RegExp(r'^\d{2,}'))) continue; // skip lines starting with numbers
      if (line.toLowerCase().contains('total')) continue;
      if (line.toLowerCase().contains('bayar')) continue;
      if (line.length >= 3) {
        merchant = _cleanMerchantName(line);
        break;
      }
    }

    // ═══ DATE EXTRACTION ═══
    final dateRegex = RegExp(
      r'(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})',
    );
    for (final line in lines) {
      final match = dateRegex.firstMatch(line);
      if (match != null) {
        try {
          final day = int.parse(match.group(1)!);
          final month = int.parse(match.group(2)!);
          int year = int.parse(match.group(3)!);
          if (year < 100) year += 2000;
          date = DateTime(year, month, day);
        } catch (_) {}
        break;
      }
    }

    // ═══ TOTAL EXTRACTION ═══
    // Strategy 1: Match "TOTAL/BAYAR/GRAND TOTAL" + price pattern
    final totalRegex = RegExp(
      r'(total|jumlah|grand\s*total|bayar|sub\s*total)\s*[:=]?\s*(?:Rp\.?\s*)?([0-9][0-9.,]*)',
      caseSensitive: false,
    );

    for (final line in lines) {
      // Skip "KEMBALI" (change) lines
      if (line.toLowerCase().contains('kembali')) continue;
      if (line.toLowerCase().contains('kembalian')) continue;

      final match = totalRegex.firstMatch(line);
      if (match != null) {
        final rawNum = _cleanPriceString(match.group(2)!);
        final parsed = double.tryParse(rawNum) ?? 0;
        if (parsed > total) total = parsed;
      }
    }

    // Strategy 2: Fallback — look for any line with TOTAL keyword + number
    if (total == 0) {
      final priceNumberRegex = RegExp(r'(\d{1,3}(?:[.,]\d{3})+|\d{4,})');
      for (final line in lines) {
        if (line.toLowerCase().contains('kembali')) continue;
        if (line.toLowerCase().contains('total') || line.toLowerCase().contains('bayar')) {
          final numMatches = priceNumberRegex.allMatches(line);
          for (final m in numMatches) {
            final val = double.tryParse(_cleanPriceString(m.group(0)!)) ?? 0;
            if (val > total) total = val;
          }
        }
      }
    }

    // ═══ ITEM EXTRACTION ═══
    final pricePattern = RegExp(r'(?:Rp\.?\s*)?(\d{1,3}(?:[.,]\d{3})+|\d{4,})');

    final skipWords = [
      'total', 'jumlah', 'grand', 'bayar', 'cash', 'qris', 'kembali',
      'kembalian', 'diskon', 'ppn', 'pajak', 'tax', 'telp', 'toko',
      'struk', 'receipt', 'tanggal', 'kasir', 'member', 'no.',
    ];

    for (final line in lines) {
      // Skip separators, empty, and keyword lines
      if (line.contains(RegExp(r'^[-=]{3,}$'))) continue;
      final lowerLine = line.toLowerCase();
      if (skipWords.any((w) => lowerLine.contains(w))) continue;

      final priceMatches = pricePattern.allMatches(line).toList();
      if (priceMatches.isNotEmpty) {
        final lastPriceMatch = priceMatches.last;
        final priceVal = double.tryParse(_cleanPriceString(lastPriceMatch.group(1)!)) ?? 0;

        // Only include items with reasonable prices (> 500, < total or < 10M)
        final maxPrice = total > 0 ? total : 10000000;
        if (priceVal >= 500 && priceVal <= maxPrice) {
          // Extract item name — everything before the last price
          String itemName = line.substring(0, lastPriceMatch.start).trim();
          // Clean up: remove "Rp", "x", quantity prefixes
          itemName = itemName
              .replaceAll(RegExp(r'Rp\.?\s*$', caseSensitive: false), '')
              .replaceAll(RegExp(r'^\d+\s*[xX]\s*'), '') // remove "2x " prefix
              .trim();

          if (itemName.length >= 2) {
            items.add(ScannedReceiptItem(
              name: itemName,
              price: priceVal,
            ));
          }
        }
      }
    }

    // Fallback: if no total found, sum items
    if (total == 0 && items.isNotEmpty) {
      total = items.fold(0.0, (sum, i) => sum + i.price);
    }
    // Last resort fallback
    if (total == 0) total = 0;

    // Fallback items if none detected
    if (items.isEmpty && total > 0) {
      items = [
        ScannedReceiptItem(name: 'Item Belanja 1', price: total * 0.6),
        ScannedReceiptItem(name: 'Item Belanja 2', price: total * 0.4),
      ];
    }

    final category = categorizeMerchant(merchant, items);

    return ScannedReceiptData(
      merchantName: merchant,
      totalAmount: total,
      date: date,
      suggestedCategory: category,
      items: items,
    );
  }

  /// Clean price string — remove dots (thousand separators) and commas
  static String _cleanPriceString(String raw) {
    // Indonesian format: 38.500 = 38500
    // Handle both . and , as thousand separators
    String cleaned = raw.replaceAll(',', '').replaceAll('.', '');
    return cleaned;
  }

  /// Clean merchant name from OCR noise
  static String _cleanMerchantName(String raw) {
    return raw
        .replaceAll(RegExp(r'[*#@]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Rule-based Auto Categorization based on Merchant / Item Keywords
  static String categorizeMerchant(String merchant, List<ScannedReceiptItem> items) {
    final text = '$merchant ${items.map((i) => i.name).join(' ')}'.toLowerCase();

    if (text.contains('indomaret') ||
        text.contains('alfamart') ||
        text.contains('superindo') ||
        text.contains('hypermart') ||
        text.contains('hero') ||
        text.contains('giant') ||
        text.contains('transmart') ||
        text.contains('lottemart') ||
        text.contains('minimarket')) {
      return 'Kebutuhan Pokok';
    } else if (text.contains('kopi') ||
        text.contains('starbucks') ||
        text.contains('gofood') ||
        text.contains('grabfood') ||
        text.contains('resto') ||
        text.contains('nasi') ||
        text.contains('mcdonald') ||
        text.contains('kfc') ||
        text.contains('pizza') ||
        text.contains('burger') ||
        text.contains('bakso') ||
        text.contains('warung') ||
        text.contains('cafe') ||
        text.contains('caffe')) {
      return 'Makanan & Minuman';
    } else if (text.contains('pertamina') ||
        text.contains('spbu') ||
        text.contains('shell') ||
        text.contains('gojek') ||
        text.contains('grab') ||
        text.contains('bensin') ||
        text.contains('parkir') ||
        text.contains('tol') ||
        text.contains('transjakarta') ||
        text.contains('mrt') ||
        text.contains('krl')) {
      return 'Transportasi';
    } else if (text.contains('xx1') ||
        text.contains('cinema') ||
        text.contains('cgv') ||
        text.contains('steam') ||
        text.contains('netflix') ||
        text.contains('spotify') ||
        text.contains('game') ||
        text.contains('bioskop')) {
      return 'Hiburan';
    } else if (text.contains('pln') ||
        text.contains('pdam') ||
        text.contains('indihome') ||
        text.contains('pulsa') ||
        text.contains('listrik') ||
        text.contains('internet') ||
        text.contains('telkom') ||
        text.contains('bpjs')) {
      return 'Tagihan & Utilitas';
    } else if (text.contains('apotek') ||
        text.contains('farmasi') ||
        text.contains('kimia farma') ||
        text.contains('guardian') ||
        text.contains('watson')) {
      return 'Kesehatan';
    }

    return 'Kebutuhan Pokok';
  }
}
