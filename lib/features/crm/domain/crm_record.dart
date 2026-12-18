enum CrmModule {
  contacts('Contacts', 'Contacts'),
  leads('Leads', 'Leads');

  const CrmModule(this.apiName, this.label);
  final String apiName;
  final String label;

  /// `fields` is mandatory on Zoho CRM v8 list requests.
  String get listFields => switch (this) {
    contacts => 'First_Name,Last_Name,Email,Phone,Title,Account_Name,Mailing_City,Description,Created_Time',
    leads => 'First_Name,Last_Name,Email,Phone,Title,Company,City,Lead_Status,Description,Created_Time',
  };
}

/// A Contact or Lead, normalised into one UI-friendly shape.
class CrmRecord {
  const CrmRecord({
    required this.id,
    required this.module,
    this.firstName,
    required this.lastName,
    this.email,
    this.phone,
    this.company,
    this.title,
    this.city,
    this.status,
    this.description,
    this.createdTime,
  });

  final String id;
  final CrmModule module;
  final String? firstName;
  final String lastName;
  final String? email;
  final String? phone;
  final String? company;
  final String? title;
  final String? city;
  final String? status;
  final String? description;
  final DateTime? createdTime;

  String get fullName =>
      [firstName, lastName].where((s) => s != null && s.isNotEmpty).join(' ');

  String get initials {
    final a = (firstName?.isNotEmpty ?? false) ? firstName![0] : '';
    final b = lastName.isNotEmpty ? lastName[0] : '';
    return (a + b).toUpperCase();
  }

  factory CrmRecord.fromZoho(CrmModule module, Map<String, dynamic> j) {
    String? s(String k) {
      final v = j[k];
      return (v is String && v.isNotEmpty) ? v : null;
    }

    // Account_Name is a lookup object: {"name": "...", "id": "..."}.
    final account = j['Account_Name'];
    final company = module == CrmModule.contacts
        ? (account is Map ? account['name'] as String? : s('Account_Name'))
        : s('Company');
    return CrmRecord(
      id: j['id'].toString(),
      module: module,
      firstName: s('First_Name'),
      lastName: s('Last_Name') ?? '(no last name)',
      email: s('Email'),
      phone: s('Phone'),
      company: company,
      title: s('Title'),
      city: s(module == CrmModule.contacts ? 'Mailing_City' : 'City'),
      status: s('Lead_Status'),
      description: s('Description'),
      createdTime: DateTime.tryParse(s('Created_Time') ?? ''),
    );
  }
}

/// Payload for creating a contact.
class NewContact {
  const NewContact({
    this.firstName,
    required this.lastName,
    this.email,
    this.phone,
    this.title,
    this.city,
    this.description,
  });
  final String? firstName;
  final String lastName; // the only field Zoho requires for Contacts
  final String? email;
  final String? phone;
  final String? title;
  final String? city;
  final String? description;

  Map<String, dynamic> toZoho() => {
    if (firstName?.isNotEmpty ?? false) 'First_Name': firstName,
    'Last_Name': lastName,
    if (email?.isNotEmpty ?? false) 'Email': email,
    if (phone?.isNotEmpty ?? false) 'Phone': phone,
    if (title?.isNotEmpty ?? false) 'Title': title,
    if (city?.isNotEmpty ?? false) 'Mailing_City': city,
    if (description?.isNotEmpty ?? false) 'Description': description,
  };
}

class RecordPage {
  const RecordPage(this.items, {required this.page, required this.hasMore});
  final List<CrmRecord> items;
  final int page;
  final bool hasMore;
}
