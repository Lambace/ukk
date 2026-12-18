import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';

const cDark = Color(0xFF2B2559);
const cDark2 = Color(0xFF38316E);
const cLight = Color(0xFFEDEFF9);
const cInk = Color(0xFF3B3663);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPaintBaselinesEnabled = false;
  debugPaintSizeEnabled = false;
  debugPaintPointersEnabled = false;
  debugPaintLayerBordersEnabled = false;
  debugRepaintRainbowEnabled = false;
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final authService = AuthService();
  await authService.cleanupDotZeroUsers();
  await authService.seedDefaultUsers();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final poppins = GoogleFonts.poppinsTextTheme();
    TextStyle plain(TextStyle? style) => (style ?? const TextStyle()).copyWith(
      decoration: TextDecoration.none,
      decorationColor: Colors.transparent,
    );
    final textTheme = poppins.copyWith(
      displayLarge: plain(poppins.displayLarge),
      displayMedium: plain(poppins.displayMedium),
      displaySmall: plain(poppins.displaySmall),
      headlineLarge: plain(poppins.headlineLarge),
      headlineMedium: plain(poppins.headlineMedium),
      headlineSmall: plain(poppins.headlineSmall),
      titleLarge: plain(poppins.titleLarge),
      titleMedium: plain(poppins.titleMedium),
      titleSmall: plain(poppins.titleSmall),
      bodyLarge: plain(poppins.bodyLarge),
      bodyMedium: plain(poppins.bodyMedium),
      bodySmall: plain(poppins.bodySmall),
      labelLarge: plain(poppins.labelLarge),
      labelMedium: plain(poppins.labelMedium),
      labelSmall: plain(poppins.labelSmall),
    );
    return MaterialApp(
      title: 'Sertifikasi TKJ',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(textTheme: textTheme, useMaterial3: true),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: DefaultTextStyle.merge(
          style: const TextStyle(
            decoration: TextDecoration.none,
            decorationColor: Colors.transparent,
          ),
          child: Material(
            color: cLight,
            child: SizedBox.expand(child: child),
          ),
        ),
      ),
      home: const Root(),
    );
  }
}

class Root extends StatelessWidget {
  const Root({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cLight,
      extendBody: true,
      body: Material(
        // ← tambah pembungkus ini
        color: cLight,
        child: const LoginScreen(),
      ),
    );
  }
}
