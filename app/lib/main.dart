import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'month_page.dart';

void main() => runApp(const KalenderApp());

class KalenderApp extends StatelessWidget {
  const KalenderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kalender',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      darkTheme: ThemeData(
          colorSchemeSeed: Colors.indigo, brightness: Brightness.dark),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        const Locale('en'),
        for (final code in kMaterialSupportedLanguages)
          if (code != 'en') Locale(code),
      ],
      home: const MonthPage(),
    );
  }
}
