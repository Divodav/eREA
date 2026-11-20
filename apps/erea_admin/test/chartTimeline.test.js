import test from 'node:test';
import assert from 'node:assert/strict';
import { buildTimeline, kinshasaDateKey } from '../src/chartTimeline.js';

test('la période est complétée avec les journées sans commande', () => {
  const today = new Date('2026-11-20T10:00:00Z');
  const timeline = buildTimeline(
    [
      { day: '2026-11-19', total: 6, completed: 2 },
      { day: '2026-11-20', total: 2, completed: 2 },
    ],
    7,
    today,
  );

  assert.equal(timeline.length, 7);
  assert.deepEqual(
    timeline.map((row) => row.day),
    [
      '2026-11-14',
      '2026-11-15',
      '2026-11-16',
      '2026-11-17',
      '2026-11-18',
      '2026-11-19',
      '2026-11-20',
    ],
  );
  assert.equal(timeline[0].total, 0);
  assert.equal(timeline.at(-2).total, 6);
  assert.equal(timeline.at(-1).total, 2);
});

test('les doublons sont agrégés et les jours hors période ignorés', () => {
  const timeline = buildTimeline(
    [
      { day: '2026-11-20', total: 1, completed: 1 },
      { day: '2026-11-20', total: 2, completed: 0 },
      { day: '2026-10-01', total: 9, completed: 9 },
    ],
    3,
    new Date('2026-11-20T10:00:00Z'),
  );

  assert.equal(timeline.length, 3);
  assert.equal(timeline.at(-1).total, 3);
  assert.equal(timeline.at(-1).completed, 1);
  assert.equal(
    timeline.some((row) => row.day === '2026-10-01'),
    false,
  );
});

test('la période est bornée entre 1 et 30 jours', () => {
  const today = new Date('2026-11-20T10:00:00Z');
  assert.equal(buildTimeline([], 0, today).length, 7);
  assert.equal(buildTimeline([], 1, today).length, 1);
  assert.equal(buildTimeline([], 90, today).length, 30);
});

test('la journée suit le fuseau de Kinshasa (pas UTC)', () => {
  // 23 h 30 UTC le 20 → 00 h 30 à Kinshasa le 21.
  const lateUtc = new Date('2026-11-20T23:30:00Z');
  assert.equal(kinshasaDateKey(lateUtc), '2026-11-21');

  const timeline = buildTimeline([], 2, lateUtc);
  assert.deepEqual(
    timeline.map((row) => row.day),
    ['2026-11-20', '2026-11-21'],
  );
});

test('les valeurs non numériques sont neutralisées', () => {
  const timeline = buildTimeline(
    [
      { day: '2026-11-20', total: '3', completed: null },
      { day: 'invalide', total: 5 },
      { total: 4 },
    ],
    1,
    new Date('2026-11-20T10:00:00Z'),
  );

  assert.equal(timeline.length, 1);
  assert.equal(timeline[0].total, 3);
  assert.equal(timeline[0].completed, 0);
});
