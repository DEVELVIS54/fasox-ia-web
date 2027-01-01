import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  /// Code renvoyé par l'API, par ex. « email_non_verifie ».
  final String? code;
  ApiException(this.message, [this.statusCode, this.code]);
  @override
  String toString() => message;
}

/// Client HTTP unique : stocke les jetons JWT et les rafraîchit sur 401.
class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  static const _kAccess = 'fasox_access';
  static const _kRefresh = 'fasox_refresh';
  /// Jeton « appareil reconnu » (30 jours) : évite le code email à chaque connexion.
  /// Gardé après la déconnexion, comme un navigateur « de confiance ».
  static const _kAppareil = 'fasox_appareil';

  final http.Client _http = http.Client();
  String? _access;
  String? _refresh;
  Future<bool>? _refreshEnCours;

  /// Appelé quand la session expire définitivement.
  void Function()? onSessionExpiree;

  bool get aDesJetons => _access != null;

  Future<void> charger() async {
    final prefs = await SharedPreferences.getInstance();
    _access = prefs.getString(_kAccess);
    _refresh = prefs.getString(_kRefresh);
  }

  Future<void> sauverJetons(String access, String? refresh) async {
    _access = access;
    if (refresh != null) _refresh = refresh;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAccess, access);
    if (refresh != null) await prefs.setString(_kRefresh, refresh);
  }

  Future<String?> lireAppareil() async =>
      (await SharedPreferences.getInstance()).getString(_kAppareil);

  Future<void> sauverAppareil(String? jeton) async {
    final prefs = await SharedPreferences.getInstance();
    if (jeton == null) {
      await prefs.remove(_kAppareil);
    } else {
      await prefs.setString(_kAppareil, jeton);
    }
  }

  Future<void> effacerJetons() async {
    _access = null;
    _refresh = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kAccess);
    await prefs.remove(_kRefresh);
  }

  Map<String, String> _entetes({bool json = true}) => {
        if (json) 'Content-Type': 'application/json',
        if (_access != null) 'Authorization': 'Bearer $_access',
      };

  Future<bool> _rafraichir() {
    return _refreshEnCours ??= () async {
      try {
        if (_refresh == null) return false;
        final r = await _http.post(Uri.parse(ApiConfig.refresh),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'refresh': _refresh}));
        if (r.statusCode == 200) {
          final d = jsonDecode(utf8.decode(r.bodyBytes));
          await sauverJetons(d['access'], d['refresh']);
          return true;
        }
        return false;
      } catch (_) {
        return false;
      } finally {
        _refreshEnCours = null;
      }
    }();
  }

  /// Exécute [envoi] ; sur 401, rafraîchit le jeton et réessaie une fois.
  Future<T> _avecRefresh<T>(Future<T> Function() envoi, int Function(T) code,
      {bool auth = true}) async {
    var res = await envoi();
    if (auth && code(res) == 401 && _refresh != null) {
      if (await _rafraichir()) {
        res = await envoi();
      } else {
        await effacerJetons();
        onSessionExpiree?.call();
        throw ApiException('Votre session a expiré. Reconnectez-vous.', 401);
      }
    }
    return res;
  }

  Future<dynamic> requete(String methode, String url,
      {Object? corps, bool auth = true}) async {
    http.Response r;
    try {
      r = await _avecRefresh(() {
        final req = http.Request(methode, Uri.parse(url))
          ..headers.addAll(auth ? _entetes() : {'Content-Type': 'application/json'});
        if (corps != null) req.body = jsonEncode(corps);
        return _http.send(req).then(http.Response.fromStream);
      }, (r) => r.statusCode, auth: auth);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
          'Impossible de joindre le serveur. Vérifiez votre connexion.');
    }
    final texte = utf8.decode(r.bodyBytes);
    final data = texte.isEmpty ? null : _decoder(texte);
    if (r.statusCode >= 200 && r.statusCode < 300) return data;
    throw ApiException(messageErreur(data, r.statusCode), r.statusCode,
        data is Map ? data['code']?.toString() : null);
  }

  dynamic _decoder(String t) {
    try {
      return jsonDecode(t);
    } catch (_) {
      return t;
    }
  }

  /// Transforme une erreur DRF ({champ: [msg]}, {detail}, {erreur}) en texte.
  static String messageErreur(dynamic data, int code) {
    if (code == 429) {
      return 'Trop de requêtes. Patientez un moment avant de réessayer.';
    }
    if (data is Map) {
      if (data['erreur'] != null) return data['erreur'].toString();
      if (data['detail'] is String) return data['detail'] as String;
      if (data['detail'] != null) return data['detail'].toString();
      final msgs = <String>[];
      data.forEach((k, v) {
        if (v is List) {
          msgs.addAll(v.map((e) => e.toString()));
        } else if (v != null) {
          msgs.add(v.toString());
        }
      });
      if (msgs.isNotEmpty) return msgs.join('\n');
    }
    if (code >= 500) return 'Erreur du serveur ($code). Réessayez plus tard.';
    return 'Une erreur est survenue ($code).';
  }

  /// POST en flux SSE : renvoie chaque objet JSON reçu après `data:`.
  Stream<Map<String, dynamic>> flux(String url, Object corps) async* {
    http.StreamedResponse r;
    try {
      r = await _avecRefresh(() {
        final req = http.Request('POST', Uri.parse(url))
          ..headers.addAll(_entetes())
          ..body = jsonEncode(corps);
        return _http.send(req);
      }, (r) => r.statusCode);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('Impossible de joindre le serveur.');
    }
    if (r.statusCode != 200) {
      final t = await r.stream.bytesToString();
      throw ApiException(messageErreur(_decoder(t), r.statusCode), r.statusCode);
    }
    var tampon = '';
    await for (final morceau in r.stream.transform(utf8.decoder)) {
      tampon += morceau;
      int i;
      while ((i = tampon.indexOf('\n\n')) != -1) {
        final evenement = tampon.substring(0, i);
        tampon = tampon.substring(i + 2);
        for (final ligne in evenement.split('\n')) {
          if (!ligne.startsWith('data:')) continue;
          final d = _decoder(ligne.substring(5).trim());
          if (d is Map<String, dynamic>) yield d;
        }
      }
    }
  }

  Future<dynamic> envoyerFichier(
      String url, String champ, Uint8List octets, String nom) async {
    http.Response r;
    try {
      r = await _avecRefresh(() {
        final req = http.MultipartRequest('POST', Uri.parse(url))
          ..headers.addAll(_entetes(json: false))
          ..files.add(http.MultipartFile.fromBytes(champ, octets, filename: nom));
        return _http.send(req).then(http.Response.fromStream);
      }, (r) => r.statusCode);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('Impossible de joindre le serveur.');
    }
    final data = _decoder(utf8.decode(r.bodyBytes));
    if (r.statusCode >= 200 && r.statusCode < 300) return data;
    throw ApiException(messageErreur(data, r.statusCode), r.statusCode);
  }
}
