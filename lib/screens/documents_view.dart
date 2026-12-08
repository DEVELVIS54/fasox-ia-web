import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/models.dart';
import '../providers/chat_provider.dart';
import '../providers/document_provider.dart';
import '../widgets/commun.dart';

class DocumentsView extends StatefulWidget {
  const DocumentsView({super.key});
  @override
  State<DocumentsView> createState() => _DocumentsViewState();
}

class _DocumentsViewState extends State<DocumentsView> {
  Uint8List? _octets;
  String? _nom;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => context.read<DocumentProvider>().charger());
  }

  Future<void> _choisir() async {
    final fichiers =
        await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
    if (fichiers.isEmpty) return;
    final f = fichiers.first;
    final octets = await f.readAsBytes();
    if (!mounted) return;
    if (octets.length > 10 * 1024 * 1024) {
      afficherMessage(context, 'Le fichier dépasse 10 Mo', erreur: true);
      return;
    }
    setState(() {
      _octets = octets;
      _nom = f.name;
    });
    context.read<DocumentProvider>().afficher(null);
  }

  Future<void> _analyser() async {
    if (_octets == null) return;
    final r = await context.read<DocumentProvider>().analyser(_octets!, _nom!);
    if (r != null && mounted) {
      setState(() {
        _octets = null;
        _nom = null;
      });
      context.read<ChatProvider>().chargerConversations(silencieux: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fx = Fx.of(context);
    final docs = context.watch<DocumentProvider>();
    final large = MediaQuery.sizeOf(context).width >= 1200;

    final gauche = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _ZoneDepot(
        nom: _nom,
        taille: _octets?.length,
        onTap: docs.analyseEnCours ? null : _choisir,
      ),
      const SizedBox(height: 14),
      ElevatedButton(
        onPressed: (_octets == null || docs.analyseEnCours) ? null : _analyser,
        child: docs.analyseEnCours
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: fx.boutonTexte))
            : const Text('ANALYSER LE DOCUMENT'),
      ),
      const SizedBox(height: 28),
      Text('Documents analysés',
          style: TextStyle(color: fx.attenue, fontSize: 13, fontWeight: FontWeight.w600)),
      const SizedBox(height: 10),
      _Historique(docs: docs),
    ]);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: large ? 1240 : 780),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Analyse de document juridique',
                style: TextStyle(
                    color: fx.texte, fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(
              'Contrat, bail, acte notarié, jugement… FasoX IA identifie les parties, '
              'les clauses essentielles, la base légale et les points de risque.',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 24),
            if (large)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 380, child: gauche),
                const SizedBox(width: 32),
                Expanded(child: _Resultat(docs: docs)),
              ])
            else ...[
              gauche,
              const SizedBox(height: 28),
              _Resultat(docs: docs),
            ],
          ]),
        ),
      ),
    );
  }
}

/// Zone de dépôt en pointillés dorés (style upload_screen du mobile).
class _ZoneDepot extends StatelessWidget {
  final String? nom;
  final int? taille;
  final VoidCallback? onTap;
  const _ZoneDepot({this.nom, this.taille, this.onTap});

  @override
  Widget build(BuildContext context) {
    final fx = Fx.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: CustomPaint(
        painter: _Pointilles(AppColors.or),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.or.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(children: [
            Icon(Icons.picture_as_pdf, color: fx.accent, size: 40),
            const SizedBox(height: 12),
            Text(nom ?? 'Sélectionner un PDF',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: fx.texte, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(
                taille != null
                    ? '${(taille! / 1024).toStringAsFixed(0)} Ko · cliquez pour changer'
                    : 'PDF texte (non scanné), 10 Mo maximum',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
          ]),
        ),
      ),
    );
  }
}

class _Pointilles extends CustomPainter {
  final Color couleur;
  const _Pointilles(this.couleur);
  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(
        Offset.zero & size, const Radius.circular(20));
    final chemin = Path()..addRRect(rr);
    final p = Paint()
      ..color = couleur
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final m in chemin.computeMetrics()) {
      for (double d = 0; d < m.length; d += 12) {
        canvas.drawPath(m.extractPath(d, d + 6), p);
      }
    }
  }

  @override
  bool shouldRepaint(_Pointilles o) => o.couleur != couleur;
}

class _Historique extends StatelessWidget {
  final DocumentProvider docs;
  const _Historique({required this.docs});

  @override
  Widget build(BuildContext context) {
    final fx = Fx.of(context);
    if (docs.chargement && docs.documents.isEmpty) {
      return const Padding(
          padding: EdgeInsets.all(16), child: Center(child: FxLogoTournant(taille: 24)));
    }
    if (docs.documents.isEmpty) {
      return Text('Aucun document pour le moment',
          style: TextStyle(color: fx.attenue, fontSize: 13));
    }
    return Column(children: [
      for (final d in docs.documents)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Material(
            color: docs.resultat?.id == d.id
                ? AppColors.or.withValues(alpha: .12)
                : fx.carte,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: d.resultat != null ? () => docs.afficher(d) : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(children: [
                  Icon(Icons.picture_as_pdf_outlined, color: fx.accent, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(d.nom,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: fx.texte, fontSize: 14)),
                      Text(
                          '${d.tailleFormatee}${d.createdAt != null ? ' · ${_date(d.createdAt!)}' : ''}',
                          style: TextStyle(color: fx.attenue, fontSize: 12)),
                    ]),
                  ),
                  _Statut(d.statut),
                ]),
              ),
            ),
          ),
        ),
    ]);
  }

  static String _date(DateTime d) {
    final l = d.toLocal();
    String p(int n) => n.toString().padLeft(2, '0');
    return '${p(l.day)}/${p(l.month)}/${l.year}';
  }
}

class _Statut extends StatelessWidget {
  final String statut;
  const _Statut(this.statut);
  @override
  Widget build(BuildContext context) {
    final (libelle, couleur) = switch (statut) {
      'analyse' => ('Analysé', AppColors.vert),
      'erreur' => ('Erreur', AppColors.rouge),
      _ => ('En attente', const Color(0xFFE0A800)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: couleur.withValues(alpha: .35)),
      ),
      child: Text(libelle,
          style: TextStyle(color: couleur, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

class _Resultat extends StatelessWidget {
  final DocumentProvider docs;
  const _Resultat({required this.docs});

  int? _conversationDe(BuildContext context, DocumentModel d) {
    if (d.conversationId != null) return d.conversationId;
    final titre = 'Document : ${d.nom.length > 50 ? d.nom.substring(0, 50) : d.nom}';
    for (final c in context.read<ChatProvider>().conversations) {
      if (c.titre == titre) return c.id;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final fx = Fx.of(context);

    if (docs.erreur != null) return BandeauErreur(docs.erreur!);

    if (docs.analyseEnCours) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(40),
        decoration:
            BoxDecoration(color: fx.carte, borderRadius: BorderRadius.circular(20)),
        child: const Center(
            child: IndicateurFrappe(texte: 'FasoX IA analyse votre document...')),
      );
    }

    final d = docs.resultat;
    if (d == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(40),
        decoration:
            BoxDecoration(color: fx.carte, borderRadius: BorderRadius.circular(20)),
        child: Column(children: [
          FxLogo(taille: 40, couleur: fx.sombre ? Colors.white24 : Colors.black26),
          const SizedBox(height: 12),
          Text('Le rapport d’analyse s’affichera ici',
              style: TextStyle(color: fx.attenue)),
        ]),
      );
    }

    final convId = _conversationDe(context, d);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.or.withValues(alpha: .4)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.auto_awesome, color: fx.accent, size: 20),
          const SizedBox(width: 8),
          Text('Résultat de l’analyse',
              style: TextStyle(color: fx.accent, fontWeight: FontWeight.bold)),
          const Spacer(),
          _Statut(d.statut),
        ]),
        const SizedBox(height: 6),
        Text(d.nom,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: fx.attenue, fontSize: 13)),
        const SizedBox(height: 14),
        Container(
          decoration: const BoxDecoration(
              border: Border(left: BorderSide(color: AppColors.or, width: 3))),
          padding: const EdgeInsets.only(left: 16),
          child: SelectionArea(child: TexteJuridique(d.resultat ?? '')),
        ),
        const SizedBox(height: 16),
        Text(kAvertissement,
            style: TextStyle(
                fontSize: 11, fontStyle: FontStyle.italic, color: Colors.grey.shade500)),
        const SizedBox(height: 18),
        Wrap(spacing: 10, runSpacing: 10, children: [
          if (convId != null)
            ElevatedButton.icon(
              onPressed: () => context.read<ChatProvider>().ouvrir(convId),
              icon: const Icon(Icons.chat_bubble_outline, size: 18),
              label: const Text('CONTINUER LA CONVERSATION'),
            ),
          OutlinedButton.icon(
            onPressed: () => copier(context, d.resultat ?? ''),
            icon: const Icon(Icons.copy_outlined, size: 18),
            label: const Text('Copier le rapport'),
          ),
        ]),
      ]),
    );
  }
}
