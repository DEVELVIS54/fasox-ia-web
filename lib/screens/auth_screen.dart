import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/link.dart';

import '../config/theme.dart';
import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../services/services.dart';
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
  /// Email du compte qui vient d'être créé et attend sa confirmation.
  String? _aConfirmer;
  /// La connexion a été refusée car l'email n'est pas encore confirmé.
  bool _nonVerifie = false;
  String? _info;
  /// Mot de passe correct, nouvel appareil : on attend le code reçu par email.
  DefiConnexion? _defi;
  final _code = TextEditingController();
  bool _seSouvenir = true;

  @override
  void dispose() {
    _code.dispose();
    _email.dispose();
    _mdp.dispose();
    _mdp2.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    setState(() {
      _erreur = null;
      _info = null;
      _nonVerifie = false;
    });
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final email = _email.text.trim();
    try {
      if (_inscription) {
        await auth.inscription(email, _mdp.text);
        _mdp.clear();
        _mdp2.clear();
        setState(() => _aConfirmer = email);
      } else {
        final defi = await auth.connexion(email, _mdp.text);
        if (defi != null) {
          _code.clear();
          setState(() {
            _defi = defi;
            _info = defi.message;
          });
        }
      }
    } on ApiException catch (e) {
      setState(() {
        _nonVerifie = e.code == 'email_non_verifie';
        _erreur = _inscription || e.statusCode != 400
            ? e.message
            : 'Email ou mot de passe incorrect';
      });
    }
  }

  Future<void> _renvoyer(String email) async {
    try {
      final msg = await context.read<AuthProvider>().renvoyerVerification(email);
      setState(() {
        _erreur = null;
        _info = msg;
      });
    } on ApiException catch (e) {
      setState(() => _erreur = e.message);
    }
  }

  Future<void> _validerCode() async {
    final code = _code.text.replaceAll(RegExp(r'\D'), '');
    if (code.length != 6) {
      setState(() => _erreur = 'Le code a 6 chiffres.');
      return;
    }
    setState(() {
      _erreur = null;
      _info = null;
    });
    try {
      await context.read<AuthProvider>().verifierCode(_defi!.defi, code, _seSouvenir);
    } on ApiException catch (e) {
      setState(() {
        _erreur = e.message;
        // Défi effacé (expiré ou trop d'essais) : il faut redonner le mot de passe.
        if (e.message.contains('Reconnectez-vous')) _defi = null;
      });
    }
  }

  Future<void> _renvoyerCode() async {
    try {
      final msg = await context.read<AuthProvider>().renvoyerCode(_defi!.defi);
      setState(() {
        _erreur = null;
        _info = msg;
      });
    } on ApiException catch (e) {
      setState(() => _erreur = e.message);
    }
  }

  /// Deuxième étape de la connexion : le code reçu par email.
  Widget _panneauCode() {
    final fx = Fx.of(context);
    final chargement = context.watch<AuthProvider>().enChargement;
    return Column(children: [
      const Icon(Icons.verified_user_outlined, size: 64, color: AppColors.or),
      const SizedBox(height: 24),
      Text('Code de connexion',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: fx.texte)),
      const SizedBox(height: 12),
      Text.rich(
        TextSpan(children: [
          const TextSpan(text: 'Nous avons envoyé un code à 6 chiffres à '),
          TextSpan(text: _defi!.email, style: TextStyle(fontWeight: FontWeight.bold, color: fx.texte)),
          const TextSpan(text: '. Il est valable 10 minutes.'),
        ]),
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.grey, fontSize: 14, height: 1.5),
      ),
      const SizedBox(height: 8),
      const Text('Pensez à regarder dans les courriers indésirables.',
          textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 13)),
      const SizedBox(height: 24),
      TextField(
        controller: _code,
        autofocus: true,
        keyboardType: TextInputType.number,
        autofillHints: const [AutofillHints.oneTimeCode],
        maxLength: 7,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 24, letterSpacing: 8, color: fx.texte),
        onSubmitted: (_) => _validerCode(),
        decoration: const InputDecoration(labelText: 'Code reçu par email', counterText: ''),
      ),
      CheckboxListTile(
        value: _seSouvenir,
        onChanged: (v) => setState(() => _seSouvenir = v ?? true),
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: const Text('Se souvenir de cet appareil pendant 30 jours',
            style: TextStyle(fontSize: 13)),
        subtitle: const Text("À décocher sur un ordinateur partagé.",
            style: TextStyle(fontSize: 12)),
      ),
      const SizedBox(height: 8),
      if (_info != null) _messageInfo(),
      if (_erreur != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(_erreur!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.rouge, fontSize: 13)),
        ),
      SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: chargement ? null : _validerCode,
          child: chargement
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: fx.boutonTexte))
              : const Text('VALIDER'),
        ),
      ),
      const SizedBox(height: 12),
      TextButton(
        onPressed: chargement ? null : _renvoyerCode,
        child: const Text("Je n'ai rien reçu : renvoyer le code"),
      ),
      TextButton(
        onPressed: chargement
            ? null
            : () => setState(() {
                  _defi = null;
                  _erreur = null;
                  _info = null;
                }),
        style: TextButton.styleFrom(foregroundColor: Colors.grey),
        child: const Text('Retour'),
      ),
    ]);
  }

  void _basculer() => setState(() {
        _inscription = !_inscription;
        _erreur = null;
        _info = null;
        _nonVerifie = false;
        _form.currentState?.reset();
      });

  void _retourConnexion() => setState(() {
        _aConfirmer = null;
        _inscription = false;
        _erreur = null;
        _info = null;
      });

  Future<void> _motDePasseOublie() async {
    final envoye = await showDialog<String>(
      context: context,
      builder: (_) => DialogueMotDePasseOublie(emailInitial: _email.text.trim()),
    );
    if (envoye != null && mounted) {
      setState(() {
        _erreur = null;
        _info = envoye;
      });
    }
  }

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
                child: Column(children: [
                  AutofillGroup(child: _formulaire()),
                  const SizedBox(height: 24),
                  const _Auteur(),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _messageInfo() => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.mark_email_read_outlined, color: AppColors.vert, size: 16),
          const SizedBox(width: 6),
          Flexible(
            child: Text(_info!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.vert, fontSize: 13)),
          ),
        ]),
      );

  /// Après l'inscription : le compte attend la confirmation de l'email.
  Widget _panneauConfirmation() {
    final fx = Fx.of(context);
    return Column(children: [
      const Icon(Icons.mark_email_unread_outlined, size: 64, color: AppColors.or),
      const SizedBox(height: 24),
      Text('Vérifiez votre boîte mail',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: fx.texte)),
      const SizedBox(height: 12),
      Text.rich(
        TextSpan(children: [
          const TextSpan(text: 'Nous avons envoyé un lien d\'activation à '),
          TextSpan(text: _aConfirmer, style: TextStyle(fontWeight: FontWeight.bold, color: fx.texte)),
          const TextSpan(text: '. Cliquez dessus, puis revenez vous connecter.'),
        ]),
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.grey, fontSize: 14, height: 1.5),
      ),
      const SizedBox(height: 8),
      const Text('Pensez à regarder dans les courriers indésirables.',
          textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 13)),
      const SizedBox(height: 32),
      if (_info != null) _messageInfo(),
      if (_erreur != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(_erreur!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.rouge, fontSize: 13)),
        ),
      SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _retourConnexion,
          child: const Text("J'AI CONFIRMÉ, ME CONNECTER"),
        ),
      ),
      const SizedBox(height: 12),
      TextButton(
        onPressed: () => _renvoyer(_aConfirmer!),
        child: const Text("Je n'ai rien reçu : renvoyer l'email"),
      ),
    ]);
  }

  Widget _formulaire() {
    if (_aConfirmer != null) return _panneauConfirmation();
    if (_defi != null) return _panneauCode();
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
          const SizedBox(height: 24),
        ] else
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: chargement ? null : _motDePasseOublie,
              child: const Text('Mot de passe oublié ?'),
            ),
          ),
        if (_info != null) _messageInfo(),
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
        if (_nonVerifie)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextButton.icon(
              onPressed: () => _renvoyer(_email.text.trim()),
              icon: const Icon(Icons.forward_to_inbox_outlined, size: 18),
              label: const Text("Renvoyer l'email de confirmation"),
            ),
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

/// Signature du développeur, avec un vrai lien vers son portfolio.
class _Auteur extends StatelessWidget {
  const _Auteur();

  @override
  Widget build(BuildContext context) => Link(
        uri: Uri.parse('https://develvis54.github.io/portfolio_final/'),
        target: LinkTarget.blank,
        builder: (_, ouvrir) => TextButton(
          onPressed: ouvrir,
          style: TextButton.styleFrom(foregroundColor: Colors.grey),
          child: const Text('Réalisé par Elvis Sebgo', style: TextStyle(fontSize: 13)),
        ),
      );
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


/// Demande d'un lien de réinitialisation : l'API répond pareil que l'adresse existe ou non.
class DialogueMotDePasseOublie extends StatefulWidget {
  final String emailInitial;
  const DialogueMotDePasseOublie({super.key, this.emailInitial = ''});
  @override
  State<DialogueMotDePasseOublie> createState() => _DialogueMotDePasseOublieState();
}

class _DialogueMotDePasseOublieState extends State<DialogueMotDePasseOublie> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.emailInitial);
  bool _envoi = false;
  String? _erreur;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _envoyer() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _envoi = true;
      _erreur = null;
    });
    try {
      final msg = await context.read<AuthProvider>().motDePasseOublie(_email.text.trim());
      if (mounted) Navigator.pop(context, msg);
    } on ApiException catch (e) {
      setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fx = Fx.of(context);
    return AlertDialog(
      title: Text('Mot de passe oublié',
          style: TextStyle(color: fx.texte, fontSize: 18, fontWeight: FontWeight.bold)),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _form,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Saisissez votre adresse : vous recevrez un lien pour choisir un nouveau mot de passe.',
                style: TextStyle(color: fx.texteDoux, fontSize: 14, height: 1.5)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _email,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                  labelText: 'Adresse e-mail', prefixIcon: Icon(Icons.email_outlined)),
              onFieldSubmitted: (_) => _envoyer(),
              validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v?.trim() ?? '')
                  ? null
                  : 'Adresse e-mail invalide',
            ),
            if (_erreur != null) ...[
              const SizedBox(height: 12),
              BandeauErreur(_erreur!),
            ],
          ]),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annuler', style: TextStyle(color: fx.texte.withValues(alpha: .5)))),
        ElevatedButton(
          onPressed: _envoi ? null : _envoyer,
          style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
          child: const Text('ENVOYER LE LIEN'),
        ),
      ],
    );
  }
}
