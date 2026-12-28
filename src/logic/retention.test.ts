import test from 'node:test';
import assert from 'node:assert/strict';
import {
  countStreak,
  daysPlayedThisWeek,
  emptyRetention,
  mergeServerHistory,
  recordPlayedGame,
  restoreRetention,
  rolloverRetention,
  shiftDay,
} from './retention';

const play = (days: string[], from = emptyRetention(days[0])) => days.reduce((s, d) => recordPlayedGame(s, d), from);

test('le lendemain, les duels et la capsule repartent à zéro', () => {
  const evening = { ...play(['2026-12-28', '2026-12-28', '2026-12-28']), chestClaimedToday: true };
  assert.equal(evening.duelsToday, 3);
  const morning = rolloverRetention(evening, '2026-12-29');
  assert.equal(morning.duelsToday, 0);
  assert.equal(morning.chestClaimedToday, false);
  assert.equal(morning.streakDays, 1);
  assert.equal(rolloverRetention(morning, '2026-12-29'), morning, 'même jour : rien ne change');
});

test('la série compte les jours qui se suivent, une seule fois par jour', () => {
  assert.equal(play(['2026-12-30', '2026-12-30', '2026-12-31', '2027-01-01']).streakDays, 3);
  assert.equal(play(['2026-12-28', '2026-12-31']).streakDays, 1);
  assert.equal(shiftDay('2027-01-01', -1), '2026-12-31');
});

test('un gel couvre un jour raté, une seule fois', () => {
  const withFreeze = { ...play(['2026-12-27', '2026-12-28']), streakFreezeAvailable: true };
  const back = rolloverRetention(withFreeze, '2026-12-30');
  assert.equal(back.streakDays, 2);
  assert.equal(back.streakFreezeAvailable, false);
  assert.equal(recordPlayedGame(back, '2026-12-30').streakDays, 3);

  const tooLong = rolloverRetention(withFreeze, '2026-12-31');
  assert.equal(tooLong.streakDays, 0);
  assert.equal(tooLong.streakFreezeAvailable, true, 'un gel inutile n’est pas gaspillé');
  assert.equal(rolloverRetention(play(['2026-12-28']), '2026-12-30').streakDays, 0);
});

test('un téléphone à la mauvaise date ne bloque pas la journée', () => {
  const future = play(['2027-03-01', '2027-03-01', '2027-03-01']);
  assert.equal(rolloverRetention(future, '2026-12-28').duelsToday, 0);
});

test('l’ancien état sans date est repris grâce aux derniers duels', () => {
  const at = (iso: string) => `duel-${new Date(iso).getTime()}-ab12`;
  const old = { streakDays: 1, duelsToday: 9, chestClaimedToday: true, streakFreezeAvailable: true };
  const s = restoreRetention(old, [at('2026-12-28T09:00:00'), at('2026-12-27T18:00:00'), 'd1'], '2026-12-28');
  assert.deepEqual([s.duelsToday, s.chestClaimedToday, s.streakDays, s.streakFreezeAvailable], [1, false, 2, true]);
  assert.deepEqual(restoreRetention(null, [], '2026-12-28'), emptyRetention('2026-12-28'));
  assert.equal(restoreRetention({ dateKey: 'n’importe quoi', playedDays: 4 }, [], '2026-12-28').duelsToday, 0);
});

test('l’historique du compte complète la série sur un nouveau téléphone', () => {
  const s = mergeServerHistory(
    emptyRetention('2026-12-28'),
    { playedAt: ['2026-12-28T08:00:00', '2026-12-28T09:00:00', '2026-12-27T10:00:00', 'oups'], lastChestDay: '2026-12-27' },
    '2026-12-28'
  );
  assert.deepEqual([s.duelsToday, s.streakDays, s.chestClaimedToday], [2, 2, false]);
  const again = mergeServerHistory(s, { playedAt: ['2026-12-28T08:00:00'], lastChestDay: '2026-12-28' }, '2026-12-28');
  assert.deepEqual([again.duelsToday, again.chestClaimedToday], [2, true], 'jamais moins que le téléphone');
});

test('la semaine compte tous les jours joués depuis lundi, même séparés', () => {
  // Le 28 décembre 2026 est un lundi.
  const days = ['2026-12-27', '2026-12-28', '2026-12-30', '2027-01-01'];
  assert.equal(daysPlayedThisWeek(days, '2027-01-01'), 3);
  assert.equal(daysPlayedThisWeek(days, '2026-12-27'), 1);
  assert.equal(countStreak([], [], '2026-12-28'), 0);
});
