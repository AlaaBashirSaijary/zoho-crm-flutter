import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/crm_record.dart';
import 'add_contact_page.dart';
import 'detail_page.dart';
import 'providers.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});
  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _tab = 0;
  CrmModule get _module => CrmModule.values[_tab];

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(_module.label),
        actions: [
          if (!config.useMock)
            IconButton(
              tooltip: 'Disconnect',
              icon: const Icon(Icons.logout),
              onPressed: () =>
                  ref.read(connectionProvider.notifier).disconnect(),
            ),
        ],
        bottom: config.useMock
            ? const PreferredSize(
                preferredSize: Size.fromHeight(28),
                child: _DemoBanner(),
              )
            : null,
      ),
      body: _RecordList(key: ValueKey(_module), module: _module),
      floatingActionButton: _module == CrmModule.contacts
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.person_add),
              label: const Text('New contact'),
              onPressed: () async {
                final created = await Navigator.of(context).push<CrmRecord>(
                  MaterialPageRoute(builder: (_) => const AddContactPage()),
                );
                if (created != null) {
                  ref
                      .read(recordListProvider(CrmModule.contacts).notifier)
                      .prepend(created);
                }
              },
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Contacts',
          ),
          NavigationDestination(
            icon: Icon(Icons.trending_up),
            selectedIcon: Icon(Icons.trending_up),
            label: 'Leads',
          ),
        ],
      ),
    );
  }
}

class _DemoBanner extends StatelessWidget {
  const _DemoBanner();
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    height: 28,
    alignment: Alignment.center,
    color: Theme.of(context).colorScheme.tertiaryContainer,
    child: const Text(
      'Demo mode · mock data, no Zoho account needed',
      style: TextStyle(fontSize: 12),
    ),
  );
}

class _RecordList extends ConsumerStatefulWidget {
  const _RecordList({super.key, required this.module});
  final CrmModule module;
  @override
  ConsumerState<_RecordList> createState() => _RecordListState();
}

class _RecordListState extends ConsumerState<_RecordList> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 300) {
        ref.read(recordListProvider(widget.module).notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = recordListProvider(widget.module);
    final state = ref.watch(provider);
    final notifier = ref.read(provider.notifier);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            onChanged: notifier.setQuery,
            decoration: InputDecoration(
              hintText: 'Search ${widget.module.label.toLowerCase()}…',
              prefixIcon: const Icon(Icons.search),
            ),
          ),
        ),
        Expanded(child: _body(state, notifier)),
      ],
    );
  }

  Widget _body(RecordListState state, RecordListController notifier) {
    if (state.items.isEmpty && state.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.items.isEmpty && state.error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(state.error!, textAlign: TextAlign.center),
            TextButton(onPressed: notifier.refresh, child: const Text('Retry')),
          ],
        ),
      );
    }
    if (state.items.isEmpty) {
      return const Center(child: Text('No records found.'));
    }
    return RefreshIndicator(
      onRefresh: notifier.refresh,
      child: ListView.builder(
        controller: _scroll,
        itemCount: state.items.length + (state.loading ? 1 : 0),
        itemBuilder: (context, i) {
          if (i >= state.items.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final r = state.items[i];
          return ListTile(
            leading: CircleAvatar(child: Text(r.initials)),
            title: Text(r.fullName),
            subtitle: Text(
              [r.title, r.company].whereType<String>().join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: r.status == null ? null : Chip(label: Text(r.status!)),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => DetailPage(record: r))),
          );
        },
      ),
    );
  }
}
