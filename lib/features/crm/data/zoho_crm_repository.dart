import '../../../core/error/crm_exception.dart';
import '../../../core/network/zoho_api_client.dart';
import '../domain/crm_record.dart';
import '../domain/crm_repository.dart';

/// Live implementation on top of Zoho CRM REST API v8.
///  GET  /crm/v8/{module}?fields=..&page=..&per_page=..
///  GET  /crm/v8/{module}/search?word=..
///  GET  /crm/v8/{module}/{id}
///  POST /crm/v8/Contacts   {"data":[{...}]}
class ZohoCrmRepository implements CrmRepository {
  ZohoCrmRepository(this._api, {this.perPage = 20});
  final ZohoApiClient _api;
  final int perPage;

  @override
  Future<RecordPage> list(CrmModule module, {int page = 1}) async {
    final json = await _api.get(
      module.apiName,
      query: {
        'fields': module.listFields,
        'page': page,
        'per_page': perPage,
        'sort_by': 'Created_Time',
        'sort_order': 'desc',
      },
    );
    return _page(module, json, page);
  }

  @override
  Future<RecordPage> search(
    CrmModule module,
    String query, {
    int page = 1,
  }) async {
    final json = await _api.get(
      '${module.apiName}/search',
      query: {'word': query, 'page': page, 'per_page': perPage},
    );
    return _page(module, json, page);
  }

  @override
  Future<CrmRecord> getById(CrmModule module, String id) async {
    final json = await _api.get('${module.apiName}/$id');
    final data = (json['data'] as List?) ?? const [];
    if (data.isEmpty) throw const CrmException('Record not found.');
    return CrmRecord.fromZoho(module, Map<String, dynamic>.from(data.first));
  }

  @override
  Future<CrmRecord> createContact(NewContact contact) async {
    final json = await _api.post('Contacts', {
      'data': [contact.toZoho()],
    });
    final result = ((json['data'] as List?) ?? const []).firstOrNull;
    if (result is! Map || result['code'] != 'SUCCESS') {
      throw CrmException(
        (result is Map ? result['message'] : null)?.toString() ??
            'Zoho could not create the contact.',
        code: result is Map ? result['code']?.toString() : null,
      );
    }
    // The create response only returns the id: fetch the full record.
    return getById(CrmModule.contacts, (result['details'] as Map)['id']);
  }

  RecordPage _page(CrmModule m, Map<String, dynamic> json, int page) {
    final data = (json['data'] as List?) ?? const [];
    final more = (json['info'] as Map?)?['more_records'] == true;
    return RecordPage(
      [
        for (final r in data)
          CrmRecord.fromZoho(m, Map<String, dynamic>.from(r as Map)),
      ],
      page: page,
      hasMore: more,
    );
  }
}
