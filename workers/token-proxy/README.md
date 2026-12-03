# Nice TV token proxy (Cloudflare Worker)

Deployed URL (involvex account):

```text
https://nice-tv-token-proxy.involvex.workers.dev
```

Keeps the Twitch client secret off-device. The Flutter app calls this Worker to
obtain a Helix **app** access token (client credentials). Responses are cached
in the isolate until shortly before expiry.

Unauthenticated `/devices` and `/eventsub` routes return `410 Gone`. Live alerts
in the app use Twitch EventSub WebSocket + local OS notifications.

## Deploy / update

```bash
cd workers/token-proxy
echo YOUR_CLIENT_ID | npx wrangler secret put TWITCH_CLIENT_ID
echo YOUR_CLIENT_SECRET | npx wrangler secret put TWITCH_CLIENT_SECRET
npx wrangler deploy
```

## App `.env` (release)

```env
CLIENT_ID=your_public_client_id
TOKEN_PROXY_URL=https://nice-tv-token-proxy.involvex.workers.dev
```

Leave `SECRET` unset for release builds.
