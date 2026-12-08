import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../widgets/commun.dart';
import 'splash.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _mdp = TextEditingController();
  final _mdp2 = TextEditingController();
  bool _inscription = false;
  bool _masque = true;
  String? _erreur;

  @override
  void dispose() {
    _email.dispose();
    _mdp.dispose();
    _mdp2.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    setState(() => _erreur = null);
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    try {
      if (_inscription) {
        await auth.inscription(_email.text.trim(), _mdp.text);
      } else {
        await auth.connexion(_email.text.trim(), _mdp.text);
      }
    } on ApiException catch (e) {
      setState(() => _erreur = _inscription || e.statusCode != 400
          ? e.message
          : 'Email ou mot de passe incorrect');
    }
  }

  void _basculer() => setState(() {
        _inscription = !_inscription;
        _erreur = null;
        _form.currentState?.reset();
      });

  @override
  Widget build(BuildContext context) {
    final large = MediaQuery.sizeOf(context).width >= 920;
    return Scaffold(
      body: Row(children: [
        if (large) const Expanded(child: _PanneauNoir()),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: AutofillGroup(child: _formulaire()),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _formulaire() {
    final fx = Fx.of(context);
    final chargement = context.watch<AuthProvider>().enChargement;
    Widget champMdp(TextEditingController c, String label, List<String> hints,
            {String? Function(String?)? validator, bool dernier = false}) =>
        TextFormField(
          controller: c,
          obscureText: _masque,
          autofillHints: hints,
          onFieldSubmitted: dernier ? (_) => _valider() : null,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: const Icon(Icons.lock_outlined),
            suffixIcon: IconButton(
              tooltip: _masque ? 'Afficher' : 'Masquer',
              icon: Icon(_masque ? Icons.visibility_off : Icons.visibility),
              onPressed: () => setState(() => _masque = !_masque),
            ),
          ),
          validator: validator,
        );

    return Form(
      key: _form,
      child: Column(children: [
        const FxLogo(),
        const SizedBox(height: 32),
        Text(_inscription ? 'Créer un compte' : 'Bienvenue sur FasoX IA',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: fx.texte)),
        const SizedBox(height: 8),
        Text(_inscription ? 'Rejoignez FasoX IA' : 'Connectez-vous pour continuer',
            style: const TextStyle(color: Colors.grey, fontSize: 14)),
        const SizedBox(height: 40),
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
              labelText: 'Adresse e-mail', prefixIcon: Icon(Icons.email_outlined)),
          validator: (v) {
            final t = v?.trim() ?? '';
            if (t.isEmpty) return 'Saisissez votre e-mail';
            if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) {
              return 'Adresse e-mail invalide';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        champMdp(
          _mdp,
          'Mot de passe',
          [_inscription ? AutofillHints.newPassword : AutofillHints.password],
          dernier: !_inscription,
          validator: (v) {
            if ((v ?? '').isEmpty) return 'Saisissez votre mot de passe';
            if (_inscription && v!.length < 8) return 'Au moins 8 caractères';
            return null;
          },
        ),
        if (_inscription) ...[
          const SizedBox(height: 16),
          champMdp(_mdp2, 'Confirmer le mot de passe', const [AutofillHints.newPassword],
              dernier: true,
              validator: (v) =>
                  v != _mdp.text ? 'Les mots de passe ne correspondent pas' : null),
        ],
        const SizedBox(height: 24),
        if (_erreur != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.error_outline, color: AppColors.rouge, size: 16),
              const SizedBox(width: 6),
              Flexible(
                child: Text(_erreur!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.rouge, fontSize: 13)),
              ),
            ]),
          ),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: chargement ? null : _valider,
            child: chargement
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: fx.boutonTexte))
                : Text(_inscription ? "S'INSCRIRE" : 'SE CONNECTER'),
          ),
        ),
        const SizedBox(height: 24),
        TextButton(
          onPressed: chargement ? null : _basculer,
          style: TextButton.styleFrom(foregroundColor: AppColors.rouge),
          child: Text(_inscription
              ? 'Déjà un compte ? Se connecter'
              : "Pas encore de compte ? S'inscrire"),
        ),
      ]),
    );
  }
}

/// Panneau gauche sur grand écran : l'univers du splash mobile.
class _PanneauNoir extends StatelessWidget {
  const _PanneauNoir();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.noir,
      padding: const EdgeInsets.all(48),
      child: Stack(children: [
        Positioned(
          right: -120,
          bottom: -120,
          child: FxLogo(taille: 460, couleur: Colors.white.withValues(alpha: .03)),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            FxLogo(taille: 30, couleur: Colors.white),
            SizedBox(width: 12),
            Marque(taille: 18, couleur: Colors.white),
          ]),
          const Spacer(),
          const MarqueCapitales(taille: 44),
          const SizedBox(height: 10),
          const Text('ASSISTANT JURIDIQUE',
              style: TextStyle(color: Colors.grey, fontSize: 14, letterSpacing: 3)),
          const SizedBox(height: 36),
          for (final (icone, texte) in const [
            (Icons.gavel_outlined, 'Droit burkinabè : codes civil, pénal, de la famille, des impôts'),
            (Icons.description_outlined, 'Analyse de contrats et d’actes en PDF'),
            (Icons.forum_outlined, 'Vos conversations synchronisées avec l’app mobile'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(children: [
                Icon(icone, color: AppColors.or, size: 20),
                const SizedBox(width: 14),
                Flexible(
                  child: Text(texte,
                      style: const TextStyle(color: Colors.white70, fontSize: 15)),
                ),
              ]),
            ),
          const Spacer(),
          Row(children: [
            Container(width: 26, height: 3, color: AppColors.rouge),
            Container(width: 26, height: 3, color: AppColors.or),
            Container(width: 26, height: 3, color: AppColors.vert),
            const SizedBox(width: 12),
            const Text('Burkina Faso', style: TextStyle(color: Colors.white38, fontSize: 12)),
          ]),
        ]),
      ]),
    );
  }
}
