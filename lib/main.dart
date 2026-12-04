import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/localization/app_localizations.dart';
import 'core/router/app_router.dart';
import 'core/theme/theme.dart';
import 'core/services/exchange_rate_service.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Firebase Init ─────────────────────────────────────────────────────────
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // ── Init Exchange Rates ───────────────────────────────────────────────────
  ExchangeRateService.instance.fetchRates();

  // ── System UI Overlay ─────────────────────────────────────────────────────
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Color(0xFF1B2A4A),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  GoogleFonts.config.allowRuntimeFetching = true;

  runApp(
    const ProviderScope(
      child: GoDirectlyDashApp(),
    ),
  );
}

class GoDirectlyDashApp extends ConsumerWidget {
  const GoDirectlyDashApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final router = ref.watch(routerProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final Size designSize;
        if (width >= 1100) {
          designSize = const Size(1440, 900);
        } else if (width >= 600) {
          designSize = const Size(768, 1024);
        } else {
          designSize = const Size(390, 844);
        }

        return ScreenUtilInit(
          designSize: designSize,
          minTextAdapt: true,
          splitScreenMode: true,
          builder: (context, child) {
            return MaterialApp.router(
              title: 'Go Directly - Admin Dashboard',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              routerConfig: router,
              locale: locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              builder: (context, child) {
                return Directionality(
                  textDirection: locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
                  child: DefaultTextStyle(
                    style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      fontFamily: 'Outfit',
                    ),
                    child: child ?? const SizedBox.shrink(),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
