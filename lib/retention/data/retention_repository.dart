import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'daily_progress_model.dart';

/// Dépôt de persistance des données d'engagement et de rétention quotidienne.
class RetentionRepository {
  RetentionRepository([this._client]);

  final SupabaseClient? _client;
  static DailyProgressModel? _cachedProgress;

  Future<DailyProgressModel> fetchProgress() async {
    if (_cachedProgress != null) {
      return _cachedProgress!.refreshForDate(DateTime.now());
    }

    final client = _client;
    final user = client?.auth.currentUser;
    if (client != null && user != null) {
      try {
        final row = await client
            .from('profiles')
            .select('retention_data')
            .eq('id', user.id)
            .maybeSingle();

        final rawData = row?['retention_data'];
        if (rawData != null) {
          final Map<String, dynamic> json = rawData is String
              ? jsonDecode(rawData) as Map<String, dynamic>
              : Map<String, dynamic>.from(rawData as Map);
          _cachedProgress = DailyProgressModel.fromJson(json);
          return _cachedProgress!.refreshForDate(DateTime.now());
        }
      } catch (_) {
        // Tolérance réseau
      }
    }

    final initial = DailyProgressModel.initial(DateTime.now());
    _cachedProgress = initial;
    return initial;
  }

  Future<void> saveProgress(DailyProgressModel progress) async {
    _cachedProgress = progress;

    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;

    try {
      await client.from('profiles').update({
        'retention_data': progress.toJson(),
      }).eq('id', user.id);
    } catch (_) {
      // Tolérance réseau
    }
  }
}
