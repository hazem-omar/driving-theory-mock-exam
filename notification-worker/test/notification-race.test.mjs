import test from 'node:test';
import assert from 'node:assert/strict';
import { loadFinalScore, processPending, releaseClaim } from '../src/index.ts';

const originalFetch = globalThis.fetch;
test.afterEach(() => { globalThis.fetch = originalFetch; });

test('reads a valid saved score', async () => {
  globalThis.fetch = async () => Response.json({ fields: { score: { integerValue: '8' } } });
  assert.equal(await loadFinalScore('project', 'token', 'attempt'), 8);
});

test('preserves a valid zero score', async () => {
  globalThis.fetch = async () => Response.json({ fields: { score: { integerValue: '0' } } });
  assert.equal(await loadFinalScore('project', 'token', 'attempt'), 0);
});

test('returns null only when the result document is missing', async () => {
  globalThis.fetch = async () => new Response(null, { status: 404 });
  assert.equal(await loadFinalScore('project', 'token', 'attempt'), null);
  globalThis.fetch = async () => new Response(null, { status: 500 });
  await assert.rejects(loadFinalScore('project', 'token', 'attempt'), /500/);
});

test('releases only its claimed document version and leaves pending status untouched', async () => {
  let request;
  globalThis.fetch = async (url, options) => {
    request = { url: new URL(url), options };
    return new Response(null, { status: 200 });
  };
  await releaseClaim('project', 'token', 'projects/p/databases/(default)/documents/examAttempts/id', 'claim-version');
  assert.equal(request.url.searchParams.get('currentDocument.updateTime'), 'claim-version');
  assert.deepEqual([...request.url.searchParams.getAll('updateMask.fieldPaths')], ['notificationClaimedAt']);
  assert.deepEqual(JSON.parse(request.options.body), { fields: { notificationClaimedAt: { nullValue: null } } });
});

test('a conflicting claim release fails without overwriting a newer claim', async () => {
  globalThis.fetch = async () => new Response(null, { status: 412 });
  await assert.rejects(releaseClaim('project', 'token', 'projects/p/databases/(default)/documents/examAttempts/id', 'old-version'), /claim release 412/);
});

test('missing result releases claim and sends no FCM request', async () => {
  const attempt = {
    name: 'projects/p/databases/(default)/documents/examAttempts/exam_candidate',
    updateTime: 'attempt-version',
    fields: {
      examId: { stringValue: 'exam' }, candidateId: { stringValue: 'candidate' },
      status: { stringValue: 'submitted' }, elapsedSeconds: { integerValue: '75' },
      notificationStatus: { stringValue: 'pending' },
    },
  };
  const calls = [];
  globalThis.fetch = async (input, options = {}) => {
    const url = new URL(input);
    calls.push({ url, options });
    if (url.hostname === 'oauth2.googleapis.com') return Response.json({ access_token: 'access-token', expires_in: 3600 });
    if (url.pathname.endsWith(':runQuery')) return Response.json([{ document: attempt }]);
    if (url.pathname.endsWith('/documents/examAttempts/exam_candidate') && options.method === 'PATCH') {
      if (url.searchParams.has('currentDocument.updateTime')) {
        return Response.json({ ...attempt, updateTime: 'claimed-version' });
      }
      return new Response(null, { status: 200 });
    }
    if (url.pathname.endsWith('/examinerDeviceTokens')) {
      return Response.json({ documents: [{ name: 'token-doc', updateTime: 'token-version', fields: { token: { stringValue: 'device-token' } } }] });
    }
    if (url.pathname.endsWith('/documents/exams/exam')) return new Response(null, { status: 404 });
    if (url.pathname.endsWith('/documents/examResults/exam_candidate')) return new Response(null, { status: 404 });
    if (url.hostname === 'fcm.googleapis.com') throw new Error('FCM request must not be sent');
    throw new Error(`Unexpected request ${url}`);
  };
  const originalImportKey = crypto.subtle.importKey;
  const originalSign = crypto.subtle.sign;
  crypto.subtle.importKey = async () => ({});
  crypto.subtle.sign = async () => new Uint8Array([1]).buffer;
  try {
    await processPending({
      FIREBASE_PROJECT_ID: 'p',
      FIREBASE_SERVICE_ACCOUNT_JSON: JSON.stringify({ client_email: 'worker@example.com', private_key: 'unused' }),
    });
  } finally {
    crypto.subtle.importKey = originalImportKey;
    crypto.subtle.sign = originalSign;
  }
  const release = calls.find(({ url }) => url.pathname.endsWith('/documents/examAttempts/exam_candidate') && url.searchParams.get('currentDocument.updateTime') === 'claimed-version' && JSON.parse(calls.find(call => call.url === url)?.options?.body ?? '{}').fields?.notificationClaimedAt?.nullValue === null);
  assert.ok(release, 'claim release uses the updateTime returned by claim');
  assert.equal(calls.some(({ url }) => url.hostname === 'fcm.googleapis.com'), false);
  assert.deepEqual(JSON.parse(release.options.body), { fields: { notificationClaimedAt: { nullValue: null } } });
});
