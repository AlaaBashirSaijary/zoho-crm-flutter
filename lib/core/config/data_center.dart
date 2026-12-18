/// Zoho data centers. Each one has its own accounts (OAuth) domain and a
/// default API domain. After a token exchange, Zoho returns the authoritative
/// `api_domain`; the defaults below are only a fallback.
enum DataCenter {
  us('US', 'https://accounts.zoho.com', 'https://www.zohoapis.com'),
  eu('EU', 'https://accounts.zoho.eu', 'https://www.zohoapis.eu'),
  india('IN', 'https://accounts.zoho.in', 'https://www.zohoapis.in'),
  australia(
    'AU',
    'https://accounts.zoho.com.au',
    'https://www.zohoapis.com.au',
  ),
  japan('JP', 'https://accounts.zoho.jp', 'https://www.zohoapis.jp'),
  canada('CA', 'https://accounts.zohocloud.ca', 'https://www.zohoapis.ca'),
  saudi('SA', 'https://accounts.zoho.sa', 'https://www.zohoapis.sa'),
  china('CN', 'https://accounts.zoho.com.cn', 'https://www.zohoapis.com.cn');

  const DataCenter(this.code, this.accountsUrl, this.defaultApiDomain);

  final String code;
  final String accountsUrl;
  final String defaultApiDomain;

  static DataCenter fromCode(String code) => DataCenter.values.firstWhere(
    (d) => d.code.toUpperCase() == code.trim().toUpperCase(),
    orElse: () => DataCenter.us,
  );
}
