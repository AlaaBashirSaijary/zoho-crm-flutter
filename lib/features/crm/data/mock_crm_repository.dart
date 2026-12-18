import '../domain/crm_record.dart';
import '../domain/crm_repository.dart';

/// In-memory repository with fictional data: the app is fully usable as a
/// demo without any Zoho credentials, including search and "add contact".
class MockCrmRepository implements CrmRepository {
  MockCrmRepository({
    this.perPage = 10,
    this.latency = const Duration(milliseconds: 350),
  }) {
    var i = 0;
    for (final r in _contacts) {
      _records[CrmModule.contacts]!.add(
        CrmRecord(
          id: 'c${++i}',
          module: CrmModule.contacts,
          firstName: r[0],
          lastName: r[1],
          email:
              '${r[0].toLowerCase()}.${r[1].toLowerCase()}@${r[2].toLowerCase().replaceAll(' ', '')}.example',
          phone: '+1 555 01${(10 + i).toString().padLeft(2, '0')}',
          company: r[2],
          title: r[3],
          city: r[4],
          createdTime: DateTime(2026, 11, 28).subtract(Duration(days: i * 3)),
        ),
      );
    }
    for (final r in _leads) {
      _records[CrmModule.leads]!.add(
        CrmRecord(
          id: 'l${++i}',
          module: CrmModule.leads,
          firstName: r[0],
          lastName: r[1],
          email:
              '${r[0].toLowerCase()}@${r[2].toLowerCase().replaceAll(' ', '')}.example',
          phone: '+44 20 7946 0${(100 + i).toString().substring(1)}',
          company: r[2],
          title: r[3],
          city: r[4],
          status: r[5],
          createdTime: DateTime(2026, 12, 10).subtract(Duration(days: i)),
        ),
      );
    }
  }

  final int perPage;
  final Duration latency;
  final _records = {
    CrmModule.contacts: <CrmRecord>[],
    CrmModule.leads: <CrmRecord>[],
  };

  Future<RecordPage> _paged(List<CrmRecord> all, int page) async {
    await Future<void>.delayed(latency);
    final start = (page - 1) * perPage;
    final slice = all.skip(start).take(perPage).toList();
    return RecordPage(slice, page: page, hasMore: start + perPage < all.length);
  }

  @override
  Future<RecordPage> list(CrmModule module, {int page = 1}) =>
      _paged(_records[module]!, page);

  @override
  Future<RecordPage> search(CrmModule module, String query, {int page = 1}) {
    final q = query.toLowerCase();
    final hits = _records[module]!.where(
      (r) => [
        r.fullName,
        r.email,
        r.company,
        r.phone,
        r.title,
      ].any((v) => v?.toLowerCase().contains(q) ?? false),
    );
    return _paged(hits.toList(), page);
  }

  @override
  Future<CrmRecord> getById(CrmModule module, String id) async {
    await Future<void>.delayed(latency ~/ 2);
    return _records[module]!.firstWhere((r) => r.id == id);
  }

  @override
  Future<CrmRecord> createContact(NewContact c) async {
    await Future<void>.delayed(latency);
    final record = CrmRecord(
      id: 'c${DateTime.now().microsecondsSinceEpoch}',
      module: CrmModule.contacts,
      firstName: c.firstName,
      lastName: c.lastName,
      email: c.email,
      phone: c.phone,
      title: c.title,
      city: c.city,
      description: c.description,
      createdTime: DateTime.now(),
    );
    _records[CrmModule.contacts]!.insert(0, record);
    return record;
  }

  static const _contacts = [
    ['Layla', 'Haddad', 'Northwind Labs', 'CTO', 'Amman'],
    ['Omar', 'Farouk', 'Bluepeak Logistics', 'Operations Manager', 'Cairo'],
    ['Sara', 'Lindqvist', 'Fjord Analytics', 'Data Lead', 'Oslo'],
    ['Daniel', 'Okafor', 'Greenfield Energy', 'Procurement', 'Lagos'],
    ['Mina', 'Kato', 'Sakura Retail', 'Head of Sales', 'Osaka'],
    ['Yusuf', 'Demir', 'Anatolia Foods', 'Founder', 'Izmir'],
    ['Hannah', 'Becker', 'Rheinwerk GmbH', 'Product Owner', 'Cologne'],
    ['Carlos', 'Mendes', 'Atlas Freight', 'Account Executive', 'Lisbon'],
    ['Nour', 'Salem', 'Cedar Health', 'Clinic Director', 'Beirut'],
    ['Priya', 'Nair', 'Lotus Software', 'Engineering Manager', 'Bengaluru'],
    ['Tomas', 'Novak', 'Vltava Systems', 'IT Director', 'Prague'],
    ['Aisha', 'Rahman', 'Crescent Capital', 'Analyst', 'Dubai'],
    ['Lucas', 'Martin', 'Maison Verte', 'Marketing Lead', 'Lyon'],
    ['Eva', 'Kowalska', 'Baltic Works', 'Finance Manager', 'Gdansk'],
    ['Ibrahim', 'Khalil', 'Sandstone Build', 'Project Manager', 'Riyadh'],
    ['Grace', 'Mwangi', 'Savanna Telecom', 'Partnerships', 'Nairobi'],
    ['Noah', 'Fischer', 'Alpen Mobility', 'Fleet Manager', 'Zurich'],
    ['Rania', 'Zidane', 'Medina Crafts', 'Owner', 'Tunis'],
    ['Oliver', 'Grant', 'Harbour & Co', 'Legal Counsel', 'Sydney'],
    ['Mei', 'Chen', 'Jade Interactive', 'Game Producer', 'Singapore'],
    ['Karim', 'Benali', 'Oasis Travel', 'Sales Director', 'Casablanca'],
    ['Sofia', 'Rossi', 'Terra Design', 'Creative Director', 'Milan'],
    ['Adam', 'Kowal', 'Nordic Pulse', 'CEO', 'Stockholm'],
    ['Dina', 'Mostafa', 'Delta Pay', 'Risk Officer', 'Alexandria'],
  ];

  static const _leads = [
    ['Jamal', 'Idris', 'Summit Agro', 'Buyer', 'Khartoum', 'New'],
    ['Elena', 'Petrova', 'Volga Tech', 'CTO', 'Kazan', 'Contacted'],
    ['Marcus', 'Webb', 'Ironbridge Ltd', 'Director', 'Leeds', 'Qualified'],
    ['Yara', 'Nasser', 'Pearl Hospitality', 'GM', 'Doha', 'New'],
    ['Felix', 'Baumann', 'Edelweiss AG', 'Head of IT', 'Bern', 'Contacted'],
    ['Amira', 'Said', 'Nile Media', 'Producer', 'Giza', 'Nurturing'],
    ['Hugo', 'Silva', 'Costa Verde', 'Owner', 'Porto', 'New'],
    ['Zainab', 'Obi', 'Lagos Fintech', 'COO', 'Lagos', 'Qualified'],
    ['Ravi', 'Menon', 'Spice Route', 'Founder', 'Kochi', 'Contacted'],
    ['Clara', 'Jensen', 'Kattegat Marine', 'Sales', 'Aarhus', 'New'],
    ['Tariq', 'Aziz', 'Indus Textiles', 'Buyer', 'Karachi', 'Nurturing'],
    ['Nina', 'Volkova', 'Aurora Labs', 'R&D Lead', 'Tallinn', 'Contacted'],
  ];
}
