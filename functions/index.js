const functions = require('firebase-functions/v1');
const admin = require('firebase-admin');
const crypto = require('crypto');

admin.initializeApp();
const db = admin.firestore();

// Subscription statuses that keep Pro. "cancelled" keeps it until ends_at (it was
// paid for); past_due keeps it while Lemon Squeezy retries the payment.
const ACTIVE_STATUSES = new Set(['on_trial', 'active', 'past_due']);

/** Whether a Lemon Squeezy subscription object grants Pro right now. */
function subscriptionGrantsPro(attributes) {
  const status = attributes.status;
  if (ACTIVE_STATUSES.has(status)) return true;
  if (status === 'cancelled' && attributes.ends_at) {
    return new Date(attributes.ends_at).getTime() > Date.now();
  }
  return false;
}

/**
 * Whether an order is the one-time lifetime purchase. Set LEMONSQUEEZY_LIFETIME_VARIANT_IDS
 * (comma-separated variant ids) to be exact; otherwise the product/variant name must
 * contain "lifetime".
 */
function isLifetimeOrder(attributes) {
  const item = attributes.first_order_item || {};
  const ids = (process.env.LEMONSQUEEZY_LIFETIME_VARIANT_IDS || '')
    .split(',').map((s) => s.trim()).filter(Boolean);
  if (ids.length > 0) return ids.includes(String(item.variant_id));
  const name = `${item.product_name || ''} ${item.variant_name || ''}`.toLowerCase();
  return name.includes('lifetime');
}

/**
 * Merges [update] into users/{uid} and recomputes is_premium from every source:
 * Lemon Squeezy subscription, Lemon Squeezy lifetime and RevenueCat (mobile).
 * Only the server writes these fields (see firestore.rules).
 */
async function applyEntitlements(uid, update, isStale = () => false) {
  const ref = db.collection('users').doc(uid);
  return db.runTransaction(async (tx) => {
    const current = (await tx.get(ref)).data() || {};
    if (isStale(current)) return current.is_premium === true;
    const merged = { ...current, ...update };
    const premium = merged.ls_subscription_active === true ||
      merged.ls_lifetime === true ||
      merged.rc_premium === true;
    tx.set(ref, {
      ...update,
      is_premium: premium,
      last_billing_sync: admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });
    return premium;
  });
}

/**
 * Lemon Squeezy doesn't guarantee delivery order, so a retried older event can
 * arrive after a newer one. It's stale when its updated_at is before the one
 * already recorded.
 */
function subscriptionEventIsStale(recordedUpdatedAt, eventUpdatedAt) {
  if (!recordedUpdatedAt || !eventUpdatedAt) return false;
  return new Date(eventUpdatedAt).getTime() < new Date(recordedUpdatedAt).getTime();
}

const RC_PROJECT_ID = 'proj562f5a11';

/**
 * Asks RevenueCat (API v2, read-only customers key) whether [uid] (the RevenueCat app
 * user id) has an active entitlement, and records it. The project's only entitlement
 * is Pro; set REVENUECAT_ENTITLEMENT_ID (entl...) to require a specific one.
 */
async function refreshRevenueCat(uid) {
  const key = process.env.REVENUECAT_SECRET_KEY;
  if (!key) throw new Error('REVENUECAT_SECRET_KEY is not configured.');
  const response = await fetch(
    `https://api.revenuecat.com/v2/projects/${RC_PROJECT_ID}/customers/` +
      `${encodeURIComponent(uid)}/active_entitlements?limit=20`,
    { headers: { Authorization: `Bearer ${key}`, Accept: 'application/json' } },
  );
  let items = [];
  if (response.status !== 404) { // 404: never used RevenueCat, so no entitlement.
    if (!response.ok) throw new Error(`RevenueCat ${response.status} for ${uid}`);
    items = (await response.json()).items || [];
  }
  const wanted = process.env.REVENUECAT_ENTITLEMENT_ID;
  const now = Date.now();
  const active = items.filter((e) =>
    (!wanted || e.entitlement_id === wanted) && (e.expires_at == null || e.expires_at > now));
  const expiresAt = active.some((e) => e.expires_at == null) ? null
    : active.reduce((max, e) => Math.max(max, e.expires_at), 0) || null;
  console.log(`RevenueCat entitlement for ${uid}: ${active.length > 0}`);
  return applyEntitlements(uid, {
    rc_premium: active.length > 0,
    rc_expires_at: expiresAt ? new Date(expiresAt).toISOString() : null,
  });
}

// The project's default compute service account doesn't exist; run as the App Engine one.
// Secrets come from Secret Manager (firebase functions:secrets:set), exposed as env vars.
const runOptions = {
  serviceAccount: 'rocis-todo@appspot.gserviceaccount.com',
  secrets: ['LEMONSQUEEZY_SECRET', 'REVENUECAT_SECRET_KEY', 'REVENUECAT_WEBHOOK_AUTH'],
};

exports.lemonSqueezyWebhook = functions.runWith(runOptions).https.onRequest(async (req, res) => {
  if (req.method !== 'POST') {
    res.status(405).send('Method Not Allowed');
    return;
  }

  const webhookSecret = process.env.LEMONSQUEEZY_SECRET;
  if (!webhookSecret) {
    console.error('LEMONSQUEEZY_SECRET is not configured.');
    res.status(500).send('Internal Server Error: Secret not configured.');
    return;
  }

  const signature = req.headers['x-signature'];
  if (!signature) {
    res.status(401).send('Unauthorized: Missing signature.');
    return;
  }
  try {
    const digest = crypto.createHmac('sha256', webhookSecret).update(req.rawBody).digest('hex');
    const a = Buffer.from(signature, 'utf-8');
    const b = Buffer.from(digest, 'utf-8');
    if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) {
      res.status(401).send('Unauthorized: Invalid signature.');
      return;
    }
  } catch (err) {
    console.error('Error verifying webhook signature:', err);
    res.status(401).send('Unauthorized: Signature verification error.');
    return;
  }

  try {
    const { meta, data } = req.body || {};
    if (!meta || !data || !data.attributes) {
      res.status(400).send('Bad Request: Invalid payload structure.');
      return;
    }
    const userId = meta.custom_data ? meta.custom_data.user_id : null;
    if (!userId) {
      res.status(200).send('OK: No user_id provided, ignoring.');
      return;
    }
    const attributes = data.attributes;

    // Subscription and lifetime state are kept separately so that one kind of
    // event (e.g. an order or a renewal invoice) never revokes the other.
    let update;
    let isStale;
    if (data.type === 'subscriptions') {
      isStale = (current) =>
        subscriptionEventIsStale(current.ls_subscription_updated_at, attributes.updated_at);
      update = {
        ls_subscription_active: subscriptionGrantsPro(attributes),
        subscription_status: attributes.status || 'unknown',
        subscription_id: String(data.id),
        subscription_ends_at: attributes.ends_at || null,
        subscription_trial_ends_at: attributes.trial_ends_at || null,
        ls_subscription_updated_at: attributes.updated_at || null,
      };
    } else if (data.type === 'orders' && isLifetimeOrder(attributes)) {
      update = { ls_lifetime: attributes.status === 'paid' };
    } else {
      // Subscription orders, invoices etc. carry no entitlement change.
      res.status(200).send('OK: Event ignored.');
      return;
    }

    const isPremium = await applyEntitlements(String(userId), update, isStale);

    console.log(`"${meta.event_name}" (${data.type}, ${attributes.status}) -> is_premium=${isPremium} for ${userId}`);
    res.status(200).send('Webhook processed successfully.');
  } catch (error) {
    console.error('Error processing Lemon Squeezy webhook:', error);
    res.status(500).send('Internal Server Error');
  }
});

/**
 * RevenueCat webhook (Authorization header must equal REVENUECAT_WEBHOOK_AUTH). The
 * payload only says which user changed; the entitlement is re-read from RevenueCat.
 */
exports.revenueCatWebhook = functions.runWith(runOptions).https.onRequest(async (req, res) => {
  const auth = process.env.REVENUECAT_WEBHOOK_AUTH;
  const given = req.headers.authorization || '';
  if (!auth || given.length !== auth.length ||
      !crypto.timingSafeEqual(Buffer.from(given), Buffer.from(auth))) {
    res.status(401).send('Unauthorized');
    return;
  }
  const event = (req.body && req.body.event) || {};
  if (event.type === 'TEST') {
    res.status(200).send('OK: test event');
    return;
  }
  const ids = new Set([event.app_user_id, event.original_app_user_id, ...(event.aliases || [])]
    .filter((id) => id && !String(id).startsWith('$RCAnonymousID')));
  try {
    for (const id of ids) {
      const premium = await refreshRevenueCat(String(id));
      console.log(`RevenueCat "${event.type}" -> is_premium=${premium} for ${id}`);
    }
    res.status(200).send('OK');
  } catch (error) {
    console.error('Error processing RevenueCat webhook:', error);
    res.status(500).send('Internal Server Error');
  }
});

/**
 * Called by the app (Authorization: Bearer <Firebase ID token>) after sign-in or a
 * purchase, so existing and just-purchased subscriptions are recorded server-side.
 */
exports.syncPremium = functions.runWith(runOptions).https.onRequest(async (req, res) => {
  res.set('Access-Control-Allow-Origin', '*');
  if (req.method === 'OPTIONS') {
    res.set('Access-Control-Allow-Headers', 'Authorization');
    res.status(204).send('');
    return;
  }
  const match = /^Bearer (.+)$/.exec(req.headers.authorization || '');
  if (!match) {
    res.status(401).send('Unauthorized');
    return;
  }
  try {
    const { uid } = await admin.auth().verifyIdToken(match[1]);
    const premium = await refreshRevenueCat(uid);
    res.status(200).json({ is_premium: premium });
  } catch (error) {
    console.error('syncPremium failed:', error);
    res.status(error.code && String(error.code).startsWith('auth/') ? 401 : 500).send('Error');
  }
});

// ---------------------------------------------------------------------------
// Invites: every user has a code; a brand-new account can claim one code
// once, and then both get a month of Pro. An inviter is rewarded for at most
// INVITE_MAX_CLAIMS friends (so at most 12 months). The reward lives in
// referral_pro_until, apart from the billing fields that applyEntitlements
// recomputes, and clients treat Pro as active until that time.
// ---------------------------------------------------------------------------

const INVITE_MAX_CLAIMS = 12;
const INVITE_REWARD_MS = 30 * 24 * 60 * 60 * 1000;
const INVITE_NEW_ACCOUNT_MS = 7 * 24 * 60 * 60 * 1000;
// No 0/O or 1/I/L, so a code read aloud or typed is hard to get wrong.
const INVITE_ALPHABET = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
const INVITE_CODE_LENGTH = 8;

function newInviteCode() {
  let code = '';
  for (let i = 0; i < INVITE_CODE_LENGTH; i++) {
    code += INVITE_ALPHABET[crypto.randomInt(INVITE_ALPHABET.length)];
  }
  return code;
}

/** A typed code in canonical form, or null when it can't be a code. */
function normalizeInviteCode(raw) {
  const code = String(raw || '').toUpperCase().replace(/[\s-]/g, '');
  if (code.length !== INVITE_CODE_LENGTH) return null;
  for (const ch of code) if (!INVITE_ALPHABET.includes(ch)) return null;
  return code;
}

/** The reward end after one more month, counted from now if it had lapsed. */
function extendReward(currentUntilMs, nowMs) {
  return Math.max(currentUntilMs || 0, nowMs) + INVITE_REWARD_MS;
}

/**
 * One key per real mailbox: lower case, "+tag" dropped, and for Gmail the
 * dots dropped and googlemail.com folded in, so aliases of one inbox match.
 */
function normalizeEmail(email) {
  const at = String(email || '').trim().toLowerCase().lastIndexOf('@');
  if (at <= 0) return null;
  const raw = String(email).trim().toLowerCase();
  let local = raw.slice(0, at).split('+')[0];
  let domain = raw.slice(at + 1);
  if (domain === 'googlemail.com') domain = 'gmail.com';
  if (domain === 'gmail.com') local = local.replace(/\./g, '');
  if (!local || !domain) return null;
  return `${local}@${domain}`;
}

function emailKey(normalizedEmail) {
  return crypto.createHash('sha256').update(normalizedEmail).digest('hex');
}

/** Why a claim is refused, or null when it is allowed. */
function inviteClaimError({
  callerUid, inviterUid, callerData, accountCreatedMs, nowMs, inviterCount,
  callerVerified, inviterVerified, callerEmail, inviterEmail, mailboxClaimed,
}) {
  if (!inviterUid) return 'invalid_code';
  if (inviterUid === callerUid) return 'self';
  if (!callerVerified || !callerEmail) return 'unverified';
  if (!inviterVerified || !inviterEmail) return 'inviter_unverified';
  if (callerEmail === inviterEmail) return 'self';
  if ((callerData && callerData.referred_by) || mailboxClaimed) return 'already_claimed';
  if (!accountCreatedMs || nowMs - accountCreatedMs > INVITE_NEW_ACCOUNT_MS) return 'not_new';
  if ((inviterCount || 0) >= INVITE_MAX_CLAIMS) return 'inviter_full';
  return null;
}

function millisOf(timestamp) {
  return timestamp && typeof timestamp.toMillis === 'function' ? timestamp.toMillis() : 0;
}

/** The caller's code, made on first use. */
async function inviteCodeFor(uid) {
  const userRef = db.collection('users').doc(uid);
  const existing = (await userRef.get()).data() || {};
  if (existing.invite_code) return existing;
  for (let attempt = 0; attempt < 5; attempt++) {
    const code = newInviteCode();
    const codeRef = db.collection('invite_codes').doc(code);
    const made = await db.runTransaction(async (tx) => {
      const [codeSnap, userSnap] = await Promise.all([tx.get(codeRef), tx.get(userRef)]);
      const user = userSnap.data() || {};
      if (user.invite_code) return user;
      if (codeSnap.exists) return null; // Taken: try another code.
      tx.set(codeRef, { uid, created_at: admin.firestore.FieldValue.serverTimestamp() });
      tx.set(userRef, { invite_code: code }, { merge: true });
      return { ...user, invite_code: code };
    });
    if (made) return made;
  }
  throw new Error('could not allocate an invite code');
}

async function claimInvite(uid, rawCode) {
  const code = normalizeInviteCode(rawCode);
  if (!code) return { error: 'invalid_code' };
  const authUser = await admin.auth().getUser(uid);
  const accountCreatedMs = Date.parse(authUser.metadata.creationTime);
  const callerEmail = normalizeEmail(authUser.email);
  const codeOwner = await db.collection('invite_codes').doc(code).get();
  const ownerUid = codeOwner.exists ? codeOwner.data().uid : null;
  let inviterAuth = null;
  if (ownerUid && ownerUid !== uid) {
    inviterAuth = await admin.auth().getUser(ownerUid).catch(() => null);
  }
  // Every mailbox is invited at most once, even after deleting the account.
  const mailboxRef = callerEmail
    ? db.collection('invite_claims').doc(emailKey(callerEmail))
    : null;
  const codeRef = db.collection('invite_codes').doc(code);
  const callerRef = db.collection('users').doc(uid);
  return db.runTransaction(async (tx) => {
    const codeSnap = await tx.get(codeRef);
    const inviterUid = codeSnap.exists ? codeSnap.data().uid : null;
    const inviterRef = inviterUid ? db.collection('users').doc(inviterUid) : null;
    const [callerSnap, inviterSnap, mailboxSnap] = await Promise.all([
      tx.get(callerRef),
      inviterRef ? tx.get(inviterRef) : Promise.resolve(null),
      mailboxRef ? tx.get(mailboxRef) : Promise.resolve(null),
    ]);
    const callerData = callerSnap.data() || {};
    const inviterData = (inviterSnap && inviterSnap.data()) || {};
    const nowMs = Date.now();
    const error = inviteClaimError({
      callerUid: uid,
      inviterUid,
      callerData,
      accountCreatedMs,
      nowMs,
      inviterCount: inviterData.invite_count,
      callerVerified: authUser.emailVerified === true,
      inviterVerified: !!inviterAuth && inviterAuth.emailVerified === true &&
        inviterAuth.uid === inviterUid,
      callerEmail,
      inviterEmail: inviterAuth ? normalizeEmail(inviterAuth.email) : null,
      mailboxClaimed: !!(mailboxSnap && mailboxSnap.exists),
    });
    if (error) return { error };
    const callerUntil = extendReward(millisOf(callerData.referral_pro_until), nowMs);
    const inviterUntil = extendReward(millisOf(inviterData.referral_pro_until), nowMs);
    const ts = admin.firestore.Timestamp.fromMillis;
    tx.set(callerRef, {
      referred_by: inviterUid,
      referred_at: admin.firestore.FieldValue.serverTimestamp(),
      referral_pro_until: ts(callerUntil),
    }, { merge: true });
    tx.set(mailboxRef, {
      inviter: inviterUid,
      claimed_at: admin.firestore.FieldValue.serverTimestamp(),
    });
    tx.set(inviterRef, {
      invite_count: (inviterData.invite_count || 0) + 1,
      referral_pro_until: ts(inviterUntil),
    }, { merge: true });
    return { referral_pro_until: new Date(callerUntil).toISOString() };
  });
}

/**
 * POST with a Firebase ID token. Body {"action":"code"} returns the caller's
 * code and how many friends joined; {"action":"claim","code":"..."} claims a
 * code (400 with {"error": reason} when refused).
 */
exports.invite = functions.runWith({ serviceAccount: runOptions.serviceAccount }).https.onRequest(async (req, res) => {
  res.set('Access-Control-Allow-Origin', '*');
  if (req.method === 'OPTIONS') {
    res.set('Access-Control-Allow-Headers', 'Authorization, Content-Type');
    res.status(204).send('');
    return;
  }
  if (req.method !== 'POST') {
    res.status(405).send('Method not allowed');
    return;
  }
  const match = /^Bearer (.+)$/.exec(req.headers.authorization || '');
  if (!match) {
    res.status(401).send('Unauthorized');
    return;
  }
  let uid;
  try {
    ({ uid } = await admin.auth().verifyIdToken(match[1]));
  } catch (_) {
    res.status(401).send('Unauthorized');
    return;
  }
  try {
    const body = req.body || {};
    if (body.action === 'code') {
      const user = await inviteCodeFor(uid);
      res.status(200).json({
        code: user.invite_code,
        invited: user.invite_count || 0,
        max: INVITE_MAX_CLAIMS,
      });
      return;
    }
    if (body.action === 'claim') {
      const result = await claimInvite(uid, body.code);
      res.status(result.error ? 400 : 200).json(result);
      return;
    }
    res.status(400).json({ error: 'bad_request' });
  } catch (error) {
    console.error('invite failed:', error);
    res.status(500).send('Error');
  }
});

module.exports._test = {
  subscriptionGrantsPro,
  isLifetimeOrder,
  subscriptionEventIsStale,
  normalizeInviteCode,
  extendReward,
  inviteClaimError,
  normalizeEmail,
  INVITE_MAX_CLAIMS,
};
