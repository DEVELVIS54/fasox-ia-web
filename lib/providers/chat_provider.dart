import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../services/services.dart';

enum Vue { chat, documents }

class ChatProvider extends ChangeNotifier {
  final _service = ConversationService();

  Vue vue = Vue.chat;
  List<ConversationModel> conversations = [];
  List<MessageModel> messages = [];
  int? conversationActive;
  bool chargementListe = false;
  bool chargementMessages = false;
  bool enTrainDeRepondre = false;
  String? erreur;
  StreamSubscription? _abonnement;

  void allerA(Vue v) {
    vue = v;
    notifyListeners();
  }

  void reinitialiser() {
    _abonnement?.cancel();
    vue = Vue.chat;
    conversations = [];
    messages = [];
    conversationActive = null;
    enTrainDeRepondre = false;
    erreur = null;
  }

  Future<void> chargerConversations({bool silencieux = false}) async {
    if (!silencieux) {
      chargementListe = true;
      notifyListeners();
    }
    try {
      conversations = await _service.liste();
    } catch (_) {
      // La liste reste vide : l'erreur s'affichera à la prochaine action.
    }
    chargementListe = false;
    notifyListeners();
  }

  Future<void> ouvrir(int id) async {
    if (enTrainDeRepondre) return;
    vue = Vue.chat;
    conversationActive = id;
    messages = [];
    erreur = null;
    chargementMessages = true;
    notifyListeners();
    try {
      final charges = await _service.messages(id);
      if (conversationActive != id) return; // l'utilisateur a changé de conversation
      messages = charges;
    } on ApiException catch (e) {
      if (conversationActive != id) return;
      erreur = e.message;
    }
    chargementMessages = false;
    notifyListeners();
  }

  void nouvelle() {
    if (enTrainDeRepondre) return;
    vue = Vue.chat;
    conversationActive = null;
    messages = [];
    erreur = null;
    chargementMessages = false;
    notifyListeners();
  }

  Future<void> supprimer(int id) async {
    await _service.supprimer(id);
    conversations.removeWhere((c) => c.id == id);
    if (conversationActive == id) {
      conversationActive = null;
      messages = [];
    }
    notifyListeners();
  }

  Future<void> poser(String question) async {
    if (enTrainDeRepondre || chargementMessages || question.trim().isEmpty) return;
    erreur = null;
    enTrainDeRepondre = true;
    messages.add(MessageModel(role: 'user', contenu: question));
    final reponse = MessageModel(role: 'assistant', contenu: '');
    messages.add(reponse);
    notifyListeners();

    final fini = Completer<void>();
    _abonnement = _service.poser(question, conversationActive).listen(
      (evt) {
        if (evt['text'] != null) {
          reponse.contenu += evt['text'];
          notifyListeners();
        } else if (evt['erreur'] != null) {
          erreur = 'Erreur IA : ${evt['erreur']}';
        } else if (evt['done'] == true) {
          conversationActive = evt['conversation_id'] ?? conversationActive;
        }
      },
      onError: (e) {
        erreur = e is ApiException ? e.message : 'La connexion a été interrompue.';
        if (!fini.isCompleted) fini.complete();
      },
      onDone: () {
        if (!fini.isCompleted) fini.complete();
      },
      cancelOnError: true,
    );
    await fini.future;

    if (reponse.contenu.isEmpty) messages.remove(reponse);
    enTrainDeRepondre = false;
    notifyListeners();

    // Recharger pour obtenir les vrais identifiants (feedback) et le titre.
    final id = conversationActive;
    await chargerConversations(silencieux: true);
    if (id != null && erreur == null) {
      try {
        final frais = await _service.messages(id);
        if (conversationActive == id && !enTrainDeRepondre) {
          messages = frais;
          notifyListeners();
        }
      } catch (_) {}
    }
  }

  Future<void> voter(MessageModel m, String vote) async {
    if (m.id == null) return;
    final ancien = m.feedback;
    m.feedback = vote;
    notifyListeners();
    try {
      await _service.feedback(m.id!, vote);
    } catch (_) {
      m.feedback = ancien;
      notifyListeners();
      rethrow;
    }
  }

  @override
  void dispose() {
    _abonnement?.cancel();
    super.dispose();
  }
}
