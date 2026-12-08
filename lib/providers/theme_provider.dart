import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sombre par défaut, comme l'app mobile ; le choix est mémorisé.
class ThemeProvider extends ChangeNotifier {
  static const _cle = 'fasox_theme';
  ThemeMode mode = ThemeMode.dark;

  ThemeProvider() {
    SharedPreferences.getInstance().then((p) {
      if (p.getString(_cle) == 'light') {
        mode = ThemeMode.light;
        notifyListeners();
      }
    });
  }

  Future<void> choisir(ThemeMode m) async {
    mode = m;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_cle, m == ThemeMode.light ? 'light' : 'dark');
  }
}
