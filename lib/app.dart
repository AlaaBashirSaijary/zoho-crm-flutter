import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/crm/presentation/connect_page.dart';
import 'features/crm/presentation/home_page.dart';
import 'features/crm/presentation/providers.dart';

class ZohoCrmApp extends StatelessWidget {
  const ZohoCrmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zoho CRM Flutter',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFFE42527),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          isDense: true,
        ),
      ),
      home: const _Gate(),
    );
  }
}

/// Shows the connect screen until a refresh token exists (live mode only).
class _Gate extends ConsumerWidget {
  const _Gate();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conn = ref.watch(connectionProvider);
    return conn.when(
      data: (connected) => connected ? const HomePage() : const ConnectPage(),
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => ConnectPage(error: e.toString()),
    );
  }
}
