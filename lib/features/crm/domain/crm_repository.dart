import 'crm_record.dart';

/// The only thing the UI knows about data. Swapped between the live Zoho
/// implementation and the in-memory mock at start-up.
abstract class CrmRepository {
  Future<RecordPage> list(CrmModule module, {int page = 1});
  Future<RecordPage> search(CrmModule module, String query, {int page = 1});
  Future<CrmRecord> getById(CrmModule module, String id);
  Future<CrmRecord> createContact(NewContact contact);
}
