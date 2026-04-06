import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:le_bouclier_app/main.dart';

void main() {
  testWidgets('home screen loads', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    await tester.pumpWidget(const LeBouclierApp());

    expect(find.text('LE BOUCLIER'), findsOneWidget);
    expect(find.text('LANCER LA PARTIE'), findsOneWidget);
  });
}
