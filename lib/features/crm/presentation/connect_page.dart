import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// Live mode only: paste the one-time grant code from the Zoho API Console
/// (Self Client). It is exchanged for a refresh token kept in secure storage.
class ConnectPage extends ConsumerStatefulWidget {
  const ConnectPage({super.key, this.error});
  final String? error;
  @override
  ConsumerState<ConnectPage> createState() => _ConnectPageState();
}

class _ConnectPageState extends ConsumerState<ConnectPage> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dc = ref.watch(appConfigProvider).dataCenter;
    return Scaffold(
      appBar: AppBar(title: const Text('Connect to Zoho CRM')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Data center: ${dc.code} (${dc.accountsUrl})'),
          const SizedBox(height: 12),
          const Text(
            'In api-console.zoho.com open your Self Client, generate a code '
            'with scopes ZohoCRM.modules.contacts.ALL,ZohoCRM.modules.leads.ALL '
            'and paste it here. It expires within minutes.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _code,
            decoration: const InputDecoration(labelText: 'Grant code'),
          ),
          if (widget.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                widget.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () =>
                ref.read(connectionProvider.notifier).connect(_code.text),
            child: const Text('Connect'),
          ),
        ],
      ),
    );
  }
}
