import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'app.dart';
import 'core/constants/supabase_config.dart';

import 'core/services/notification_service.dart';

Future<void> initSupabase() async {
  try {
    if (SupabaseConfig.url.startsWith('http') &&
        SupabaseConfig.anonKey.isNotEmpty) {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.anonKey,
      );
    }
  } catch (e) {
    debugPrint('Supabase init: $e');
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Indonesian locale formatting
  await initializeDateFormatting('id_ID', null);

  // Initialize Supabase
  await initSupabase();

  // Initialize NotificationService for scheduled local notifications
  await NotificationService.instance.init();

  runApp(const ProviderScope(child: SelarasApp()));
}
