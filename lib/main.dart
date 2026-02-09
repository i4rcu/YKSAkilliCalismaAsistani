import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const YKSAkilliAsistan());
}

class YKSAkilliAsistan extends StatelessWidget {
  const YKSAkilliAsistan({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'YKS Akıllı Çalışma Asistanlllı',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      home: const HomeScreen(),
    );
  }
}
