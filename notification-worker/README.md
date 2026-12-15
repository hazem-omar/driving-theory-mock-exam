# Examiner notification Worker

This Cloudflare Worker checks Firestore once a minute for `examAttempts` whose
`notificationStatus` is `pending`, then sends FCM HTTP v1 notifications to the
registered Examiner devices. It marks an attempt `sent` only after FCM accepts
the message for every current token. It processes one attempt per run and pages
through Examiner tokens in batches of 20 to stay within the Workers Free
50-subrequest limit. Each Cron queries a batch of ten pending attempts, skips
currently leased attempts, and processes at most one eligible attempt. An
attempt with many registered devices can take multiple minutes to finish.

## Requirements and costs

- Firebase Cloud Messaging is used as a no-cost Firebase product.
- Firestore remains on the Spark no-cost quota. The Worker uses Firestore REST;
  this design does not require Cloud Functions or Cloud Run.
- Cloudflare Workers Free currently allows 100,000 requests per day, five Cron
  Triggers per account, and Cron schedules as frequent as every minute. This
  Worker makes 1,440 scheduled invocations/day. Each Cron invocation has only
  10 ms CPU time. RSA signing, JSON work, or cold starts may exceed that limit;
  this must be measured on the actual Cloudflare account before relying on it.
  There is no automatic move to a paid plan in this project.
- Firestore Spark's daily read quota is shared with the Flutter apps. With a
  continuously pending queue, this Worker can read up to 10 queried attempts +
  20 token documents + 1 exam document per minute (about 44,640 reads/day at
  the maximum page sizes). This leaves only about 5,360 of the 50,000 daily
  reads for app traffic, so monitor usage and consider a slower Cron cadence if
  the project approaches its quota. Actual usage is lower when the queue is
  empty or attempts have fewer device tokens.
- Force-stopping the Android app in system settings can prevent FCM delivery
  until the user opens it again. Delivery is not guaranteed in that state.

## Google Cloud setup (manual)

1. In Firebase Console, open the project `driving-theory-mock-exam` and confirm
   it remains on Spark. Do not attach a billing account.
2. In Google Cloud Console, open **IAM & Admin → Service Accounts** for this
   project and create a dedicated service account for the Worker. Do not use
   the default Firebase Admin SDK account. Create/download one JSON private key
   and keep it outside this repository.
3. In Google Cloud Console, enable **Firebase Cloud Messaging API (V1)** if it
   is not already enabled. Firestore is already used by this project. These API
   enablement and IAM steps should not require changing the Firebase plan; if
   Google presents a billing requirement, stop and do not add billing details.
4. Grant only the Worker service account:
   - `Cloud Datastore User` (`roles/datastore.user`) for Firestore REST reads and
     writes. This predefined role is broad across Firestore data; a custom role
     limited to `datastore.databases.get` and `datastore.entities.get/list/create/update/delete`
     can reduce scope if the project permits custom roles.
   - `Firebase Cloud Messaging API Admin`
     (`roles/firebasecloudmessaging.admin`) to send FCM v1 messages.
5. Keep the service-account key private. Never add it to Git, Flutter assets,
   `.env` files, or app build arguments.

## Publish Firestore Rules manually

After reviewing the root `firestore.rules`, open Firebase Console →
`driving-theory-mock-exam` → **Firestore Database → Rules**, replace the editor
contents with that file, and press **Publish**. The rule change allows candidates
to set only `notificationStatus: pending` as part of the existing terminal
attempt transaction; it adds self-owned Examiner token writes with no token
reads for clients. The Worker uses its service-account IAM permission for its
server reads and updates.

For iOS Examiner devices, upload an APNs authentication key under Firebase
**Project settings → Cloud Messaging**, and enable **Push Notifications** plus
**Background Modes → Remote notifications** for the Runner target in Xcode.

Google's documented FCM setup uses a service account and the FCM API Admin role.
The Firestore REST calls use IAM and bypass Firestore Security Rules as a trusted
server. They do not change or weaken the rules used by Flutter clients.

## Cloudflare setup and deployment (manual)

From this directory, install the development tools and type-check:

```sh
npm install
npm run check
```

Install Wrangler locally or use the `wrangler` installed by `npm install`, then
authenticate with `npx wrangler login`. Upload the JSON key as a Worker secret;
do not put it in `wrangler.toml`:

```sh
npx wrangler secret put FIREBASE_SERVICE_ACCOUNT_JSON
```

Paste the full service-account JSON when prompted. `FIREBASE_PROJECT_ID` is a
non-secret variable in `wrangler.toml`. Review the project ID, service-account
roles, and `* * * * *` cron schedule before deploying:

```sh
npx wrangler deploy
```

Deploying installs the Cron Trigger. It is intentionally not done by this
implementation. Cloudflare may take several minutes to propagate a trigger.
Use the Worker logs to inspect safe status codes; the Worker never logs tokens,
OAuth access tokens, or private keys.

## Delivery behavior and retries

The Worker conditionally claims an attempt using Firestore's `updateTime` as an
optimistic concurrency precondition. A five-minute lease allows retry after a
crash. It saves a Firestore page cursor between token batches. After FCM accepts
the message for all current tokens, the Worker writes `notificationStatus:
sent`, `notificationSentAt`, and clears its claim and cursor.
Invalid/unregistered FCM tokens are deleted from `examinerDeviceTokens`. Other
failures leave the current page pending for retry.

If no valid Examiner device tokens exist on the first page, the Worker writes
`notificationStatus: noRecipients`, timestamps the decision, and clears its
claim/cursor. This is terminal; a device registered later does not receive that
older completion.

This is at-least-once delivery: if FCM accepts a message and the Worker stops
before the Firestore sent update, a later run can send it again. The Flutter
foreground `CompletionNotifier` remains responsible for its existing in-app
dialog. The FCM foreground listener does not create a second local alert.

## Manual test plan

1. Build/run `lib/main_examiner.dart` on an Android 13+ device or emulator and
   sign in with an Examiner custom claim. Grant the notification permission.
2. Confirm one `examinerDeviceTokens` document exists for that UID, with only
   `uid`, `token`, `platform`, and `updatedAt`.
3. Deploy the Worker and confirm it runs each minute. Put the Examiner app in
   the background, then finish a candidate exam. Confirm `notificationStatus`
   changes from `pending` to `sent` and Android shows the notification.
4. Repeat with the Examiner app terminated, then tap the notification and
   confirm the app opens `/monitoring`.
5. Repeat for `submitted`, `timedOut`, and `quit`; confirm one terminal attempt
   is only sent once under the normal path.
6. Repeat with the Examiner app foregrounded; the existing in-app completion
   dialog should appear without a duplicate local/system alert.
7. Sign into a Candidate account and verify token creation is rejected by
   Firestore Rules.
8. Test Android Force Stop separately. Android may suppress delivery until the
   user opens the app; do not treat that as a guaranteed delivery scenario.
