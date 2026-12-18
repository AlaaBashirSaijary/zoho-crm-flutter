import 'package:flutter_test/flutter_test.dart';
import 'package:zoho_crm_flutter/features/crm/data/mock_crm_repository.dart';
import 'package:zoho_crm_flutter/features/crm/domain/crm_record.dart';

void main() {
  test('parses a Zoho contact incl. Account_Name lookup', () {
    final r = CrmRecord.fromZoho(CrmModule.contacts, {
      'id': '123',
      'First_Name': 'Ada',
      'Last_Name': 'Lovelace',
      'Email': 'ada@example.com',
      'Account_Name': {'name': 'Analytical Engines', 'id': '9'},
      'Mailing_City': 'London',
    });
    expect(r.fullName, 'Ada Lovelace');
    expect(r.company, 'Analytical Engines');
    expect(r.city, 'London');
    expect(r.initials, 'AL');
  });

  test('parses a Zoho lead with null fields', () {
    final r = CrmRecord.fromZoho(CrmModule.leads, {
      'id': '7',
      'Last_Name': 'Smith',
      'First_Name': null,
      'Company': 'Acme',
      'Lead_Status': 'New',
    });
    expect(r.fullName, 'Smith');
    expect(r.company, 'Acme');
    expect(r.status, 'New');
  });

  test('NewContact only sends filled fields', () {
    const c = NewContact(lastName: 'Doe', firstName: '', email: 'a@b.c');
    expect(c.toZoho(), {'Last_Name': 'Doe', 'Email': 'a@b.c'});
  });

  group('MockCrmRepository', () {
    final repo = MockCrmRepository(latency: Duration.zero);

    test('paginates', () async {
      final p1 = await repo.list(CrmModule.contacts);
      expect(p1.items.length, 10);
      expect(p1.hasMore, isTrue);
      final p3 = await repo.list(CrmModule.contacts, page: 3);
      expect(p3.hasMore, isFalse);
    });

    test('searches case-insensitively', () async {
      final r = await repo.search(CrmModule.contacts, 'HADDAD');
      expect(r.items.single.lastName, 'Haddad');
    });

    test('creates a contact at the top of the list', () async {
      await repo.createContact(const NewContact(lastName: 'Newman'));
      expect(
        (await repo.list(CrmModule.contacts)).items.first.lastName,
        'Newman',
      );
    });
  });
}
