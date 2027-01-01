import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../services/services.dart';

enum EtatAuth { verification, deconnecte, connecte }

class AuthProvider extends ChangeNotifier {
  final _service = AuthService();

  EtatAuth etat = EtatAuth.verification;
  UserModel? utilisateur;
  bool enChargement = false;

  AuthProvider() {
    ApiClient.instance.onSessionExpiree = () {
      utilisateur = null;
      etat = EtatAuth.deconnecte;
      notifyListeners();
    };
  }

  Future<void> initialiser() async {
    // Laisser le temps à l'animation du splash (comme sur le mobile).
    final splash = Future.delayed(const Duration(milliseconds: 1300));
    await ApiClient.instance.charger();
    if (!ApiClient.instance.aDesJetons) {
      etat = EtatAuth.deconnecte;
    } else {
      try {
        utilisateur = await _service.moi();
        etat = EtatAuth.connecte;
      } catch (_) {
        await _service.deconnexion();
        etat = EtatAuth.deconnecte;
      }
    }
    await splash;
    notifyListeners();
  }

  Future<void> _executer(Future<UserModel> Function() action) async {
    enChargement = true;
    notifyListeners();
    try {
      utilisateur = await action();
      etat = EtatAuth.connecte;
    } finally {
      enChargement = false;
      notifyListeners();
    }
  }

  /// Renvoie le défi quand un code email est demandé (nouvel appareil), sinon null (connecté).
  Future<DefiConnexion?> connexion(String email, String mdp) async {
    enChargement = true;
    notifyListeners();
    try {
      final defi = await _service.connexion(email, mdp);
      if (defi == null) {
        utilisateur = await _service.moi();
        etat = EtatAuth.connecte;
      }
      return defi;
    } finally {
      enChargement = false;
      notifyListeners();
    }
  }

  Future<void> verifierCode(String defi, String code, bool seSouvenir) =>
      _executer(() async {
        await _service.verifierCode(defi, code, seSouvenir);
        return _service.moi();
      });

  Future<String> renvoyerCode(String defi) => _service.renvoyerCode(defi);

  /// Inscription : le compte est créé mais reste à activer par email (pas de connexion).
  Future<void> inscription(String email, String mdp) async {
    enChargement = true;
    notifyListeners();
    try {
      await _service.inscription(email, mdp);
    } finally {
      enChargement = false;
      notifyListeners();
    }
  }

  Future<String> renvoyerVerification(String email) =>
      _service.renvoyerVerification(email);

  Future<String> motDePasseOublie(String email) =>
      _service.motDePasseOublie(email);

  Future<void> changerMotDePasse(String ancien, String nouveau) =>
      _service.changerMotDePasse(ancien, nouveau);

  Future<void> deconnexion() async {
    await _service.deconnexion();
    utilisateur = null;
    etat = EtatAuth.deconnecte;
    notifyListeners();
  }
}
