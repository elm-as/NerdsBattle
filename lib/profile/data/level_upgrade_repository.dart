import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'level_upgrade_request.dart';

/// Dépôt gérant les demandes académiques de passage en classe supérieure avec preuve.
class LevelUpgradeRepository {
  LevelUpgradeRepository([this._client]);

  final SupabaseClient? _client;
  final Map<String, LevelUpgradeRequest> _sessionRequests = {};

  SupabaseClient? get _resolvedClient {
    if (_client != null) return _client;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  /// Détermine la classe supérieure directe selon le cursus ivoirien et francophone.
  /// Retourne null si l'élève est déjà en Terminale.
  static String? resolveNextAcademicLevel(String currentLevelId) {
    final baseLevel = currentLevelId.split('-').first.toLowerCase();
    switch (baseLevel) {
      case 'sixieme':
        return 'cinquieme';
      case 'cinquieme':
        return 'quatrieme';
      case 'quatrieme':
        return 'troisieme';
      case 'troisieme':
        return 'seconde';
      case 'seconde':
        return 'premiere';
      case 'premiere':
        return 'terminale';
      case 'terminale':
      default:
        return null;
    }
  }

  /// Nom affiché lisible d'un niveau scolaire.
  static String formatLevelName(String levelId) {
    final parts = levelId.split('-');
    final base = parts.first.toLowerCase();
    final serie =
        parts.length > 1 ? ' ${parts.sublist(1).join(' ').toUpperCase()}' : '';

    switch (base) {
      case 'sixieme':
        return '6ème$serie';
      case 'cinquieme':
        return '5ème$serie';
      case 'quatrieme':
        return '4ème$serie';
      case 'troisieme':
        return '3ème$serie';
      case 'seconde':
        return 'Seconde$serie';
      case 'premiere':
        return 'Première$serie';
      case 'terminale':
        return 'Terminale$serie';
      default:
        return levelId.toUpperCase();
    }
  }

  /// Récupère la demande active en attente pour un utilisateur.
  Future<LevelUpgradeRequest?> getPendingRequest(String userId) async {
    final client = _resolvedClient;
    if (client != null) {
      try {
        final row = await client
            .from('level_upgrade_requests')
            .select()
            .eq('user_id', userId)
            .eq('status', 'pending')
            .maybeSingle();

        if (row != null) {
          return LevelUpgradeRequest.fromJson(row);
        }
      } catch (error) {
        debugPrint('[LevelUpgradeRepository.getPendingRequest] $error');
      }
    }

    return _sessionRequests[userId];
  }

  /// Soumet un dossier de passage en classe supérieure avec pièce justificative.
  Future<LevelUpgradeRequest> submitUpgradeRequest({
    required String userId,
    required String currentLevel,
    required String targetLevel,
    required String documentName,
    required String schoolName,
    required double annualAverage,
  }) async {
    final requestId = 'REQ-${1000 + Random().nextInt(9000)}';
    final request = LevelUpgradeRequest(
      id: requestId,
      userId: userId,
      currentLevel: currentLevel,
      targetLevel: targetLevel,
      documentName: documentName,
      schoolName: schoolName,
      annualAverage: annualAverage,
      status: 'pending',
      submittedAt: DateTime.now(),
    );

    _sessionRequests[userId] = request;

    final client = _resolvedClient;
    if (client != null) {
      try {
        await client.from('level_upgrade_requests').upsert(request.toJson());
      } catch (error) {
        debugPrint('[LevelUpgradeRepository.submitUpgradeRequest] $error');
      }
    }

    return request;
  }
}
