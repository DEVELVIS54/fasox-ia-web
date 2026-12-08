import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import '../providers/document_provider.dart';
import '../providers/theme_provider.dart';
import '../services/api_client.dart';
import '../widgets/commun.dart';
import 'chat_view.dart';
import 'documents_view.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatProvider>().chargerConversations();
    });
  }

  @override
  Widget build(BuildContext context) {
    final large = MediaQuery.sizeOf(context).width >= 960;
    final chat = context.watch<ChatProvider>();
    final fx = Fx.of(context);
    final contenu = chat.vue == Vue.chat ? const ChatView() : const DocumentsView();

    // Titre centré : nom de la conversation, ou la marque sur l'accueil.
    String? titre;
    if (chat.vue == Vue.documents) {
      titre = 'Analyser un document';
    } else if (chat.conversationActive != null) {
      titre = chat.conversations
          .where((c) => c.id == chat.conversationActive)
          .map((c) => c.titre)
          .firstOrNull;
    } else if (chat.messages.isNotEmpty) {
      titre = 'Nouvelle conversation';
    }
    final titreWidget = titre == null
        ? const Marque()
        : Text(titre,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: fx.texte, fontSize: 15, fontWeight: FontWeight.w600));

    if (large) {
      return Scaffold(
        body: Row(children: [
          const SizedBox(width: 290, child: MenuLateral()),
          VerticalDivider(width: .5, thickness: .5, color: fx.ligne),
          Expanded(
            child: Column(children: [
              SizedBox(
                height: 56,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 80),
                    child: titreWidget,
                  ),
                ),
              ),
              Divider(height: .5, thickness: .5, color: fx.ligne),
              Expanded(child: contenu),
            ]),
          ),
        ]),
      );
    }
    return Scaffold(
      drawer: const Drawer(
          width: 300, shape: RoundedRectangleBorder(), child: MenuLateral()),
      appBar: AppBar(
        leading: Builder(
          builder: (c) => IconButton(
            tooltip: 'Menu',
            icon: Icon(Icons.menu, color: fx.texte),
            onPressed: () => Scaffold.of(c).openDrawer(),
          ),
        ),
        title: titreWidget,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(.5),
          child: Divider(height: .5, thickness: .5, color: fx.ligne),
        ),
      ),
      body: contenu,
    );
  }
}

// ─── Menu latéral (repris de _SideMenu du mobile) ────────────────────────────

class MenuLateral extends StatelessWidget {
  const MenuLateral({super.key});

  void _fermer(BuildContext context) {
    final s = Scaffold.maybeOf(context);
    if (s != null && s.isDrawerOpen) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final fx = Fx.of(context);
    final chat = context.watch<ChatProvider>();

    return Container(
      color: fx.fond,
      child: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 4),
            child: Row(children: [
              Expanded(
                child: Text('FasoX IA',
                    style: TextStyle(
                        color: fx.texte, fontSize: 26, fontWeight: FontWeight.w700)),
              ),
              IconButton(
                tooltip: 'Paramètres',
                icon: Icon(Icons.settings_outlined, color: fx.attenue, size: 22),
                onPressed: () {
                  _fermer(context);
                  showDialog(context: context, builder: (_) => const Parametres());
                },
              ),
            ]),
          ),
          const SizedBox(height: 8),
          _Ligne(
            icone: Icons.add_circle_outline,
            libelle: 'Nouvelle conversation',
            couleur: fx.accent,
            onTap: chat.enTrainDeRepondre
                ? null
                : () {
                    chat.nouvelle();
                    _fermer(context);
                  },
          ),
          _Ligne(
            icone: Icons.upload_file_outlined,
            libelle: 'Documents',
            couleur: chat.vue == Vue.documents ? fx.accent : fx.texteDoux,
            onTap: () {
              chat.allerA(Vue.documents);
              _fermer(context);
            },
          ),
          const SizedBox(height: 8),
          Divider(color: fx.ligne, thickness: .5, height: 1),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('Récents',
                style: TextStyle(
                    color: fx.attenue, fontSize: 13, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 6),
          Expanded(child: _Recents(onOuvrir: () => _fermer(context))),
          Divider(color: fx.ligne, thickness: .5, height: 1),
          const _Compte(),
        ]),
      ),
    );
  }
}

class _Ligne extends StatelessWidget {
  final IconData icone;
  final String libelle;
  final Color couleur;
  final VoidCallback? onTap;
  const _Ligne(
      {required this.icone, required this.libelle, required this.couleur, this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(children: [
            Icon(icone, color: couleur, size: 20),
            const SizedBox(width: 14),
            Text(libelle,
                style: TextStyle(
                    color: couleur, fontSize: 15, fontWeight: FontWeight.w500)),
          ]),
        ),
      );
}

class _Recents extends StatelessWidget {
  final VoidCallback onOuvrir;
  const _Recents({required this.onOuvrir});

  Future<void> _supprimer(BuildContext context, ConversationModel c) async {
    final fx = Fx.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Supprimer la conversation ?', style: TextStyle(color: fx.texte)),
        content: Text('« ${c.titre} » sera supprimée définitivement.',
            style: TextStyle(color: fx.texte.withValues(alpha: .7))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Annuler',
                  style: TextStyle(color: fx.texte.withValues(alpha: .5)))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Supprimer', style: TextStyle(color: AppColors.rouge))),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await context.read<ChatProvider>().supprimer(c.id);
    } on ApiException catch (e) {
      if (context.mounted) afficherMessage(context, e.message, erreur: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fx = Fx.of(context);
    final chat = context.watch<ChatProvider>();
    if (chat.chargementListe && chat.conversations.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: SizedBox(
            width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (chat.conversations.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Text('Aucune conversation',
            style: TextStyle(color: fx.attenue, fontSize: 13)),
      );
    }
    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: chat.conversations.length,
      itemBuilder: (_, i) {
        final c = chat.conversations[i];
        return _ElementRecent(
          conversation: c,
          actif: chat.vue == Vue.chat && chat.conversationActive == c.id,
          onTap: () {
            chat.ouvrir(c.id);
            onOuvrir();
          },
          onSupprimer: () => _supprimer(context, c),
        );
      },
    );
  }
}

class _ElementRecent extends StatefulWidget {
  final ConversationModel conversation;
  final bool actif;
  final VoidCallback onTap;
  final VoidCallback onSupprimer;
  const _ElementRecent(
      {required this.conversation,
      required this.actif,
      required this.onTap,
      required this.onSupprimer});
  @override
  State<_ElementRecent> createState() => _ElementRecentState();
}

class _ElementRecentState extends State<_ElementRecent> {
  bool _survol = false;

  @override
  Widget build(BuildContext context) {
    final fx = Fx.of(context);
    return MouseRegion(
      onEnter: (_) => setState(() => _survol = true),
      onExit: (_) => setState(() => _survol = false),
      child: Material(
        color: widget.actif
            ? AppColors.or.withValues(alpha: .12)
            : (_survol ? fx.carte : Colors.transparent),
        child: InkWell(
          onTap: widget.onTap,
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                    color: widget.actif ? fx.accent : Colors.transparent, width: 3),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(17, 4, 6, 4),
            child: Row(children: [
              Expanded(
                child: Text(widget.conversation.titre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: widget.actif ? fx.texte : fx.texteDoux, fontSize: 14)),
              ),
              SizedBox(
                width: 34,
                height: 34,
                child: (_survol || widget.actif)
                    ? IconButton(
                        tooltip: 'Supprimer',
                        padding: EdgeInsets.zero,
                        iconSize: 18,
                        icon: const Icon(Icons.delete_outline, color: AppColors.rouge),
                        onPressed: widget.onSupprimer,
                      )
                    : null,
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

Future<void> _deconnecter(BuildContext context) async {
  context.read<ChatProvider>().reinitialiser();
  context.read<DocumentProvider>().reinitialiser();
  await context.read<AuthProvider>().deconnexion();
}

class _Compte extends StatelessWidget {
  const _Compte();

  @override
  Widget build(BuildContext context) {
    final fx = Fx.of(context);
    final email = context.watch<AuthProvider>().utilisateur?.email ?? '';
    final initiales = email.length >= 2 ? email.substring(0, 2).toUpperCase() : 'FX';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        Container(
          width: 38,
          height: 38,
          decoration: const BoxDecoration(color: AppColors.or, shape: BoxShape.circle),
          child: Center(
            child: Text(initiales,
                style: const TextStyle(
                    color: AppColors.noir, fontWeight: FontWeight.bold, fontSize: 13)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(email,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fx.texteDoux, fontSize: 13)),
        ),
        IconButton(
          tooltip: 'Déconnexion',
          icon: const Icon(Icons.logout, color: AppColors.rouge, size: 18),
          onPressed: () => _deconnecter(context),
        ),
      ]),
    );
  }
}

// ─── Paramètres (repris de settings_screen du mobile) ────────────────────────

class Parametres extends StatelessWidget {
  const Parametres({super.key});

  void _info(BuildContext context, String titre, String texte) {
    final fx = Fx.of(context);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(titre,
            style: TextStyle(color: fx.texte, fontSize: 16, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 420,
          child: Text(texte,
              style: TextStyle(color: fx.texteDoux, fontSize: 14, height: 1.6)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fx = Fx.of(context);
    final email = context.watch<AuthProvider>().utilisateur?.email ?? '';
    final theme = context.watch<ThemeProvider>();

    Widget section(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
          child: Text(t.toUpperCase(),
              style: TextStyle(
                  color: fx.attenue,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2)),
        );

    Widget tuile(IconData ic, String titre, {String? sous, VoidCallback? onTap}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Material(
            color: fx.carte,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(children: [
                  Icon(ic, color: fx.texte.withValues(alpha: .6), size: 20),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(titre, style: TextStyle(color: fx.texte, fontSize: 14)),
                      if (sous != null)
                        Text(sous,
                            style: TextStyle(color: fx.attenue, fontSize: 12)),
                    ]),
                  ),
                  if (onTap != null)
                    Icon(Icons.chevron_right,
                        color: fx.texte.withValues(alpha: .2), size: 18),
                ]),
              ),
            ),
          ),
        );

    Widget choixTheme(String libelle, IconData ic, ThemeMode m) {
      final actif = theme.mode == m;
      return InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => theme.choisir(m),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: actif ? AppColors.or.withValues(alpha: .2) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: actif ? AppColors.or : Colors.grey.withValues(alpha: .3)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(ic, size: 16, color: actif ? fx.accent : Colors.grey),
            const SizedBox(width: 6),
            Text(libelle,
                style: TextStyle(color: actif ? fx.accent : Colors.grey, fontSize: 13)),
          ]),
        ),
      );
    }

    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 720),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(
                child: Text('Paramètres',
                    style: TextStyle(
                        color: fx.texte, fontSize: 16, fontWeight: FontWeight.w600)),
              ),
              IconButton(
                tooltip: 'Fermer',
                icon: Icon(Icons.close, color: fx.icone),
                onPressed: () => Navigator.pop(context),
              ),
            ]),
            section('Compte'),
            tuile(Icons.person_outline, 'Email', sous: email),
            tuile(Icons.lock_outline, 'Changer le mot de passe',
                onTap: () => showDialog(
                    context: context, builder: (_) => const DialogueMotDePasse())),
            section('Apparence'),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration:
                  BoxDecoration(color: fx.carte, borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                Icon(Icons.palette_outlined, color: fx.texte.withValues(alpha: .6), size: 20),
                const SizedBox(width: 14),
                Expanded(child: Text('Thème', style: TextStyle(color: fx.texte, fontSize: 14))),
                choixTheme('Clair', Icons.light_mode_outlined, ThemeMode.light),
                const SizedBox(width: 8),
                choixTheme('Sombre', Icons.dark_mode_outlined, ThemeMode.dark),
              ]),
            ),
            section('À propos'),
            tuile(Icons.info_outline, 'Version', sous: 'Web 1.0.0'),
            tuile(Icons.gavel_outlined, 'Mentions légales',
                onTap: () => _info(context, 'Mentions légales',
                    'FasoX IA est un assistant d’information juridique fondé sur les textes de loi du Burkina Faso. Vos conversations sont enregistrées sur votre compte pour que vous puissiez les retrouver sur le web et sur mobile.')),
            tuile(Icons.shield_outlined, 'Avertissement juridique',
                onTap: () => _info(context, 'Avertissement juridique',
                    '$kAvertissement\n\nPour toute situation importante, consultez un avocat, un notaire ou un juriste qualifié.')),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.rouge,
                side: BorderSide(color: AppColors.rouge.withValues(alpha: .4)),
              ),
              onPressed: () {
                Navigator.pop(context);
                _deconnecter(context);
              },
              icon: const Icon(Icons.logout, size: 18),
              label: const Text('Déconnexion', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 18),
            Column(children: [
              FxLogo(taille: 36, couleur: fx.sombre ? Colors.white24 : Colors.black26),
              const SizedBox(height: 6),
              Text('FasoX IA',
                  style: TextStyle(
                      color: fx.sombre ? Colors.white24 : Colors.black26, fontSize: 12)),
            ]),
          ]),
        ),
      ),
    );
  }
}

class DialogueMotDePasse extends StatefulWidget {
  const DialogueMotDePasse({super.key});
  @override
  State<DialogueMotDePasse> createState() => _DialogueMotDePasseState();
}

class _DialogueMotDePasseState extends State<DialogueMotDePasse> {
  final _form = GlobalKey<FormState>();
  final _ancien = TextEditingController();
  final _nouveau = TextEditingController();
  bool _envoi = false;
  String? _erreur;

  @override
  void dispose() {
    _ancien.dispose();
    _nouveau.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _envoi = true;
      _erreur = null;
    });
    try {
      await context.read<AuthProvider>().changerMotDePasse(_ancien.text, _nouveau.text);
      if (!mounted) return;
      Navigator.pop(context);
      afficherMessage(context, 'Mot de passe modifié');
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
      title: Text('Changer le mot de passe',
          style: TextStyle(color: fx.texte, fontSize: 16, fontWeight: FontWeight.bold)),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _form,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              controller: _ancien,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Mot de passe actuel'),
              validator: (v) => (v ?? '').isEmpty ? 'Champ requis' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nouveau,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Nouveau mot de passe'),
              validator: (v) => (v ?? '').length < 8 ? 'Au moins 8 caractères' : null,
              onFieldSubmitted: (_) => _valider(),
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
          onPressed: _envoi ? null : _valider,
          style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
          child: const Text('ENREGISTRER'),
        ),
      ],
    );
  }
}
