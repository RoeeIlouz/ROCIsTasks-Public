const test = require('node:test');
const assert = require('node:assert/strict');

const { normalizeInviteCode, extendReward, inviteClaimError, normalizeEmail, INVITE_MAX_CLAIMS } =
  require('../index.js')._test;

const DAY = 24 * 60 * 60 * 1000;
const now = Date.parse('2026-12-01T12:00:00Z');
const allowed = {
  callerUid: 'new',
  inviterUid: 'friend',
  callerData: {},
  accountCreatedMs: now - DAY,
  nowMs: now,
  inviterCount: 0,
  callerVerified: true,
  inviterVerified: true,
  callerEmail: 'new@example.com',
  inviterEmail: 'friend@example.com',
  mailboxClaimed: false,
};

test('codes are read case- and dash-insensitively', () => {
  assert.equal(normalizeInviteCode(' abcd-ef23 '), 'ABCDEF23');
  assert.equal(normalizeInviteCode('ABCD EF23'), 'ABCDEF23');
});

test('codes with lookalike characters or a wrong length are rejected', () => {
  assert.equal(normalizeInviteCode('ABCDEF0O'), null);
  assert.equal(normalizeInviteCode('ABC'), null);
  assert.equal(normalizeInviteCode(null), null);
});

test('a new account may claim a friend code once', () => {
  assert.equal(inviteClaimError(allowed), null);
});

test('unknown, own, second and late claims are refused', () => {
  assert.equal(inviteClaimError({ ...allowed, inviterUid: null }), 'invalid_code');
  assert.equal(inviteClaimError({ ...allowed, inviterUid: 'new' }), 'self');
  assert.equal(
    inviteClaimError({ ...allowed, callerData: { referred_by: 'someone' } }),
    'already_claimed',
  );
  assert.equal(inviteClaimError({ ...allowed, accountCreatedMs: now - 8 * DAY }), 'not_new');
  assert.equal(inviteClaimError({ ...allowed, accountCreatedMs: NaN }), 'not_new');
});

test('an inviter is rewarded for at most 12 friends', () => {
  assert.equal(INVITE_MAX_CLAIMS, 12);
  assert.equal(inviteClaimError({ ...allowed, inviterCount: 11 }), null);
  assert.equal(inviteClaimError({ ...allowed, inviterCount: 12 }), 'inviter_full');
});

test('a reward adds a month to the remaining time, or starts from now', () => {
  assert.equal(extendReward(0, now), now + 30 * DAY);
  assert.equal(extendReward(now - DAY, now), now + 30 * DAY);
  assert.equal(extendReward(now + 10 * DAY, now), now + 40 * DAY);
});

test('both people need a verified email', () => {
  assert.equal(inviteClaimError({ ...allowed, callerVerified: false }), 'unverified');
  assert.equal(inviteClaimError({ ...allowed, callerEmail: null }), 'unverified');
  assert.equal(inviteClaimError({ ...allowed, inviterVerified: false }), 'inviter_unverified');
});

test('one mailbox cannot invite itself or be invited twice', () => {
  assert.equal(
    inviteClaimError({ ...allowed, callerEmail: 'friend@example.com' }),
    'self',
  );
  assert.equal(inviteClaimError({ ...allowed, mailboxClaimed: true }), 'already_claimed');
});

test('aliases of one mailbox share a key', () => {
  assert.equal(normalizeEmail('John.Smith+promo@Gmail.com'), 'johnsmith@gmail.com');
  assert.equal(normalizeEmail('johnsmith@googlemail.com'), 'johnsmith@gmail.com');
  assert.equal(normalizeEmail('j.smith+x@work.org'), 'j.smith@work.org');
  assert.equal(normalizeEmail(''), null);
  assert.equal(normalizeEmail('no-at-sign'), null);
});
