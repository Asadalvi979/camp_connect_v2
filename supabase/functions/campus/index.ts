import postgres from 'npm:postgres@3.4.7';
import { driverFor } from './postgres.mjs';
import { actions } from './actions.mjs';
import { CampusError, configureDatabase, db, dispatch } from './database.mjs';

const publishableKeys = JSON.parse(Deno.env.get('SUPABASE_PUBLISHABLE_KEYS') || '{}');
const authApiKey = publishableKeys.default || Deno.env.get('SUPABASE_ANON_KEY');
if (!authApiKey) throw new Error('Missing project publishable key.');

const database = postgres(Deno.env.get('CAMPUS_DATABASE_URL') || Deno.env.get('SUPABASE_DB_URL')!, {
  max: 2,
  prepare: false,
  idle_timeout: 15,
  connect_timeout: 10,
});
configureDatabase(driverFor(database));

const headers = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, apikey, content-type, x-client-info, x-supabase-client-platform, x-supabase-client-platform-version, x-supabase-client-runtime, x-supabase-client-runtime-version',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Cache-Control': 'no-store',
};
const reply = (value: unknown, status = 200) => Response.json(value, { status, headers });
const statuses: Record<string, number> = {
  'invalid-argument': 400,
  'unauthenticated': 401,
  'permission-denied': 403,
  'not-found': 404,
  'already-exists': 409,
  'failed-precondition': 409,
  'aborted': 409,
  'resource-exhausted': 429,
};

// Reclaim removed albums and interrupted uploads through the Storage API, which
// deletes the underlying bytes as well as the catalog row. An expired upload
// becomes ineligible for publication a full day before it can be reclaimed.
async function cleanUnusedPhotos() {
  try {
    const key = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ||
      JSON.parse(Deno.env.get('SUPABASE_SECRET_KEYS') || '{}').default;
    if (!key) return;
    const prefixes = await db.unusedPostPhotos();
    if (!prefixes.length) return;
    const response = await fetch(Deno.env.get('SUPABASE_URL') + '/storage/v1/object/community-post-photos', {
      method: 'DELETE',
      headers: { apikey: key, ...(key.startsWith('sb_secret_') ? {} : { Authorization: 'Bearer ' + key }),
        'Content-Type': 'application/json' },
      body: JSON.stringify({ prefixes }),
    });
    if (!response.ok) console.warn('Post photo cleanup deferred', response.status);
  } catch {
    console.warn('Post photo cleanup deferred');
  }
}

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers });
  if (request.method !== 'POST') return reply({ message: 'Use POST.' }, 405);
  try {
    const authorization = request.headers.get('Authorization');
    if (!authorization?.startsWith('Bearer ')) throw new CampusError('unauthenticated', 'Sign in first.');
    // Validate the live access token with Supabase Auth for both legacy and new signing keys.
    const response = await fetch(Deno.env.get('SUPABASE_URL') + '/auth/v1/user', {
      headers: {
        Authorization: authorization,
        apikey: authApiKey,
      },
    });
    if (!response.ok) {
      if (response.status >= 500) throw new Error('Auth service unavailable');
      throw new CampusError('unauthenticated', 'Your session expired. Sign in again.');
    }
    const user = await response.json();
    if (!user.id) throw new CampusError('unauthenticated', 'Sign in first.');
    let payload;
    try {
      payload = await request.json();
    } catch {
      throw new CampusError('invalid-argument', 'Invalid request.');
    }
    const action = actions.get(payload?.action);
    if (!action || !payload.data || typeof payload.data !== 'object' || Array.isArray(payload.data)) {
      throw new CampusError('invalid-argument', 'Unknown action or invalid data.');
    }
    // Auth validated this exact bearer above. Use only its session ID to fence refreshed tokens.
    const segment = authorization.slice(7).split('.')[1];
    const claims = JSON.parse(atob(segment.replace(/-/g,'+').replace(/_/g,'/')));
    const result = await dispatch(actions, payload.action, {
      uid: user.id, sessionId:claims.session_id, email: user.email, emailConfirmed: !!user.email_confirmed_at,
    }, payload.data);
    if (payload.action === 'publishPhotoPost' || (payload.action === 'submitDraft' && payload.data.kind === 'post') || payload.action === 'moderatePost' ||
      (payload.action === 'editPost' && payload.data.remove === true)) {
      EdgeRuntime.waitUntil(cleanUnusedPhotos());
    }
    return reply(result);
  } catch (error) {
    if (error instanceof CampusError) {
      return reply({ code: error.code, message: error.message }, statuses[error.code] ?? 400);
    }
    console.error('Campus action failed', error instanceof Error ? error.name : 'unknown');
    return reply({ code: 'internal', message: 'Could not complete this request. Please retry.' }, 500);
  }
});
