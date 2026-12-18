import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pristupny_simulator_zobrazeni_multimetru/l10n/app_localizations.dart';
import 'package:pristupny_simulator_zobrazeni_multimetru/l10n/spoken_units.dart';
import 'package:pristupny_simulator_zobrazeni_multimetru/main.dart';
import 'package:pristupny_simulator_zobrazeni_multimetru/models.dart';
import 'package:pristupny_simulator_zobrazeni_multimetru/screens/multimeter_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Semantika ovládacích prvků – kontroluje strukturu stromu semantiky,
/// ne chování čtečky (to se ověřuje ručně s TalkBackem).
/// Texty se porovnávají proti aktivní lokalizaci aplikace, aby testy
/// procházely ve češtině i v angličtině.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  AppLocalizations l10nOf(WidgetTester tester) =>
      AppLocalizations.of(tester.element(find.byType(MultimeterScreen)))!;

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(const MultimeterApp());
    await tester.pumpAndSettle();
  }

  testWidgets('Dialog nastavení ohlásí svůj název', (tester) async {
    await pumpApp(tester);
    final l10n = l10nOf(tester);

    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    // AlertDialog.semanticLabel vytvoří uzel s namesRoute – bez něj by
    // čtečka ohlásila jen obecné „Upozornění“/„Alert“
    expect(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.namesRoute == true && w.properties.label == l10n.settingsTitle,
      ),
      findsOneWidget,
      reason: 'dialog nastavení má mít název „${l10n.settingsTitle}“',
    );
  });

  testWidgets('Dialog nápovědy ohlásí svůj název', (tester) async {
    await pumpApp(tester);
    final l10n = l10nOf(tester);

    await tester.tap(find.byIcon(Icons.help_outline));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.namesRoute == true && w.properties.label == l10n.helpTitle,
      ),
      findsOneWidget,
      reason: 'dialog nápovědy má mít název „${l10n.helpTitle}“',
    );
  });

  testWidgets('Displej má label, hint a živou oblast bez duplicit', (tester) async {
    await pumpApp(tester);
    final l10n = l10nOf(tester);

    final display = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.header == true && w.properties.liveRegion == true,
    );
    expect(display, findsOneWidget);

    final props = tester.widget<Semantics>(display).properties;
    expect(props.label, startsWith(l10n.displayLabel));
    expect(props.label, contains(l10n.displayValueSemantics(l10n.spokenUnit(MeasurementQuantity.voltage, 'mV'), '0')));
    // jednotka se má vyslovovat („millivolt“), ne posílat symbolem („mV“)
    expect(props.label, isNot(contains('mV')));
    // hint doplňuje rozsah a typ displeje místo duplikace labelu
    expect(props.hint, isNotNull);
    expect(props.hint, isNot(equals(props.label)));
    expect(props.hint, contains(l10n.rangeLabel));
  });

  testWidgets('Popisné texty pod displejem se pro čtečku nekombinují s label', (tester) async {
    await pumpApp(tester);

    // řádek „jednotka • rozsah • typ displeje • čtení/s“
    final metaText = find.textContaining(' • ');
    expect(metaText, findsOneWidget);
    expect(
      find.ancestor(of: metaText, matching: find.byType(ExcludeSemantics)),
      findsOneWidget,
      reason: 'text pod displejem má být skrytý pro čtečku, informace je v hintu',
    );
  });
}
