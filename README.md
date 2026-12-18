# Zoho CRM Flutter

A clean Flutter client for **Zoho CRM** (REST API v8, OAuth 2.0). Browse **Contacts** and **Leads**, view details, search, and create contacts. Runs out of the box in a **mock/offline demo mode**, so you can try it without a Zoho account.

| Contacts | Search | Detail | New contact | Leads |
|---|---|---|---|---|
| ![](docs/screenshots/01-contacts.png) | ![](docs/screenshots/02-search.png) | ![](docs/screenshots/03-detail.png) | ![](docs/screenshots/04-new-contact.png) | ![](docs/screenshots/05-leads.png) |

> Arabic documentation (Zoho CRM, OAuth flow, code walkthrough, interview Q&A): [docs/README.ar.md](docs/README.ar.md)

## Screenshots (detailed walkthrough)
All captured from the app running in demo mode (mock data, fictional people); screen 11 is the live-mode start screen.

| # | Screen | What it shows |
|---|---|---|
| 01 | ![](docs/screenshots/01-contacts.png) | **Contacts list**: demo banner, search box, paged list, "New contact" button, Contacts / Leads tabs |
| 02 | ![](docs/screenshots/02-search.png) | **Search** (debounced) filtering contacts as you type |
| 03 | ![](docs/screenshots/03-detail.png) | **Contact detail**: email / phone are tappable, company, city, created time, record ID |
| 04 | ![](docs/screenshots/04-new-contact.png) | **New contact form** |
| 05 | ![](docs/screenshots/05-leads.png) | **Leads list** with lead status chips |
| 06 | ![](docs/screenshots/06-search-no-results.png) | **Empty search result** (Zoho answers HTTP 204; the app shows a friendly empty state) |
| 07 | ![](docs/screenshots/07-lead-detail.png) | **Lead detail** including Lead Status |
| 08 | ![](docs/screenshots/08-new-contact-validation.png) | **Form validation**: Last Name is the only field Zoho requires |
| 09 | ![](docs/screenshots/09-new-contact-filled.png) | **Filled form** ready to save |
| 10 | ![](docs/screenshots/10-contact-created.png) | **After saving**: the new contact appears at the top of the list |
| 11 | ![](docs/screenshots/11-connect-screen-live-mode.png) | **Live mode start screen**: paste the Self Client grant code (shown for the EU data center) |

## Features
- List Contacts / Leads with infinite scroll and pull-to-refresh
- Record detail (tap email / phone to launch mail / dialer)
- Debounced search (Zoho `search?word=`)
- Create a contact (`POST /Contacts`)
- OAuth 2.0 with safe refresh-token handling
- Mock mode with fictional data when no credentials are configured
- Unit tests for token handling, parsing and the mock repository; CI via GitHub Actions

## Quick start (demo mode, no credentials)
```bash
flutter pub get
flutter run            # mock mode: no env.json -> no credentials -> demo data
flutter test
```

## Live mode (real Zoho CRM data)
1. Create a Self Client in the [Zoho API Console](https://api-console.zoho.com) and note the Client ID / Secret.
2. `cp env.example.json env.json` (git-ignored) and fill in the values and your data center code (`US`, `EU`, `IN`, `AU`, `JP`, `CA`, `SA`, `CN`).
3. In the console, **Generate Code** with scopes `ZohoCRM.modules.contacts.ALL,ZohoCRM.modules.leads.ALL`.
4. Run: `flutter run --dart-define-from-file=env.json`
5. Paste the code on the Connect screen. It is exchanged for a refresh token and stored in the Keychain / Keystore.

Notes: Zoho's API does not send CORS headers, so live mode targets Android / iOS / desktop, not Flutter Web (web runs the mock demo). `USE_MOCK: true` forces demo mode even with credentials.

## Zoho facts used (from the v8 docs; re-verify against the official pages before production)
| Topic | Value |
|---|---|
| Token endpoint | `POST https://accounts.zoho.<dc>/oauth/v2/token` |
| Accounts domains | `.com` (US), `.eu`, `.in`, `.com.au`, `.jp`, `.com.cn`, `accounts.zohocloud.ca` (CA), `accounts.zoho.sa` (SA) |
| API base | `api_domain` returned by the token response (e.g. `https://www.zohoapis.eu`) + `/crm/v8/` |
| Auth header | `Authorization: Zoho-oauthtoken <access_token>` |
| Scopes | `ZohoCRM.modules.contacts.ALL`, `ZohoCRM.modules.leads.ALL` (use `.READ`/`.CREATE` for least privilege) |
| List | `GET /Contacts?fields=...&page=&per_page=` (`fields` is mandatory in v8) |
| Search | `GET /Contacts/search?word=...` (HTTP 204 = no results) |
| Create | `POST /Contacts` body `{"data":[{"Last_Name":"..."}]}` (`Last_Name` required) |
| Token lifetime | access token 1 h; refresh token until revoked |

Official docs: [OAuth overview](https://www.zoho.com/crm/developer/docs/api/v8/oauth-overview.html) · [Tokens](https://www.zoho.com/crm/developer/docs/api/v8/access-refresh.html) · [Multi-DC](https://www.zoho.com/crm/developer/docs/api/v8/multi-dc.html) · [Search](https://www.zoho.com/crm/developer/docs/api/v8/search-records.html)

## Architecture
```
lib/
├─ main.dart, app.dart              entry point, theme, connect-gate
├─ core/
│  ├─ config/    AppConfig (--dart-define), DataCenter
│  ├─ auth/      ZohoAuthService (token lifecycle), TokenStore (secure storage)
│  ├─ network/   ZohoApiClient (Dio, signs requests, retries once on 401)
│  └─ error/     CrmException, AuthException
└─ features/crm/
   ├─ domain/        CrmRecord, NewContact, CrmRepository (interface)
   ├─ data/          ZohoCrmRepository (live) · MockCrmRepository (demo)
   └─ presentation/  Riverpod providers, Home / Detail / AddContact / Connect pages
```
```
UI ─▶ Riverpod controllers ─▶ CrmRepository ─┬─▶ ZohoCrmRepository ─▶ ZohoApiClient ─▶ ZohoAuthService ─▶ accounts.zoho.*
                                              └─▶ MockCrmRepository (in-memory)
```
**Key decisions**
- **Repository pattern**: the UI depends on an interface; mock vs live is one provider switch.
- **Refresh-token safety**: only the refresh token is persisted (secure storage); access tokens stay in memory and are reused until 60 s before expiry; concurrent callers share a single in-flight refresh; a 401 triggers exactly one forced refresh and retry; errors never log tokens.
- **Secrets**: injected at build time from a git-ignored `env.json`. For production, do not ship a client secret in a mobile binary: use a backend token broker or an Authorization-Code + PKCE flow (see the Arabic doc, Q&A).
- **Stale-response guard** in the list controller so slow searches cannot overwrite newer ones.

## Not included (ideas)
Edit/delete, other modules, offline cache, Authorization-Code + PKCE login, company lookup when creating a contact.

## License
MIT
