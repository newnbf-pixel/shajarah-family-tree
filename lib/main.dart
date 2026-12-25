import 'package:material_ui/material_ui.dart';

import 'state/family_tree_controller.dart';
import 'theme/app_theme.dart';
import 'ui/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = FamilyTreeController();
  await controller.initialize();
  runApp(ShajarahApp(controller: controller));
}

class ShajarahApp extends StatelessWidget {
  const ShajarahApp({super.key, required this.controller});

  final FamilyTreeController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final preset = controller.settings.accentPreset;
        return MaterialApp(
          title: 'شجرة النسب',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: AppTheme.light(primaryColor: preset.lightPrimary),
          darkTheme: AppTheme.dark(primaryColor: preset.darkPrimary),
          themeMode: controller.settings.themePreference.themeMode,
          home: HomeScreen(controller: controller),
        );
      },
    );
  }
}
