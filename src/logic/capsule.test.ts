import test from 'node:test';
import assert from 'node:assert/strict';
import { rollCapsuleReward } from '../data/progressRepository';
import { goalAtRisk } from './streakGoal';

test('capsule : les paliers suivent le tirage du serveur', () => {
  assert.deepEqual(rollCapsuleReward(0.01), { xp: 300, rarity: 'legendary' });
  assert.deepEqual(rollCapsuleReward(0.1), { xp: 150, rarity: 'rare' });
  assert.deepEqual(rollCapsuleReward(0.3), { xp: 80, rarity: 'uncommon' });
  assert.deepEqual(rollCapsuleReward(0.9), { xp: 50, rarity: 'common' });
});

test('objectif de série : en danger seulement si les jours restants ne suffisent plus', () => {
  assert.equal(goalAtRisk(5, 5, false), false);
  assert.equal(goalAtRisk(5, 2, true), false);
  assert.equal(goalAtRisk(7, 0, false), true);
});
