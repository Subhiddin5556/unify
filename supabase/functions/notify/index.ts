// Unify — the push sender.
//
// Readme §9: "Pushes are sent by a Supabase Edge Function called `notify`. It
// accepts calls only from admins and uses FCM HTTP v1 with a service account
// stored in Supabase secrets. Every push carries data (type, courseId, date),
// so the app can refresh and open the right screen."
//
// This is the only place a service account ever lives. It never goes in the app.
//
// Secrets it needs (START.md §5 walks through setting them):
//   FCM_SERVICE_ACCOUNT  the whole service account JSON, as one line
//
// Supabase provides SUPABASE_URL and SUPABASE_ANON_KEY automatically.

import { createClient } from 'jsr:@supabase/supabase-js@2';

interface NotifyRequest {
  /** What happened. Carried through so the app can decide what to refresh. */
  type: 'timetable' | 'change' | 'announcement';
  /** Which courses to tell. Null or empty means everyone. */
  courseIds?: string[] | null;
  title: string;
  body: string;
  /** The date a change applies to, as `2026-10-05`. */
  date?: string | null;
}

interface ServiceAccount {
  client_email: string;
  private_key: string;
  project_id: string;
}

const FCM_SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });

/** PEM to the raw DER bytes `crypto.subtle` wants. */
function pemToBytes(pem: string): Uint8Array {
  const base64 = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, '')
    .replace(/-----END PRIVATE KEY-----/, '')
    .replace(/\s+/g, '');
  const binary = atob(base64);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes;
}

const base64url = (input: string | Uint8Array): string => {
  const bytes = typeof input === 'string'
    ? new TextEncoder().encode(input)
    : input;
  let binary = '';
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
};

/**
 * Trades the service account for an OAuth2 access token.
 *
 * Google's libraries are not available in the edge runtime, so this signs the
 * JWT grant directly: RS256 over {header}.{claims}, as documented for service
 * account flows.
 */
async function accessToken(account: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = base64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claims = base64url(
    JSON.stringify({
      iss: account.client_email,
      scope: FCM_SCOPE,
      aud: 'https://oauth2.googleapis.com/token',
      iat: now,
      exp: now + 3600,
    }),
  );

  const key = await crypto.subtle.importKey(
    'pkcs8',
    pemToBytes(account.private_key).buffer as ArrayBuffer,
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const signature = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    key,
    new TextEncoder().encode(`${header}.${claims}`),
  );

  const assertion = `${header}.${claims}.${base64url(new Uint8Array(signature))}`;

  const response = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion,
    }),
  });

  if (!response.ok) {
    throw new Error(`token exchange failed: ${await response.text()}`);
  }
  const { access_token } = await response.json();
  return access_token as string;
}

/** Sends one message to one FCM topic. */
async function sendToTopic(
  account: ServiceAccount,
  token: string,
  topic: string,
  request: NotifyRequest,
): Promise<boolean> {
  const response = await fetch(
    `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`,
    {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${token}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        message: {
          topic,
          notification: { title: request.title, body: request.body },
          // The data block is what lets the app refresh and open the right day
          // rather than only showing a banner.
          data: {
            type: request.type,
            ...(request.courseIds?.[0] ? { courseId: request.courseIds[0] } : {}),
            ...(request.date ? { date: request.date } : {}),
          },
          android: {
            priority: 'HIGH',
            notification: {
              // Matches the channel the app creates, so Android applies the
              // importance the student chose rather than a default.
              channel_id: 'unify_changes',
              icon: 'ic_notification',
              color: '#FFB547',
            },
          },
        },
      }),
    },
  );

  if (!response.ok) {
    console.error(`FCM refused topic ${topic}: ${await response.text()}`);
    return false;
  }
  return true;
}

Deno.serve(async (req: Request) => {
  if (req.method !== 'POST') {
    return json({ error: 'POST only' }, 405);
  }

  // --- only admins may send ------------------------------------------------
  //
  // The caller's own JWT is used, so `is_admin()` answers for *them*. The
  // service role key is deliberately not used for this check: it would make
  // every caller look like an admin.
  const authorization = req.headers.get('Authorization');
  if (!authorization) {
    return json({ error: 'not signed in' }, 401);
  }

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_ANON_KEY')!,
    { global: { headers: { Authorization: authorization } } },
  );

  const { data: isAdmin, error: adminError } = await supabase.rpc('is_admin');
  if (adminError || isAdmin !== true) {
    return json({ error: 'admins only' }, 403);
  }

  // --- what to send --------------------------------------------------------
  let request: NotifyRequest;
  try {
    request = await req.json();
  } catch {
    return json({ error: 'expected a JSON body' }, 400);
  }

  if (!request.title || !request.body) {
    return json({ error: 'title and body are required' }, 400);
  }

  const rawAccount = Deno.env.get('FCM_SERVICE_ACCOUNT');
  if (!rawAccount) {
    // Not an error worth failing a publish over: the timetable is already
    // saved, and this only means nobody was pushed about it.
    return json({ sent: 0, reason: 'FCM_SERVICE_ACCOUNT is not set' }, 200);
  }

  let account: ServiceAccount;
  try {
    account = JSON.parse(rawAccount);
  } catch {
    return json({ error: 'FCM_SERVICE_ACCOUNT is not valid JSON' }, 500);
  }

  // Readme §9: the device subscribes to `course_<courseId>` and `all`.
  const topics = request.courseIds?.length
    ? request.courseIds.map((id) => `course_${id.replace(/[^a-zA-Z0-9\-_.~%]/g, '_')}`)
    : ['all'];

  try {
    const token = await accessToken(account);
    const results = await Promise.all(
      topics.map((topic) => sendToTopic(account, token, topic, request)),
    );
    return json({ sent: results.filter(Boolean).length, topics: topics.length });
  } catch (error) {
    console.error(error);
    return json({ error: `${error}` }, 500);
  }
});
