
import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../services/services.dart';

class DocumentProvider extends ChangeNotifier {
  final _service = DocumentService();

  List<DocumentModel> documents = [];
  bool chargement = false;
  bool analyseEnCours = false;
  String? erreur;
  DocumentModel? resultat;

  void reinitialiser() {
    documents = [];
    resultat = null;
    erreur = null;
  }

  Future<void> charger() async {
    chargement = true;
    notifyListeners();
    try {
      documents = await _service.liste();
    } catch (_) {}
    chargement = false;
    notifyListeners();
  }

  void afficher(DocumentModel? d) {
    resultat = d;
    erreur = null;
    notifyListeners();
  }

  Future<DocumentModel?> analyser(Uint8List octets, String nom) async {
    analyseEnCours = true;
    erreur = null;
    resultat = null;
    notifyListeners();
    try {
      resultat = await _service.analyser(octets, nom);
      await charger();
      return resultat;
    } on ApiException catch (e) {
      erreur = e.message;
      await charger();
      return null;
    } finally {
      analyseEnCours = false;
      notifyListeners();
    }
  }
}
