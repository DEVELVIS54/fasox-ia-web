/// Configuration de l'API Django.
///
/// L'URL se choisit à la compilation :
///   flutter build web --dart-define=API_BASE_URL=https://api.mondomaine.com/api
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000/api',
  );

  // Auth
  static const String inscription = '$baseUrl/auth/inscription/';
  static const String connexion = '$baseUrl/auth/connexion/';
  static const String connexionCode = '$baseUrl/auth/connexion/code/';
  static const String renvoyerCode = '$baseUrl/auth/connexion/code/renvoyer/';
  static const String refresh = '$baseUrl/auth/refresh/';
  static const String me = '$baseUrl/auth/me/';
  static const String changePassword = '$baseUrl/auth/change-password/';
  static const String renvoyerVerification = '$baseUrl/auth/renvoyer-verification/';
  static const String motDePasseOublie = '$baseUrl/auth/mot-de-passe-oublie/';

  // Conversations
  static const String conversations = '$baseUrl/conversations/';
  static String messages(int id) => '$baseUrl/conversations/$id/messages/';
  static String conversation(int id) => '$baseUrl/conversations/$id/';

  // Questions
  static const String ask = '$baseUrl/ask/';
  static const String askStream = '$baseUrl/ask/stream/';
  static String feedback(int messageId) =>
      '$baseUrl/messages/$messageId/feedback/';

  // Documents
  static const String uploadDocument = '$baseUrl/documents/upload/';
  static const String documents = '$baseUrl/documents/';
}
