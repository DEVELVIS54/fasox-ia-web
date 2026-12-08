class UserModel {
  final int id;
  final String email;
  final String? createdAt;

  UserModel({required this.id, required this.email, this.createdAt});

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'],
        email: json['email'] ?? '',
        createdAt: json['created_at']?.toString(),
      );
}

class ConversationModel {
  final int id;
  final String titre;
  final DateTime? updatedAt;

  ConversationModel({required this.id, required this.titre, this.updatedAt});

  factory ConversationModel.fromJson(Map<String, dynamic> json) =>
      ConversationModel(
        id: json['id'],
        titre: (json['titre'] as String?)?.trim().isNotEmpty == true
            ? json['titre']
            : 'Nouvelle conversation',
        updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
      );
}

class MessageModel {
  /// `null` tant que le message n'est pas enregistré côté serveur.
  final int? id;
  final String role;
  String contenu;
  String? feedback; // 'positif' | 'negatif' | null

  MessageModel({this.id, required this.role, required this.contenu, this.feedback});

  factory MessageModel.fromJson(Map<String, dynamic> json) => MessageModel(
        id: json['id'],
        role: json['role'] ?? 'assistant',
        contenu: json['contenu'] ?? '',
        feedback: json['feedback'],
      );

  bool get estUtilisateur => role == 'user';

  /// Les messages d'analyse de document contiennent le texte brut du PDF :
  /// on n'affiche que la première ligne.
  String get contenuAffiche {
    const marqueur = '[CONTENU DU DOCUMENT]';
    final i = contenu.indexOf(marqueur);
    return i == -1 ? contenu : contenu.substring(0, i).trim();
  }
}

class DocumentModel {
  final int id;
  final String nom;
  final int taille;
  final String statut;
  final String? resultat;
  final DateTime? createdAt;
  final int? conversationId;

  DocumentModel({
    required this.id,
    required this.nom,
    required this.taille,
    required this.statut,
    this.resultat,
    this.createdAt,
    this.conversationId,
  });

  factory DocumentModel.fromJson(Map<String, dynamic> json) => DocumentModel(
        id: json['id'],
        nom: json['nom_original'] ?? 'document.pdf',
        taille: json['taille'] ?? 0,
        statut: json['statut'] ?? 'en_attente',
        resultat: json['resultat_analyse'],
        createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
        conversationId: json['conversation_id'],
      );

  String get tailleFormatee {
    if (taille < 1024) return '$taille o';
    if (taille < 1024 * 1024) return '${(taille / 1024).toStringAsFixed(1)} Ko';
    return '${(taille / (1024 * 1024)).toStringAsFixed(1)} Mo';
  }
}
