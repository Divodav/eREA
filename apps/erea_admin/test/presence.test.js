import test from 'node:test';
import assert from 'node:assert/strict';
import { DEFAULT_PRESENCE_MS, heartbeatAge, isStale } from '../src/presence.js';

const now = Date.parse('2026-12-16T10:00:00Z');

test('la présence suit le délai du serveur (180 s par défaut)', () => {
  assert.equal(DEFAULT_PRESENCE_MS, 180000);
  assert.equal(isStale('2026-12-16T09:58:30Z', undefined, now), false); // 90 s
  assert.equal(isStale('2026-12-16T09:57:30Z', undefined, now), false); // 150 s : encore en ligne
  assert.equal(isStale('2026-12-16T09:57:00Z', undefined, now), true); // 180 s
});

test('le délai configuré dans app_settings est respecté', () => {
  assert.equal(isStale('2026-12-16T09:59:00Z', 30000, now), true);
  assert.equal(isStale('2026-12-16T09:59:00Z', 300000, now), false);
});

test('sans signal ou date illisible, le pro est considéré sans signal', () => {
  assert.equal(heartbeatAge(null, now), null);
  assert.equal(isStale(null, 180000, now), true);
  assert.equal(isStale('pas une date', 180000, now), true);
});
