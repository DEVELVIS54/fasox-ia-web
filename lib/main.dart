import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import 'config/api_config.dart';
import 'config/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/document_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'screens/splash.dart';

void main() {
  _reveillerServeur();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()..initialiser()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => DocumentProvider()),
      ],
      child: const FasoXApp(),
    ),
  );
}

/// Le serveur gratuit s'endort après 15 min sans visite et met 30 à 60 s à se
/// réveiller. On le réveille dès l'ouverture du site, sans attendre la réponse :
/// il est prêt pendant que l'utilisateur se connecte ou tape sa question.
void _reveillerServeur() {
  final racine = ApiConfig.baseUrl.replaceFirst(RegExp(r'/api/?$'), '');
  http
      .get(Uri.parse('$racine/reveil/'))
      .timeout(const Duration(seconds: 90))
      .then((_) {}, onError: (_) {});
}

class FasoXApp extends StatelessWidget {
  const FasoXApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FasoX IA — Assistant juridique du Burkina Faso',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: context.watch<ThemeProvider>().mode,
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const _Porte(),
    );
  }
}

/// Écran d'accueil animé, puis connexion ou application selon la session.
class _Porte extends StatelessWidget {
  const _Porte();

  @override
  Widget build(BuildContext context) {
    final etat = context.select<AuthProvider, EtatAuth>((a) => a.etat);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      child: switch (etat) {
        EtatAuth.verification => const Splash(key: ValueKey('s')),
        EtatAuth.deconnecte => const AuthScreen(key: ValueKey('a')),
        EtatAuth.connecte => const HomeShell(key: ValueKey('h')),
      },
    );
  }
}
