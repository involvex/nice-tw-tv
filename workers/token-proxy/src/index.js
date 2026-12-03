/// Nice TV edge worker: Twitch app-token proxy only.
///
/// Secrets:
///   TWITCH_CLIENT_ID
///   TWITCH_CLIENT_SECRET
///
/// Live alerts in the Android app use Twitch EventSub WebSocket + local
/// notifications. Unauthenticated /devices and /eventsub routes are removed.

/** @type {{ token: string, expiresAt: number, tokenType: string } | null} */
let cached = null;

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: corsHeaders() });
    }

    // Former optional FCM / EventSub webhook routes — refuse without auth.
    if (url.pathname === '/devices' || url.pathname === '/eventsub') {
      return json({ error: 'gone' }, 410);
    }

    if (url.pathname !== '/' && url.pathname !== '') {
      return json({ error: 'not_found' }, 404);
    }

    if (request.method !== 'GET' && request.method !== 'POST') {
      return json({ error: 'method_not_allowed' }, 405);
    }

    return issueAppToken(env);
  },
};

async function issueAppToken(env) {
  const clientId = env.TWITCH_CLIENT_ID;
  const clientSecret = env.TWITCH_CLIENT_SECRET;
  if (!clientId || !clientSecret) {
    return json({ error: 'misconfigured' }, 500);
  }

  const now = Date.now();
  if (cached && cached.expiresAt > now + 60_000) {
    const expiresIn = Math.max(0, Math.floor((cached.expiresAt - now) / 1000));
    return json(
      {
        access_token: cached.token,
        expires_in: expiresIn,
        token_type: cached.tokenType,
      },
      200,
    );
  }

  const body = new URLSearchParams({
    client_id: clientId,
    client_secret: clientSecret,
    grant_type: 'client_credentials',
  });

  const upstream = await fetch('https://id.twitch.tv/oauth2/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body,
  });

  if (!upstream.ok) {
    const payload = await upstream.text();
    return new Response(payload, {
      status: upstream.status,
      headers: {
        ...corsHeaders(),
        'Content-Type': 'application/json',
        'Cache-Control': 'no-store',
      },
    });
  }

  const data = await upstream.json();
  const accessToken = data.access_token;
  const expiresIn = Number(data.expires_in) || 3600;
  const tokenType = data.token_type || 'bearer';

  if (!accessToken || typeof accessToken !== 'string') {
    return json({ error: 'upstream_invalid' }, 502);
  }

  cached = {
    token: accessToken,
    expiresAt: now + expiresIn * 1000,
    tokenType,
  };

  return json(
    {
      access_token: accessToken,
      expires_in: expiresIn,
      token_type: tokenType,
    },
    200,
  );
}

function corsHeaders() {
  return {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type',
  };
}

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      ...corsHeaders(),
      'Content-Type': 'application/json',
      'Cache-Control': 'no-store',
    },
  });
}
