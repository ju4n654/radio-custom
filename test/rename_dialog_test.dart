import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:radio_custom/widgets/text_prompt_dialog.dart';

void main() {
  testWidgets('renombrar abre, guarda y cierra sin romper el árbol',
      (tester) async {
    String? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                result = await promptText(
                  context,
                  title: 'Cambiar nombre',
                  initialText: 'Emotion 98.3',
                  hintText: 'Nombre de la pista',
                );
              },
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Cambiar nombre'), findsOneWidget);
    expect(find.text('Emotion 98.3'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Flash FM');
    await tester.tap(find.text('Guardar'));

    // El diálogo se anima al salir; esto reproduce el crash del controlador
    // liberado antes de tiempo.
    await tester.pumpAndSettle();

    expect(result, 'Flash FM');
    expect(find.text('Cambiar nombre'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancelar devuelve null', (tester) async {
    String? result = 'sin tocar';

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                result = await promptText(
                  context,
                  title: 'Cambiar nombre',
                  initialText: 'Pista',
                );
              },
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(result, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no se puede guardar un nombre vacío', (tester) async {
    String? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                result = await promptText(
                  context,
                  title: 'Cambiar nombre',
                  initialText: 'Pista',
                );
              },
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    // Sigue abierto y no devolvió nada todavía.
    expect(result, isNull);
    expect(find.text('Cambiar nombre'), findsOneWidget);
  });
}
