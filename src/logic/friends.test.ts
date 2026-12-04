import test from 'node:test';
import assert from 'node:assert/strict';
import { buildFriendGraph, describeFriendAction } from '../data/friendsRepository';

const me = 'u-me';
const profile = (id: string, name: string, extra: Record<string, unknown> = {}) => ({
  id,
  name,
  player_tag: `NERD-${id.toUpperCase()}`,
  elo: 500,
  level_id: 'terminale-d',
  ...extra,
});

test('les lignes friendships sont classées du point de vue de l’élève connecté', () => {
  const recent = new Date().toISOString();
  const rows = [
    { id: 'f1', status: 'accepted', user_id: me, friend_id: 'u-awa', user_profile: profile(me, 'Moi'), friend_profile: profile('u-awa', 'Awa', { last_seen_at: recent }) },
    { id: 'f2', status: 'accepted', user_id: 'u-ben', friend_id: me, user_profile: profile('u-ben', 'Ben'), friend_profile: profile(me, 'Moi') },
    { id: 'f3', status: 'pending', user_id: 'u-cia', friend_id: me, user_profile: profile('u-cia', 'Cia'), friend_profile: profile(me, 'Moi') },
    { id: 'f4', status: 'pending', user_id: me, friend_id: 'u-dan', user_profile: profile(me, 'Moi'), friend_profile: profile('u-dan', 'Dan') },
    { id: 'f5', status: 'blocked', blocked_by: me, user_id: 'u-eve', friend_id: me, user_profile: profile('u-eve', 'Eve'), friend_profile: profile(me, 'Moi') },
    // bloqué par l'autre : invisible pour moi
    { id: 'f6', status: 'blocked', blocked_by: 'u-fox', user_id: me, friend_id: 'u-fox', user_profile: profile(me, 'Moi'), friend_profile: profile('u-fox', 'Fox') },
    // ligne qui ne me concerne pas
    { id: 'f7', status: 'accepted', user_id: 'u-x', friend_id: 'u-y', user_profile: profile('u-x', 'X'), friend_profile: profile('u-y', 'Y') },
  ];
  const g = buildFriendGraph(rows, me);
  assert.deepEqual(g.friends.map((f) => f.name), ['Awa', 'Ben']); // en ligne d'abord
  assert.equal(g.friends[0].isOnline, true);
  assert.equal(g.friends[1].isOnline, false);
  assert.equal(g.friends[1].friendshipId, 'f2');
  assert.deepEqual(g.received.map((f) => f.id), ['u-cia']);
  assert.deepEqual(g.sent.map((f) => f.id), ['u-dan']);
  assert.deepEqual(g.blocked.map((f) => f.id), ['u-eve']);
});

test('messages de demande d’ami', () => {
  assert.match(describeFriendAction('request_sent', 'Awa').message, /Demande envoyée à Awa/);
  assert.equal(describeFriendAction('login_required', 'Awa').type, 'warning');
  assert.equal(describeFriendAction('error', 'Awa').type, 'error');
});
