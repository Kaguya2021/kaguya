# NightChat — Supabase + GitHub Pages

The Supabase project URL and publishable key supplied by the owner are already configured in `app.js`. The publishable key is intended for browser use; never put a `secret` or `service_role` key in GitHub Pages.

## Setup (required)
1. In Supabase Dashboard open **SQL Editor → New query**.
2. Paste all of `supabase-setup.sql` and press **Run**. This creates profiles, conversations, messages, RLS policies, and the private `chat-files` Storage bucket.
3. Open **Authentication → Providers → Email** and turn **Confirm email OFF**. The app uses a generated internal email like `nickname@nightchat.local`, so no verification email can be received. This setting is necessary for the simple nickname + personal-code flow.
4. In **Authentication → URL Configuration**, add your GitHub Pages URL to Site URL / Redirect URLs, e.g. `https://YOURNAME.github.io/YOURREPO/`.
5. Upload `index.html`, `style.css`, and `app.js` to your GitHub repository. Keep `supabase-setup.sql` and this README for setup/reference.
6. GitHub repo → Settings → Pages → Deploy from a branch → `main` → `/ (root)` → Save.

## First test
Open the published site in two separate browsers or devices. Register two different nicknames (3–24 chars; Latin letters, digits, `_`, `-`) with passwords of at least 6 characters. Search for the other user and send a message/file.

## Notes and limits
- GitHub Pages only hosts the frontend. Supabase Auth, Postgres, Realtime and Storage provide the backend.
- Text is not artificially truncated by the UI. PostgreSQL `text` is large, but practical limits, quotas and bandwidth still apply.
- Uploads are stored as-is (the browser app does not recompress them). Bucket is configured for 100 MiB per file. Storage limits, bandwidth and project plan still apply.
- Supabase publishable key is public by design; database/storage security relies on Row Level Security policies in the SQL script. Never expose secret/service_role keys.
- This is an MVP: direct messages, text, file attachments and image previews. No groups, calls, end-to-end encryption, push notifications, edit/delete, or account recovery.
- The username-to-email convention is a simple demo login scheme. Use unique, strong passwords. For production use, consider a proper username authentication flow with a trusted server/Edge Function and abuse controls.
