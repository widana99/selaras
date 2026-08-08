import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile.dart';

class ProfileRepository {
  final SupabaseClient? _supabase;

  ProfileRepository([this._supabase]);

  /// Fetch user profile from Supabase users_profile
  Future<UserProfile?> getUserProfile() async {
    final client = _supabase;
    if (client == null) return null;

    try {
      final user = client.auth.currentUser;
      if (user == null) return null;

      final response = await client
          .from('users_profile')
          .select()
          .eq('id', user.id)
          .maybeSingle()
          .timeout(const Duration(seconds: 4));

      if (response == null) return null;
      return UserProfile.fromJson(response);
    } catch (e) {
      return null;
    }
  }

  /// Update user profile
  Future<void> updateUserProfile(UserProfile profile) async {
    final client = _supabase;
    if (client == null) return;

    try {
      final user = client.auth.currentUser;
      if (user == null) return;
      await client
          .from('users_profile')
          .upsert(profile.toJson())
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
  }
}

// Riverpod Providers
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  try {
    return ProfileRepository(Supabase.instance.client);
  } catch (_) {
    return ProfileRepository(null);
  }
});

final userProfileProvider = FutureProvider.autoDispose<UserProfile?>((ref) async {
  final repo = ref.watch(profileRepositoryProvider);
  return repo.getUserProfile();
});

