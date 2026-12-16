interface Env {
  FIREBASE_PROJECT_ID: string;
  FIREBASE_SERVICE_ACCOUNT_JSON: string;
}

interface ServiceAccount {
  client_email: string;
  private_key: string;
  token_uri?: string;
}

interface FirestoreDocument {
  name: string;
  updateTime: string;
  fields: Record<string, FirestoreValue>;
}

interface FirestoreValue {
  stringValue?: string;
  integerValue?: string;
  timestampValue?: string;
  nullValue?: null;
  mapValue?: { fields: Record<string, FirestoreValue> };
}

interface FirestoreQueryRow {
  document?: FirestoreDocument;
}

const API_ROOT = 'https://firestore.googleapis.com/v1/projects';
const FCM_SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';
const DATASTORE_SCOPE = 'https://www.googleapis.com/auth/datastore';
const CLAIM_LEASE_MS = 5 * 60 * 1000;
const MAX_ATTEMPTS_PER_RUN = 10;
// One notification is processed per cron run so its Firestore claim, exam
// lookup, FCM sends, and final update stay within the 50 subrequest ceiling.
const TOKENS_PER_PAGE = 20;
let cachedAccessToken: { token: string; expiresAt: number } | undefined;

export default {
  async scheduled(_controller: ScheduledController, env: Env): Promise<void> {
    try {
      await processPending(env);
    } catch (error) {
      // Error messages can contain URLs or resource names. Never log headers,
      // service-account JSON, or FCM registration tokens.
      console.error('Notification run failed:', safeErrorCode(error));
    }
  },
  async fetch(): Promise<Response> {
    return new Response('Not found', { status: 404 });
  },
};

export async function processPending(env: Env): Promise<void> {
  const account = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT_JSON) as ServiceAccount;
  const accessToken = await googleAccessToken(account);
  const documents = await pendingAttempts(env.FIREBASE_PROJECT_ID, accessToken);
  if (!documents.length) return;

  for (const document of documents.slice(0, MAX_ATTEMPTS_PER_RUN)) {
    const attempt = attemptFields(document);
    if (!attempt || !['submitted', 'timedOut', 'quit'].includes(attempt.status)) {
      continue;
    }
    if (Date.now() - Date.parse(attempt.notificationClaimedAt ?? '') < CLAIM_LEASE_MS) {
      continue;
    }
    const attemptPath = document.name;
    const claimed = await claimAttempt(env.FIREBASE_PROJECT_ID, accessToken, document);
    if (!claimed) continue;

    const tokenPage = await examinerTokens(
      env.FIREBASE_PROJECT_ID,
      accessToken,
      attempt.notificationPageToken,
    );
    if (!tokenPage.documents.length) {
      if (tokenPage.nextPageToken) {
        await saveProgress(
          env.FIREBASE_PROJECT_ID,
          accessToken,
          attemptPath,
          claimed,
          tokenPage.nextPageToken,
        );
      } else if (attempt.notificationPageToken) {
        // Earlier pages were already accepted; there are no remaining
        // recipients on the final page.
        await markSent(env.FIREBASE_PROJECT_ID, accessToken, attemptPath, claimed);
      } else {
        await markNoRecipients(
          env.FIREBASE_PROJECT_ID,
          accessToken,
          attemptPath,
          claimed,
        );
      }
      break;
    }

    let hasTransientFailure = false;
    const examTitle = await loadExamTitle(
      env.FIREBASE_PROJECT_ID,
      accessToken,
      attempt.examId,
    );
    const candidateLabel = attempt.candidateName || attempt.candidateId;
    const attemptId = document.name.split('/').at(-1) ?? '';
    const score = await loadFinalScore(env.FIREBASE_PROJECT_ID, accessToken, attemptId);
    if (score === null) {
      await releaseClaim(env.FIREBASE_PROJECT_ID, accessToken, attemptPath, claimed);
      break;
    }
    const body = `Candidate: ${candidateLabel} | Final Score: ${score} | Time Taken: ${formatElapsedSeconds(attempt.elapsedSeconds)}`;

    for (const tokenDocument of tokenPage.documents) {
      const token = stringField(tokenDocument, 'token');
      if (!token) continue;
      const response = await sendToFcm(
        env.FIREBASE_PROJECT_ID,
        accessToken,
        token,
        {
          title: 'Exam Completed',
          body,
          attemptId,
          candidateId: attempt.candidateId,
          examId: attempt.examId,
          status: attempt.status,
          finalScore: String(score),
          elapsedSeconds: attempt.elapsedSeconds === null ? '' : String(attempt.elapsedSeconds),
        },
      );
      if (response.ok) continue;
      if (await isUnregisteredToken(response)) {
        const deleted = await deleteToken(
          env.FIREBASE_PROJECT_ID,
          accessToken,
          tokenDocument,
        );
        if (!deleted) hasTransientFailure = true;
      } else {
        hasTransientFailure = true;
      }
    }

    if (hasTransientFailure) {
      // Keep the current cursor so failed devices are retried. Devices already
      // accepted in this page may receive a duplicate on retry (at-least-once).
      await saveProgress(
        env.FIREBASE_PROJECT_ID,
        accessToken,
        attemptPath,
        claimed,
        attempt.notificationPageToken,
      );
    } else if (tokenPage.nextPageToken) {
      await saveProgress(
        env.FIREBASE_PROJECT_ID,
        accessToken,
        attemptPath,
        claimed,
        tokenPage.nextPageToken,
      );
    } else {
      await markSent(env.FIREBASE_PROJECT_ID, accessToken, attemptPath, claimed);
    }
    // Process at most one eligible attempt; skipped claims do not starve the
    // rest of the fetched batch.
    break;
  }
}

function attemptFields(document: FirestoreDocument): {
  examId: string;
  candidateId: string;
  status: string;
  candidateName: string;
  elapsedSeconds: number | null;
  notificationClaimedAt?: string;
  notificationPageToken?: string;
} | null {
  const examId = stringField(document, 'examId');
  const candidateId = stringField(document, 'candidateId');
  const status = stringField(document, 'status');
  if (!examId || !candidateId || !status) return null;
  return {
    examId,
    candidateId,
    status,
    candidateName: stringField(document, 'candidateName') || '',
    elapsedSeconds: integerField(document, 'elapsedSeconds'),
    notificationClaimedAt: timestampField(document, 'notificationClaimedAt'),
    notificationPageToken: stringField(document, 'notificationPageToken') || undefined,
  };
}

export async function loadFinalScore(projectId: string, accessToken: string, attemptId: string): Promise<number | null> {
  const response = await fetch(`${API_ROOT}/${projectId}/databases/(default)/documents/examResults/${attemptId}`, { headers: bearerHeaders(accessToken) });
  if (response.status === 404) return null;
  if (!response.ok) throw new Error(`Firestore result query ${response.status}`);
  const result = await response.json() as FirestoreDocument;
  const score = integerField(result, 'score');
  if (score === null) throw new Error('Firestore result score missing');
  return score;
}

export async function releaseClaim(projectId: string, accessToken: string, documentName: string, claimedUpdateTime: string): Promise<void> {
  const path = documentName.split('/documents/')[1];
  const url = new URL(`${API_ROOT}/${projectId}/databases/(default)/documents/${path}`);
  url.searchParams.append('updateMask.fieldPaths', 'notificationClaimedAt');
  url.searchParams.set('currentDocument.updateTime', claimedUpdateTime);
  const response = await fetch(url, {
    method: 'PATCH',
    headers: bearerHeaders(accessToken),
    body: JSON.stringify({ fields: { notificationClaimedAt: { nullValue: null } } }),
  });
  if (!response.ok) throw new Error(`Firestore claim release ${response.status}`);
}

function integerField(document: FirestoreDocument, name: string): number | null {
  const value = document.fields[name]?.integerValue;
  if (value === undefined) return null;
  const parsed = Number(value);
  return Number.isSafeInteger(parsed) ? parsed : null;
}

function formatElapsedSeconds(value: number | null): string {
  if (value === null || value < 0) return 'Unavailable';
  const minutes = Math.floor(value / 60);
  const seconds = value % 60;
  return minutes > 0 ? `${minutes} min ${seconds} sec` : `${seconds} sec`;
}

async function pendingAttempts(
  projectId: string,
  accessToken: string,
): Promise<FirestoreDocument[]> {
  const response = await fetch(`${API_ROOT}/${projectId}/databases/(default)/documents:runQuery`, {
    method: 'POST',
    headers: bearerHeaders(accessToken),
    body: JSON.stringify({
      structuredQuery: {
        from: [{ collectionId: 'examAttempts' }],
        where: {
          fieldFilter: {
            field: { fieldPath: 'notificationStatus' },
            op: 'EQUAL',
            value: { stringValue: 'pending' },
          },
        },
        limit: MAX_ATTEMPTS_PER_RUN,
      },
    }),
  });
  if (!response.ok) throw new Error(`Firestore pending query ${response.status}`);
  const rows = (await response.json()) as FirestoreQueryRow[];
  return rows.flatMap((row) => (row.document ? [row.document] : []));
}

async function examinerTokens(
  projectId: string,
  accessToken: string,
  pageToken?: string,
): Promise<{ documents: FirestoreDocument[]; nextPageToken?: string }> {
  const url = new URL(`${API_ROOT}/${projectId}/databases/(default)/documents/examinerDeviceTokens`);
  url.searchParams.set('pageSize', String(TOKENS_PER_PAGE));
  if (pageToken) url.searchParams.set('pageToken', pageToken);
  const response = await fetch(url, { headers: bearerHeaders(accessToken) });
  if (!response.ok) throw new Error(`Firestore token query ${response.status}`);
  const page = (await response.json()) as {
    documents?: FirestoreDocument[];
    nextPageToken?: string;
  };
  return {
    documents: (page.documents ?? []).filter((document) => stringField(document, 'token')),
    nextPageToken: page.nextPageToken,
  };
}

async function claimAttempt(
  projectId: string,
  accessToken: string,
  document: FirestoreDocument,
): Promise<string | null> {
  const url = new URL(`${API_ROOT}/${projectId}/databases/(default)/documents/${document.name.split('/documents/')[1]}`);
  url.searchParams.set('updateMask.fieldPaths', 'notificationClaimedAt');
  url.searchParams.set('currentDocument.updateTime', document.updateTime);
  const response = await fetch(url, {
    method: 'PATCH',
    headers: bearerHeaders(accessToken),
    body: JSON.stringify({
      fields: { notificationClaimedAt: { timestampValue: new Date().toISOString() } },
    }),
  });
  if (await isPreconditionConflict(response)) return null;
  if (!response.ok) throw new Error(`Firestore claim ${response.status}`);
  const claimed = (await response.json()) as FirestoreDocument;
  return claimed.updateTime;
}

async function loadExamTitle(
  projectId: string,
  accessToken: string,
  examId: string,
): Promise<string> {
  const response = await fetch(`${API_ROOT}/${projectId}/databases/(default)/documents/exams/${encodeURIComponent(examId)}`, {
    headers: bearerHeaders(accessToken),
  });
  if (!response.ok) return `Exam ${examId}`;
  const document = (await response.json()) as FirestoreDocument;
  return stringField(document, 'title') || `Exam ${examId}`;
}

async function sendToFcm(
  projectId: string,
  accessToken: string,
  token: string,
  data: Record<string, string>,
): Promise<Response> {
  return fetch(`https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`, {
    method: 'POST',
    headers: bearerHeaders(accessToken),
    body: JSON.stringify({
      message: {
        token,
        notification: { title: data.title, body: data.body },
        data: {
          attemptId: data.attemptId,
          destination: 'monitoring',
          examId: data.examId,
          candidateId: data.candidateId,
          status: data.status,
          finalScore: data.finalScore,
          elapsedSeconds: data.elapsedSeconds,
        },
        android: {
          priority: 'high',
          notification: { channel_id: 'exam_completions' },
        },
      },
    }),
  });
}

async function isUnregisteredToken(response: Response): Promise<boolean> {
  try {
    const body = (await response.clone().json()) as {
      error?: { details?: Array<{ errorCode?: string }> };
    };
    return body.error?.details?.some((detail) => detail.errorCode === 'UNREGISTERED') ?? false;
  } catch {
    return false;
  }
}

async function deleteToken(
  projectId: string,
  accessToken: string,
  document: FirestoreDocument,
): Promise<boolean> {
  const path = document.name.split('/documents/')[1];
  const url = new URL(`${API_ROOT}/${projectId}/databases/(default)/documents/${path}`);
  url.searchParams.set('currentDocument.updateTime', document.updateTime);
  const response = await fetch(url, {
    method: 'DELETE',
    headers: bearerHeaders(accessToken),
  });
  if (response.status === 404) return true;
  if (await isPreconditionConflict(response)) return false;
  if (!response.ok) {
    throw new Error(`Firestore token cleanup ${response.status}`);
  }
  return true;
}

async function markSent(
  projectId: string,
  accessToken: string,
  documentName: string,
  claimedUpdateTime: string,
): Promise<void> {
  const path = documentName.split('/documents/')[1];
  const url = new URL(`${API_ROOT}/${projectId}/databases/(default)/documents/${path}`);
  url.searchParams.append('updateMask.fieldPaths', 'notificationStatus');
  url.searchParams.append('updateMask.fieldPaths', 'notificationSentAt');
  url.searchParams.append('updateMask.fieldPaths', 'notificationClaimedAt');
  url.searchParams.append('updateMask.fieldPaths', 'notificationPageToken');
  url.searchParams.set('currentDocument.updateTime', claimedUpdateTime);
  const response = await fetch(url, {
    method: 'PATCH',
    headers: bearerHeaders(accessToken),
    body: JSON.stringify({
      fields: {
        notificationStatus: { stringValue: 'sent' },
        notificationSentAt: { timestampValue: new Date().toISOString() },
        notificationClaimedAt: { nullValue: null },
        notificationPageToken: { nullValue: null },
      },
    }),
  });
  if (!response.ok) throw new Error(`Firestore sent update ${response.status}`);
}

async function saveProgress(
  projectId: string,
  accessToken: string,
  documentName: string,
  claimedUpdateTime: string,
  nextPageToken: string | undefined,
): Promise<void> {
  const path = documentName.split('/documents/')[1];
  const url = new URL(`${API_ROOT}/${projectId}/databases/(default)/documents/${path}`);
  url.searchParams.append('updateMask.fieldPaths', 'notificationPageToken');
  url.searchParams.append('updateMask.fieldPaths', 'notificationClaimedAt');
  url.searchParams.set('currentDocument.updateTime', claimedUpdateTime);
  const response = await fetch(url, {
    method: 'PATCH',
    headers: bearerHeaders(accessToken),
    body: JSON.stringify({
      fields: {
        notificationPageToken: nextPageToken
          ? { stringValue: nextPageToken }
          : { nullValue: null },
        notificationClaimedAt: { nullValue: null },
      },
    }),
  });
  if (!response.ok) throw new Error(`Firestore progress update ${response.status}`);
}

async function markNoRecipients(
  projectId: string,
  accessToken: string,
  documentName: string,
  claimedUpdateTime: string,
): Promise<void> {
  const path = documentName.split('/documents/')[1];
  const url = new URL(`${API_ROOT}/${projectId}/databases/(default)/documents/${path}`);
  url.searchParams.append('updateMask.fieldPaths', 'notificationStatus');
  url.searchParams.append('updateMask.fieldPaths', 'notificationCompletedAt');
  url.searchParams.append('updateMask.fieldPaths', 'notificationClaimedAt');
  url.searchParams.append('updateMask.fieldPaths', 'notificationPageToken');
  url.searchParams.set('currentDocument.updateTime', claimedUpdateTime);
  const response = await fetch(url, {
    method: 'PATCH',
    headers: bearerHeaders(accessToken),
    body: JSON.stringify({
      fields: {
        notificationStatus: { stringValue: 'noRecipients' },
        notificationCompletedAt: { timestampValue: new Date().toISOString() },
        notificationClaimedAt: { nullValue: null },
        notificationPageToken: { nullValue: null },
      },
    }),
  });
  if (!response.ok) throw new Error(`Firestore no-recipients update ${response.status}`);
}

async function isPreconditionConflict(response: Response): Promise<boolean> {
  if (response.status === 409 || response.status === 412) return true;
  if (response.status !== 400) return false;
  try {
    const body = (await response.clone().json()) as {
      error?: { status?: string };
    };
    return body.error?.status === 'FAILED_PRECONDITION' ||
      body.error?.status === 'ABORTED';
  } catch {
    return false;
  }
}

async function googleAccessToken(account: ServiceAccount): Promise<string> {
  if (cachedAccessToken && cachedAccessToken.expiresAt > Date.now() + 60_000) {
    return cachedAccessToken.token;
  }
  const now = Math.floor(Date.now() / 1000);
  const header = base64Url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claim = base64Url(JSON.stringify({
    iss: account.client_email,
    scope: `${DATASTORE_SCOPE} ${FCM_SCOPE}`,
    aud: account.token_uri || 'https://oauth2.googleapis.com/token',
    iat: now,
    exp: now + 3600,
  }));
  const unsigned = `${header}.${claim}`;
  const key = await crypto.subtle.importKey(
    'pkcs8',
    pemBytes(account.private_key),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const signature = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    key,
    new TextEncoder().encode(unsigned),
  );
  const assertion = `${unsigned}.${base64UrlBytes(new Uint8Array(signature))}`;
  const response = await fetch(account.token_uri || 'https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion,
    }),
  });
  if (!response.ok) throw new Error(`Google OAuth ${response.status}`);
  const result = (await response.json()) as { access_token: string; expires_in: number };
  cachedAccessToken = {
    token: result.access_token,
    expiresAt: Date.now() + result.expires_in * 1000,
  };
  return result.access_token;
}

function bearerHeaders(token: string): HeadersInit {
  return { authorization: `Bearer ${token}`, 'content-type': 'application/json' };
}

function stringField(document: FirestoreDocument, name: string): string {
  return document.fields[name]?.stringValue ?? '';
}

function timestampField(document: FirestoreDocument, name: string): string | undefined {
  return document.fields[name]?.timestampValue;
}

function pemBytes(pem: string): Uint8Array {
  const base64 = pem.replace(/-----BEGIN PRIVATE KEY-----|-----END PRIVATE KEY-----|\s/g, '');
  return Uint8Array.from(atob(base64), (char) => char.charCodeAt(0));
}

function base64Url(value: string): string {
  return base64UrlBytes(new TextEncoder().encode(value));
}

function base64UrlBytes(value: Uint8Array): string {
  let binary = '';
  for (const byte of value) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/=/g, '').replace(/\+/g, '-').replace(/\//g, '_');
}

function safeErrorCode(error: unknown): string {
  if (error instanceof Error) {
    const safeMessage = /^(Firestore (pending query|token query|claim|token cleanup|sent update|progress update|no-recipients update)|Google OAuth) \d{3}$/.exec(error.message);
    return safeMessage?.[0] ?? error.name;
  }
  return 'UnknownError';
}
