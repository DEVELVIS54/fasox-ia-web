import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/models.dart';
import '../providers/chat_provider.dart';
import '../widgets/commun.dart';

const _largeur = 780.0;

const _suggestions = [
  (Icons.family_restroom, 'Quelles sont les conditions pour se marier au Burkina Faso ?'),
  (Icons.gavel_outlined, 'Quelle est la peine prévue pour un vol simple ?'),
  (Icons.home_work_outlined, 'Mon propriétaire peut-il m’expulser sans préavis ?'),
  (Icons.receipt_long_outlined, 'Qui doit payer l’impôt sur les bénéfices d’une petite entreprise ?'),
];

class ChatView extends StatefulWidget {
  const ChatView({super.key});
  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  final _saisie = TextEditingController();
  final _focus = FocusNode();
  final _defil = ScrollController();
  int _nbMessages = 0;
  int? _conversation;

  @override
  void dispose() {
    _saisie.dispose();
    _focus.dispose();
    _defil.dispose();
    super.dispose();
  }

  void _envoyer([String? texte]) {
    final q = (texte ?? _saisie.text).trim();
    final chat = context.read<ChatProvider>();
    if (q.isEmpty || chat.enTrainDeRepondre || chat.chargementMessages) return;
    _saisie.clear();
    chat.poser(q);
    _versLeBas(force: true);
    _focus.requestFocus();
  }

  void _versLeBas({bool force = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_defil.hasClients) return;
      final pos = _defil.position;
      if (force || pos.maxScrollExtent - pos.pixels < 220) {
        _defil.jumpTo(pos.maxScrollExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();

    if (chat.conversationActive != _conversation ||
        chat.messages.length != _nbMessages) {
      final force = chat.conversationActive != _conversation;
      _conversation = chat.conversationActive;
      _nbMessages = chat.messages.length;
      _versLeBas(force: force);
    } else if (chat.enTrainDeRepondre) {
      _versLeBas();
    }

    Widget corps;
    if (chat.chargementMessages) {
      corps = const Center(child: FxLogoTournant(taille: 36));
    } else if (chat.messages.isEmpty) {
      corps = _Accueil(onChoisir: _envoyer);
    } else {
      corps = SelectionArea(
        child: ListView.builder(
          controller: _defil,
          padding: const EdgeInsets.only(top: 16, bottom: 12),
          itemCount: chat.messages.length,
          itemBuilder: (_, i) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _largeur),
              child: SizedBox(
                width: double.infinity,
                child: chat.messages[i].estUtilisateur
                    ? _BulleUtilisateur(chat.messages[i])
                    : _BulleIA(
                        message: chat.messages[i],
                        enCours: chat.enTrainDeRepondre && i == chat.messages.length - 1,
                      ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(children: [
      Expanded(child: corps),
      if (chat.erreur != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _largeur),
            child: BandeauErreur(chat.erreur!),
          ),
        ),
      _BarreSaisie(
        controleur: _saisie,
        focus: _focus,
        occupe: chat.enTrainDeRepondre || chat.chargementMessages,
        onEnvoyer: _envoyer,
        onPlus: () => chat.allerA(Vue.documents),
      ),
    ]);
  }
}

// ─── État vide : étoile + « Comment puis-je vous aider ? » ───────────────────

class _Accueil extends StatefulWidget {
  final void Function(String) onChoisir;
  const _Accueil({required this.onChoisir});
  @override
  State<_Accueil> createState() => _AccueilState();
}

class _AccueilState extends State<_Accueil> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700))
    ..forward();
  late final _fondu = CurvedAnimation(parent: _c, curve: Curves.easeOut);
  late final _echelle = Tween(begin: .7, end: 1.0)
      .animate(CurvedAnimation(parent: _c, curve: Curves.elasticOut));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fx = Fx.of(context);
    final etroit = MediaQuery.sizeOf(context).width < 640;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(children: [
            FadeTransition(
              opacity: _fondu,
              child: ScaleTransition(
                scale: _echelle,
                child: Column(children: [
                  const FxLogo(taille: 72),
                  const SizedBox(height: 24),
                  Text('Comment puis-je\nvous aider ?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: fx.texte,
                          fontSize: etroit ? 26 : 30,
                          fontWeight: FontWeight.w700,
                          height: 1.2)),
                  const SizedBox(height: 8),
                  Text('Droit burkinabè · Contrats · Procédures',
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
                ]),
              ),
            ),
            const SizedBox(height: 36),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                for (final (icone, q) in _suggestions)
                  SizedBox(
                    width: etroit ? double.infinity : 330,
                    child: Material(
                      color: fx.carte,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        hoverColor: AppColors.or.withValues(alpha: .08),
                        onTap: () => widget.onChoisir(q),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(children: [
                            Icon(icone, color: fx.accent, size: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(q,
                                  style: TextStyle(
                                      color: fx.texteDoux, fontSize: 13.5, height: 1.35)),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ]),
        ),
      ),
    );
  }
}

// ─── Bulles (reprises de message_bubble.dart du mobile) ──────────────────────

class _BulleUtilisateur extends StatelessWidget {
  final MessageModel message;
  const _BulleUtilisateur(this.message);

  @override
  Widget build(BuildContext context) {
    final fx = Fx.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 64, right: 16, top: 6, bottom: 2),
      child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4, right: 4),
          child: Text('Vous',
              style: TextStyle(
                  color: fx.attenue, fontSize: 11, fontWeight: FontWeight.w500)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: fx.sombre ? AppColors.darkInput : AppColors.lightInput,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(4),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(20),
            ),
            border: Border.all(
                color: fx.texte.withValues(alpha: .06), width: .5),
          ),
          child: Text(message.contenuAffiche,
              style: TextStyle(color: fx.texte, fontSize: 15, height: 1.5)),
        ),
      ]),
    );
  }
}

class _BulleIA extends StatelessWidget {
  final MessageModel message;
  final bool enCours;
  const _BulleIA({required this.message, required this.enCours});

  @override
  Widget build(BuildContext context) {
    final fx = Fx.of(context);
    if (message.contenu.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(left: 16, top: 12, bottom: 8),
        child: IndicateurFrappe(),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            enCours ? const FxLogoTournant(taille: 28) : const AvatarIA(),
            const SizedBox(width: 8),
            Text('FasoX IA',
                style: TextStyle(
                    color: fx.accent, fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: AppColors.or.withValues(alpha: .15),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text('IA',
                  style: TextStyle(
                      color: fx.accent, fontSize: 9, fontWeight: FontWeight.bold)),
            ),
          ]),
        ),
        TexteJuridique(message.contenu),
        if (!enCours) ...[
          _Retours(message: message),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(kAvertissement,
                style: TextStyle(
                    fontSize: 10,
                    fontStyle: FontStyle.italic,
                    color: Colors.grey.shade500)),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Divider(color: fx.texte.withValues(alpha: .12), thickness: .5),
          ),
        ],
      ]),
    );
  }
}

class _Retours extends StatelessWidget {
  final MessageModel message;
  const _Retours({required this.message});

  Future<void> _voter(BuildContext context, String vote) async {
    if (message.feedback != null) return;
    try {
      await context.read<ChatProvider>().voter(message, vote);
    } catch (_) {
      if (context.mounted) {
        afficherMessage(context, "Le vote n'a pas pu être envoyé", erreur: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final fx = Fx.of(context);
    final vote = message.feedback;
    final peutVoter = message.id != null;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(children: [
        _BoutonRetour(
          icone: Icons.copy_outlined,
          iconeActive: Icons.copy,
          actif: false,
          couleur: fx.accent,
          tooltip: 'Copier',
          onTap: () => copier(context, message.contenu),
        ),
        if (peutVoter) ...[
          const SizedBox(width: 8),
          _BoutonRetour(
            icone: Icons.thumb_up_outlined,
            iconeActive: Icons.thumb_up,
            actif: vote == 'positif',
            couleur: AppColors.vert,
            tooltip: 'Réponse utile',
            onTap: () => _voter(context, 'positif'),
          ),
          const SizedBox(width: 8),
          _BoutonRetour(
            icone: Icons.thumb_down_outlined,
            iconeActive: Icons.thumb_down,
            actif: vote == 'negatif',
            couleur: AppColors.rouge,
            tooltip: 'Réponse à améliorer',
            onTap: () => _voter(context, 'negatif'),
          ),
          if (vote != null) ...[
            const SizedBox(width: 10),
            Text(vote == 'positif' ? 'Merci !' : 'Noté, on améliore.',
                style: TextStyle(fontSize: 11, color: fx.attenue)),
          ],
        ],
      ]),
    );
  }
}

class _BoutonRetour extends StatelessWidget {
  final IconData icone;
  final IconData iconeActive;
  final bool actif;
  final Color couleur;
  final String tooltip;
  final VoidCallback onTap;
  const _BoutonRetour(
      {required this.icone,
      required this.iconeActive,
      required this.actif,
      required this.couleur,
      required this.tooltip,
      required this.onTap});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: actif ? couleur.withValues(alpha: .15) : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: actif ? couleur : Colors.grey.withValues(alpha: .3)),
            ),
            child: Icon(actif ? iconeActive : icone,
                size: 16, color: actif ? couleur : Colors.grey),
          ),
        ),
      );
}

// ─── Barre de saisie (reprise de _BottomInput du mobile) ─────────────────────

class _BarreSaisie extends StatelessWidget {
  final TextEditingController controleur;
  final FocusNode focus;
  final bool occupe;
  final void Function([String?]) onEnvoyer;
  final VoidCallback onPlus;
  const _BarreSaisie(
      {required this.controleur,
      required this.focus,
      required this.occupe,
      required this.onEnvoyer,
      required this.onPlus});

  @override
  Widget build(BuildContext context) {
    final fx = Fx.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _largeur),
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 8, 12, 20),
          decoration: BoxDecoration(
            color: fx.carte,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: fx.bord, width: .5),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Focus(
              onKeyEvent: (_, e) {
                if (e is KeyDownEvent &&
                    e.logicalKey == LogicalKeyboardKey.enter &&
                    !HardwareKeyboard.instance.isShiftPressed) {
                  onEnvoyer();
                  return KeyEventResult.handled;
                }
                return KeyEventResult.ignored;
              },
              child: TextField(
                controller: controleur,
                focusNode: focus,
                autofocus: true,
                minLines: 1,
                maxLines: 6,
                maxLength: 2000,
                keyboardType: TextInputType.multiline,
                style: TextStyle(color: fx.texte, fontSize: 16),
                decoration: InputDecoration(
                  hintText: 'Discuter avec FasoX IA...',
                  hintStyle: TextStyle(color: fx.attenue, fontSize: 16),
                  counterText: '',
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Row(children: [
                Tooltip(
                  message: 'Analyser un document',
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onPlus,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: fx.texte.withValues(alpha: .15), width: .8),
                      ),
                      child: Icon(Icons.add, color: fx.icone, size: 20),
                    ),
                  ),
                ),
                const Spacer(),
                ValueListenableBuilder(
                  valueListenable: controleur,
                  builder: (_, v, _) {
                    final actif = !occupe && v.text.trim().isNotEmpty;
                    return AnimatedSwitcher(
                      duration: const Duration(milliseconds: 150),
                      child: occupe
                          ? const SizedBox(
                              key: ValueKey('o'),
                              width: 36,
                              height: 36,
                              child: Center(child: FxLogoTournant(taille: 22)))
                          : actif
                              ? Tooltip(
                                  key: const ValueKey('e'),
                                  message: 'Envoyer (Entrée)',
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: () => onEnvoyer(),
                                    child: Container(
                                      width: 36,
                                      height: 36,
                                      decoration: const BoxDecoration(
                                          color: AppColors.or, shape: BoxShape.circle),
                                      child: const Icon(Icons.arrow_upward,
                                          color: AppColors.noir, size: 20),
                                    ),
                                  ),
                                )
                              : const SizedBox(key: ValueKey('v'), width: 36, height: 36),
                    );
                  },
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
