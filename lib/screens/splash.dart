import 'package:flutter/material.dart';

import '../config/theme.dart';
import '../widgets/commun.dart';

/// Splash du mobile : fond noir, étoile, « FASOX IA », fine barre dorée.
class Splash extends StatefulWidget {
  const Splash({super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200))
    ..forward();
  late final _fondu = CurvedAnimation(parent: _c, curve: const Interval(0, .6));
  late final _echelle = Tween(begin: .7, end: 1.0)
      .animate(CurvedAnimation(parent: _c, curve: Curves.elasticOut));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.noir,
      body: Stack(children: [
        Center(
          child: FadeTransition(
            opacity: _fondu,
            child: ScaleTransition(
              scale: _echelle,
              child: const Column(mainAxisSize: MainAxisSize.min, children: [
                FxLogo(taille: 100, couleur: Colors.white),
                SizedBox(height: 24),
                MarqueCapitales(),
                SizedBox(height: 8),
                Text('Assistant Juridique',
                    style: TextStyle(color: Colors.grey, fontSize: 14, letterSpacing: 2)),
              ]),
            ),
          ),
        ),
        Positioned(
          bottom: 40,
          left: 40,
          right: 40,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: LinearProgressIndicator(
                backgroundColor: Colors.grey.shade800,
                color: AppColors.or,
                minHeight: 2,
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class MarqueCapitales extends StatelessWidget {
  final double taille;
  const MarqueCapitales({super.key, this.taille = 32});
  @override
  Widget build(BuildContext context) => Text.rich(TextSpan(children: [
        TextSpan(
            text: 'FASOX',
            style: TextStyle(
                color: Colors.white,
                fontSize: taille,
                fontWeight: FontWeight.w900,
                letterSpacing: 4)),
        TextSpan(
            text: ' IA',
            style: TextStyle(
                color: AppColors.or,
                fontSize: taille,
                fontWeight: FontWeight.w900,
                letterSpacing: 4)),
      ]));
}
