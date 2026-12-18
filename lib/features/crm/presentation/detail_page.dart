import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/crm_record.dart';
import 'providers.dart';

class DetailPage extends ConsumerWidget {
  const DetailPage({super.key, required this.record});
  final CrmRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Show the list data immediately, then upgrade to the full record.
    final full = ref
        .watch(recordDetailProvider((module: record.module, id: record.id)))
        .asData
        ?.value;
    final r = full ?? record;
    return Scaffold(
      appBar: AppBar(title: Text(record.module.label.replaceAll('s', ''))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: CircleAvatar(
              radius: 36,
              child: Text(r.initials, style: const TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              r.fullName,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          if (r.title != null) Center(child: Text(r.title!)),
          const SizedBox(height: 16),
          _row(
            Icons.email_outlined,
            'Email',
            r.email,
            r.email == null ? null : Uri(scheme: 'mailto', path: r.email),
          ),
          _row(
            Icons.phone_outlined,
            'Phone',
            r.phone,
            r.phone == null ? null : Uri(scheme: 'tel', path: r.phone),
          ),
          _row(Icons.business_outlined, 'Company', r.company),
          _row(Icons.location_city_outlined, 'City', r.city),
          _row(Icons.flag_outlined, 'Status', r.status),
          _row(Icons.notes_outlined, 'Description', r.description),
          _row(
            Icons.schedule,
            'Created',
            r.createdTime?.toLocal().toString().split('.').first,
          ),
          _row(Icons.tag, 'Zoho ID', r.id),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String? value, [Uri? link]) {
    if (value == null) return const SizedBox.shrink();
    return ListTile(
      leading: Icon(icon),
      title: Text(value),
      subtitle: Text(label),
      onTap: link == null ? null : () => launchUrl(link),
    );
  }
}
