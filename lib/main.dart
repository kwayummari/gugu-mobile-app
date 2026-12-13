import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:gugu/src/localization/app_language.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore_for_file: prefer_const_constructors
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:gugu/src/functions/createMaterialColor.dart';
import 'package:gugu/src/provider/login-provider.dart';
import 'package:gugu/src/utils/constants/app_const.dart';
import 'package:gugu/src/utils/routes/route-names.dart';
import 'package:gugu/src/utils/routes/routes.dart';
import 'package:provider/provider.dart';
import 'package:responsive_framework/responsive_wrapper.dart';
import 'package:responsive_framework/utils/scroll_behavior.dart';

Future main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  final prefs = await SharedPreferences.getInstance();
  runApp(
    MyApp(
      language:
          prefs.getString(AppLanguage.preferenceKey) == 'sw' ? 'sw' : 'en',
    ),
  );
}

class MyApp extends StatelessWidget {
  final String language;
  const MyApp({super.key, this.language = 'en'});
  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => MyProvider()),
      ChangeNotifierProvider(create: (_) => AppLanguage(language)),
    ],
    child: Consumer<AppLanguage>(
      builder:
          (context, language, _) => MaterialApp(
            locale: Locale(language.code),
            supportedLocales: const [Locale('en'), Locale('sw')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            initialRoute: RouteNames.splash,
            routes: routes,
            builder:
                (context, widget) => ResponsiveWrapper.builder(
                  ClampingScrollWrapper.builder(context, widget!),
                  breakpoints: const [
                    ResponsiveBreakpoint.resize(480, name: MOBILE),
                    ResponsiveBreakpoint.autoScale(800, name: TABLET),
                    ResponsiveBreakpoint.resize(1000, name: DESKTOP),
                    ResponsiveBreakpoint.autoScale(1700, name: 'XL'),
                    ResponsiveBreakpoint.autoScale(2460, name: '4K'),
                  ],
                ),
            debugShowCheckedModeBanner: false,
            title: 'Gugu Beauty',
            theme: ThemeData(
              cardColor: Colors.white,
              scaffoldBackgroundColor: Colors.white,
              canvasColor: Colors.white,
              appBarTheme: const AppBarTheme(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                surfaceTintColor: Colors.transparent,
              ),
              highlightColor: const Color(0x1F263238),
              splashColor: const Color(0x1F263238),
              primaryColor: AppConst.primary,
              visualDensity: VisualDensity.adaptivePlatformDensity,
              colorScheme: ColorScheme.fromSwatch(
                primarySwatch: createMaterialColor(AppConst.primary),
              ).copyWith(
                surface: Colors.white,
                onSurface: Colors.black,
                surfaceTint: Colors.transparent,
                primaryContainer: const Color(0xFFF3F4F6),
                secondaryContainer: const Color(0xFFF3F4F6),
                tertiary: AppConst.primary,
                tertiaryContainer: const Color(0xFFF3F4F6),
                surfaceContainerLowest: Colors.white,
                surfaceContainerLow: const Color(0xFFF9FAFB),
                surfaceContainer: const Color(0xFFF3F4F6),
                surfaceContainerHigh: const Color(0xFFE5E7EB),
                surfaceContainerHighest: const Color(0xFFD1D5DB),
                errorContainer: const Color(0xFFF3F4F6),
              ),
              // Make all buttons outlined by default
              elevatedButtonTheme: ElevatedButtonThemeData(
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.all<Color>(
                    Colors.transparent,
                  ),
                  foregroundColor: WidgetStateProperty.all<Color>(
                    AppConst.primary,
                  ),
                  side: WidgetStateProperty.all<BorderSide>(
                    BorderSide(color: AppConst.primary, width: 2),
                  ),
                ),
              ),
              outlinedButtonTheme: OutlinedButtonThemeData(
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.all<Color>(
                    Colors.transparent,
                  ),
                  foregroundColor: WidgetStateProperty.all<Color>(
                    AppConst.primary,
                  ),
                  side: WidgetStateProperty.all<BorderSide>(
                    BorderSide(color: AppConst.primary, width: 2),
                  ),
                ),
              ),
            ),
          ),
    ),
  );
}
