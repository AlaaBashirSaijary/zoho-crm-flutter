import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/crm_record.dart';
import 'providers.dart';

class AddContactPage extends ConsumerStatefulWidget {
  const AddContactPage({super.key});
  @override
  ConsumerState<AddContactPage> createState() => _AddContactPageState();
}

class _AddContactPageState extends ConsumerState<AddContactPage> {
  final _form = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _title = TextEditingController();
  final _city = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_first, _last, _email, _phone, _title, _city]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final created = await ref
          .read(crmRepositoryProvider)
          .createContact(
            NewContact(
              firstName: _first.text.trim(),
              lastName: _last.text.trim(),
              email: _email.text.trim(),
              phone: _phone.text.trim(),
              title: _title.text.trim(),
              city: _city.text.trim(),
            ),
          );
      if (mounted) Navigator.of(context).pop(created);
    } catch (e) {
      setState(() {
        _saving = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget field(
      String label,
      TextEditingController c, {
      String? Function(String?)? validator,
      TextInputType? type,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: c,
        keyboardType: type,
        validator: validator,
        decoration: InputDecoration(labelText: label),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('New contact')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            field('First name', _first),
            field(
              'Last name *',
              _last,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required by Zoho' : null,
            ),
            field(
              'Email',
              _email,
              type: TextInputType.emailAddress,
              validator: (v) => (v != null && v.isNotEmpty && !v.contains('@'))
                  ? 'Invalid email'
                  : null,
            ),
            field('Phone', _phone, type: TextInputType.phone),
            field('Job title', _title),
            field('City', _city),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save to Zoho CRM'),
            ),
          ],
        ),
      ),
    );
  }
}
