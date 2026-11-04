import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'daily_progress_model.dart';

/// Dépôt de persistance des données d'engagement et de rétention quotidienne.
/// Propriété d'état gérée par instance via Riverpod (aucun état global statique).
class RetentionRepository {
  RetentionRepository([this._client]);

  final SupabaseClient? _client;
  DailyProgressModel? _sessionProgress;

  Future<DailyProgressModel> fetchProgress() async {
    if (_sessionProgress != null) {
      return _sessionProgress!.refreshForDate(DateTime.now());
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
          _sessionProgress = DailyProgressModel.fromJson(json);
          return _sessionProgress!.refreshForDate(DateTime.now());
        }
      } catch (_) {
        // Tolérance réseau
      }
    }

    final initial = DailyProgressModel.initial(DateTime.now());
    _sessionProgress = initial;
    return initial;
  }

  Future<void> saveProgress(DailyProgressModel progress) async {
    _sessionProgress = progress;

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

  /// Ajoute la récompense XP du coffre quotidien au total d'XP du profil joueur.
  Future<void> awardBonusXp(int bonusXp) async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null || bonusXp <= 0) return;

    try {
      final row = await client
          .from('profiles')
          .select('total_xp')
          .eq('id', user.id)
          .maybeSingle();
      final currentXp = (row?['total_xp'] as num?)?.toInt() ?? 0;
      await client.from('profiles').update({
        'total_xp': currentXp + bonusXp,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', user.id);
    } catch (_) {
      // Tolérance réseau
    }
  }
}
