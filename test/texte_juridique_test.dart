// SEC-06 : le texte de l'IA ne doit jamais faire charger une image (fuite « zéro clic »).
import 'package:fasox_web/widgets/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets("une image Markdown n'est jamais chargée, seule sa description s'affiche",
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: TexteJuridique(
            'Réponse.\n\n![Logo officiel](https://pirate.example/x.png?d=SECRET)'),
      ),
    ));
    expect(find.byType(Image), findsNothing);
    expect(find.text('Logo officiel'), findsOneWidget);
  });
}
