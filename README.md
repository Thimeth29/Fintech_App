# FinSmart — Personal Finance Management

Flutter app (Android / iOS / Web) for managing personal expenses and
investments, with CSE market insights and a Gemini-powered financial XAI
assistant. Built with the Provider (MVVM) pattern and Supabase as the
backend.

## 1. Install dependencies

```bash
flutter pub get
```

## 2. Set up the database

Before first run, open the SQL Editor for the Supabase project configured
in `lib/core/config/supabase_config.dart` and run `supabase_schema.sql`
from the root of this project. It creates:

- `profiles` — name/email/mobile for each signed-up user
- `expenses` — expenditure tracking entries
- `investment_actions` — history of investment decisions logged from the
  analytics pages
- `chat_messages` — reserved for persisting XAI conversations

Every table has Row Level Security enabled so a user can only read/write
their own rows.

Also confirm, under Authentication -> Providers, that Email sign-up is
enabled (it is by default), and under Authentication -> URL
Configuration that email confirmation is either disabled for testing or
that you have an email provider configured — otherwise signUp will
succeed but the account won't be usable until confirmed.

## 3. Set up the Financial XAI (Gemini)

The Financial XAI uses Google Gemini. Create a Gemini API key
in Google AI Studio, then keep it in the ignored local `dart_defines.env`
file rather than committing it:

```bash
cp dart_defines.env.example dart_defines.env
# Replace YOUR_GEMINI_API_KEY_HERE in dart_defines.env with your key.
flutter run --dart-define-from-file=dart_defines.env
```

For web/release builds, pass the same `--dart-define-from-file` option to
`flutter build`. Without a key, chat remains available but AI replies
will be offline. A configured key is not proof that the key is valid;
the XAI checks connectivity when you send a message.

**Production security:** a key compiled into a Flutter client can be
extracted from the app. For a public release, move Gemini requests behind
an authenticated backend endpoint with rate limits; do not ship a
production provider key in the mobile/web bundle.

## 4. Run

```bash
flutter run                # mobile/desktop, pick a device
flutter run -d chrome       # web
```

## App structure (MVVM)

```
lib/
  core/       config, theme, router stub, shared widgets
  models/     plain data classes
  services/   talk to Supabase / CSE / Gemini — no UI, no state
  viewmodels/ ChangeNotifier classes the views watch via Provider
  views/      screens, grouped by feature (auth, home, investments, ...)
```

## Notes & honest limitations

- The XAI fetches CSE context when a chat opens from unofficial
  `cse.lk/api` endpoints. This is a snapshot, not a streaming feed; the
  endpoint can change, fail, or return delayed data.
- The Investment Trainer's `market_prices` values come from the
  scheduled GitHub Actions scraper, which runs every 30 minutes during
  weekday CSE trading hours (and daily for other sources). Supabase
  Realtime pushes scraper updates to the app; it does not make the
  upstream prices real-time. Set the workflow's `SUPABASE_URL` and
  `SUPABASE_SERVICE_ROLE_KEY` repository secrets, apply the schema, and
  verify the workflow runs on the default branch. Use **Actions →
  Market data scraper → Run workflow** to test it manually.
- SEC (government securities), FD, and Gold pages use clearly-labelled
  reference figures, not a live feed, since there's no free public API
  for these. Swap lib/services/asset_data_service.dart for a real data
  source when you have one.
- Insights and suggested actions are rule-based (fast, free, always
  available). The Financial XAI (Gemini) is there for open-ended questions.
- Login uses email/password (Supabase's built-in auth), not just a name.
