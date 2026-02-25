import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../view/weather_screen.dart';

class AeroClimeUavApp extends StatelessWidget {
  const AeroClimeUavApp({super.key});

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(useMaterial3: true);

    return MaterialApp(
      title: 'AeroClime UAV',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ru', 'RU'),
      supportedLocales: const <Locale>[
        Locale('ru', 'RU'),
      ],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: base.copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0D6EFD),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F7FB),
        appBarTheme: const AppBarTheme(centerTitle: false),
      ),
      home: const WeatherScreen(),
    );
  }
}
