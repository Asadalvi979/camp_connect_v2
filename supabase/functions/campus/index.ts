import {configureDirectFiles,directPdfPreview,cleanupDirectFiles} from './direct_files.mjs';
import {configureProjectFiles,cleanupProjectFiles} from './project_files.mjs';
import {configureAcademicValidation,cleanupAcademic,academicPdfPreview} from './academic_files.mjs';
import {configureCommunityMedia,readStagedPostPhoto} from './community_media.mjs';
import {configureIdentityStorage} from './account_management.mjs';
import {downloadIdentityFile,writeIdentityFile,reclaimIdentityFiles} from './identity_storage.mjs';
import postgres from 'npm:postgres@3.4.7';
import { driverFor } from './postgres.mjs';
import { actions } from './actions.mjs';
import { CampusError, configureDatabase, db, dispatch } from './database.mjs';

// Keep document parser initialization off account, feed and messaging requests.
async function loadDocumentParser(format:string) {
  if(format==='pdf') {
    const parser=await import('npm:pdf-lib@1.17.1/dist/pdf-lib.min.js');
    return {pdf:parser.default??parser};
  }
  const parser=await import('npm:saxes@6.0.0');
  return {xml:parser.SaxesParser};
}
configureAcademicValidation(loadDocumentParser);
configureDirectFiles(loadDocumentParser);
configureProjectFiles(async () => {
  const parser=await import('npm:pdf-lib@1.17.1/dist/pdf-lib.min.js');
  return parser.default??parser;
});
configureCommunityMedia(readStagedPostPhoto);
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
configureIdentityStorage(writeIdentityFile,downloadIdentityFile);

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

// This GET-only command uses the same dispatch/session gate as whole-document delivery.
const previewActions = new Map([['academicDelivery',academicPdfPreview],['directFileDelivery',directPdfPreview]]);
const previewHeaders = {...headers,
  'Access-Control-Allow-Methods': 'GET, OPTIONS',
  'Access-Control-Allow-Headers': 'authorization, apikey, range, if-range',
  'Access-Control-Expose-Headers': 'Content-Range, Accept-Ranges, Content-Length, ETag',
  'Cache-Control': 'private, no-store',
};
Deno.serve(async (request) => {
  const url = new URL(request.url);
  const directPreview = ['/campus/direct-preview','/functions/v1/campus/direct-preview'].includes(url.pathname);
  const preview = directPreview || ['/campus/academic-preview', '/functions/v1/campus/academic-preview'].includes(url.pathname);
  if (preview && request.method === 'OPTIONS') return new Response(null, {status: 204, headers: previewHeaders});
  if (preview && request.method !== 'GET') return new Response(null, {status: 405, headers: {...previewHeaders, Allow: 'GET, OPTIONS'}});
  if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers });
  if (!preview && request.method !== 'POST') return reply({ message: 'Use POST.' }, 405);
  const requestId = crypto.randomUUID();
  let boundary = 'auth';
  let command = 'unparsed';
  let operation = '';
  try {
    const authorization = request.headers.get('Authorization');
    if (!authorization?.startsWith('Bearer ')) throw new CampusError('unauthenticated', 'Sign in first.');
    // Validate the live access token with Supabase Auth for both legacy and new signing keys.
    const response = await fetch(Deno.env.get('SUPABASE_URL') + '/auth/v1/user', {
      signal: AbortSignal.timeout(8000),
      headers: {
        Authorization: authorization,
        apikey: authApiKey,
      },
    });
    if (!response.ok) {
      if (response.status >= 500 || response.status === 429) { await response.body?.cancel(); throw new Error('Live Auth temporarily unavailable'); }
      throw new CampusError('unauthenticated', 'Your session expired. Sign in again.');
    }
    const user = await response.json();
    if (!user.id) throw new CampusError('unauthenticated', 'Sign in first.');
    boundary = 'request';
    let payload;
    try {
      payload = preview ? {action: directPreview?'directFileDelivery':'academicDelivery', data: {
        id: url.searchParams.get('id'), version: url.searchParams.get('version'), fileId:url.searchParams.get('version'), messageId:url.searchParams.get('messageId'),
        purpose: url.searchParams.get('purpose') ?? 'preview',
        range: request.headers.get('Range'), ifRange: request.headers.get('If-Range'),
      }} : await request.json();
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
    command = payload.action; // The action table validated this name above.
    // Only a validated operation identifier is diagnostic data. Never record
    // tokens, SQL, paths, payloads or database error messages.
    if ((command === 'submitDraft' || command === 'resolveDraft') &&
        typeof payload.data?.operation === 'string' &&
        /^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/i.test(payload.data.operation)) {
      operation = payload.data.operation;
    }
    boundary = 'dispatch';
    const result = await dispatch(preview ? previewActions : actions, payload.action, {
      uid: user.id, sessionId:claims.session_id, email: user.email, emailConfirmed: !!user.email_confirmed_at,
    }, payload.data);
    boundary = 'post-commit';
    if (preview) return new Response(result.bytes, {status: result.status, headers: {...previewHeaders, ...result.headers}});
    if (payload.action === 'publishPhotoPost' || (payload.action === 'submitDraft' && payload.data.kind === 'post') || payload.action === 'moderatePost' ||
      (payload.action === 'editPost' && payload.data.remove === true)) {
      EdgeRuntime.waitUntil(cleanUnusedPhotos());
    }
    if(payload.action==='saveIdentityFile') EdgeRuntime.waitUntil(reclaimIdentityFiles().catch(()=>console.warn('Identity file cleanup deferred')));
    if (command==='validateAcademicUpload' || command==='beginAcademicUpload' || (command==='submitDraft' && payload.data.kind==='resource')) {
      EdgeRuntime.waitUntil(cleanupAcademic().catch(()=>console.warn('Academic storage cleanup deferred')));
    }
    if(command==='stageProjectFile') EdgeRuntime.waitUntil(cleanupProjectFiles().catch(()=>console.warn('Project storage cleanup deferred')));
    if(command==='stageDirectFile') EdgeRuntime.waitUntil(cleanupDirectFiles().catch(()=>console.warn('Direct file cleanup deferred')));
    if (['academicDelivery','projectFileDelivery','directFileDelivery'].includes(command)) return new Response(result,{headers:{...headers,
      'Content-Type':'application/octet-stream','Cache-Control':'private, no-store','X-Content-Type-Options':'nosniff'}});
    return reply(result);
  } catch (error) {
    if (error instanceof CampusError) {
      return reply({ code: error.code, message: error.message }, statuses[error.code] ?? 400);
    }
    const rawCode = error instanceof Error && 'code' in error ? error.code : undefined;
    const diagnostic = typeof rawCode === 'string' &&
        /^(?:[0-9A-Z]{5}|CONNECT_TIMEOUT|CONNECTION_CLOSED|CONNECTION_ENDED|ECONNRESET|ECONNREFUSED|ETIMEDOUT)$/.test(rawCode)
        ? rawCode : 'unclassified';
    console.error('Campus internal failure', {requestId, boundary, command, operation, diagnostic});
    const unavailable = boundary === 'auth' || ['CONNECT_TIMEOUT','CONNECTION_CLOSED','CONNECTION_ENDED','ECONNRESET','ECONNREFUSED','ETIMEDOUT','53300','57P03','08006'].includes(diagnostic);
    return reply({ code: unavailable ? 'unavailable' : 'internal', requestId,
      message: unavailable ? 'Campus services are temporarily unavailable.' : 'Could not complete this request. Please retry.' }, unavailable ? 503 : 500);
  }
});
