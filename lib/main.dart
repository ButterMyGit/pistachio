import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/shell/app_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: PistachioApp()));
}

class PistachioApp extends ConsumerWidget {
  const PistachioApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);

    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        final lightTheme = CashewThemeBuilder.build(
          brightness: Brightness.light,
          accentColor: settings.accentColor,
          materialYou: settings.materialYou,
        );
        final darkTheme = CashewThemeBuilder.build(
          brightness: Brightness.dark,
          accentColor: settings.accentColor,
          materialYou: settings.materialYou,
          amoledDark: settings.amoledDark,
        );

        return MaterialApp(
          title: 'Pistachio',
          debugShowCheckedModeBanner: false,
          themeMode: settings.themeMode,
          theme: lightTheme,
          darkTheme: darkTheme,
          home: const AppShell(),
        );
      },
    );
  }
}
