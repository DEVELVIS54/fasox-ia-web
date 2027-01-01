import 'dart:typed_data';

import '../config/api_config.dart';
import '../models/models.dart';
import 'api_client.dart';

final _api = ApiClient.instance;

/// Connexion en attente du code envoyé par email (double authentification).
class DefiConnexion {
  final String defi;
  final String email;
  final String message;
  const DefiConnexion(this.defi, this.email, this.message);
}

class AuthService {
  /// Crée le compte. L'API ne connecte pas : elle envoie un lien d'activation par email.
  Future<void> inscription(String email, String password) => _api.requete(
      'POST', ApiConfig.inscription,
      corps: {'email': email, 'password': password}, auth: false);

  Future<String> renvoyerVerification(String email) async {
    final d = await _api.requete('POST', ApiConfig.renvoyerVerification,
        corps: {'email': email}, auth: false);
    return d['message'];
  }

  Future<String> motDePasseOublie(String email) async {
    final d = await _api.requete('POST', ApiConfig.motDePasseOublie,
        corps: {'email': email}, auth: false);
    return d['message'];
  }

  /// Renvoie null si la connexion est faite, ou le défi si un code a été envoyé par email.
  Future<DefiConnexion?> connexion(String email, String password) async {
    final appareil = await _api.lireAppareil();
    final d = await _api.requete('POST', ApiConfig.connexion,
        corps: {'email': email, 'password': password, 'appareil': ?appareil},
        auth: false);
    if (d['code_requis'] == true) {
      return DefiConnexion(d['defi'], d['email'] ?? email, d['detail'] ?? '');
    }
    await _api.sauverJetons(d['access'], d['refresh']);
    return null;
  }

  /// Deuxième étape : le code reçu par email.
  Future<void> verifierCode(String defi, String code, bool seSouvenir) async {
    final d = await _api.requete('POST', ApiConfig.connexionCode,
        corps: {'defi': defi, 'code': code, 'se_souvenir': seSouvenir}, auth: false);
    await _api.sauverJetons(d['access'], d['refresh']);
    await _api.sauverAppareil(seSouvenir ? d['appareil'] : null);
  }

  Future<String> renvoyerCode(String defi) async {
    final d = await _api.requete('POST', ApiConfig.renvoyerCode,
        corps: {'defi': defi}, auth: false);
    return d['detail'];
  }

  Future<UserModel> moi() async =>
      UserModel.fromJson(await _api.requete('GET', ApiConfig.me));

  Future<void> changerMotDePasse(String ancien, String nouveau) => _api.requete(
      'POST', ApiConfig.changePassword,
      corps: {'old_password': ancien, 'new_password': nouveau});

  Future<void> deconnexion() => _api.effacerJetons();
}

class ConversationService {
  Future<List<ConversationModel>> liste() async {
    final List d = await _api.requete('GET', ApiConfig.conversations);
    return d.map((e) => ConversationModel.fromJson(e)).toList();
  }

  Future<List<MessageModel>> messages(int id) async {
    final List d = await _api.requete('GET', ApiConfig.messages(id));
    return d.map((e) => MessageModel.fromJson(e)).toList();
  }

  Future<void> supprimer(int id) =>
      _api.requete('DELETE', ApiConfig.conversation(id));

  Stream<Map<String, dynamic>> poser(String question, int? conversationId) =>
      _api.flux(ApiConfig.askStream, {
        'question': question,
        'conversation_id': ?conversationId,
      });

  Future<void> feedback(int messageId, String vote) => _api.requete(
      'POST', ApiConfig.feedback(messageId),
      corps: {'vote': vote});
}

class DocumentService {
  Future<List<DocumentModel>> liste() async {
    final d = await _api.requete('GET', ApiConfig.documents);
    final List items = d is Map ? (d['results'] ?? []) : d;
    return items.map((e) => DocumentModel.fromJson(e)).toList();
  }

  Future<DocumentModel> analyser(Uint8List octets, String nom) async =>
      DocumentModel.fromJson(await _api.envoyerFichier(
          ApiConfig.uploadDocument, 'fichier', octets, nom));
}
