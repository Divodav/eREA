import assert from 'node:assert/strict';
import test from 'node:test';
import { activeSession, isUnauthorized } from '../src/lib/session.js';

const known = { access_token: 'a', refresh_token: 'r' };
const auth = (stored, restore) => {
  const calls = [];
  return {
    calls,
    getSession: async () => stored,
    setSession: async (tokens) => { calls.push(tokens); return restore; },
  };
};
const none = { data: { session: null }, error: null };

test('la session enregistrée est utilisée telle quelle', async () => {
  const client = auth({ data: { session: known }, error: null });
  assert.equal(await activeSession(client, null), known);
  assert.equal(client.calls.length, 0);
});

test('une session perdue par le navigateur est rétablie depuis la page', async () => {
  const fresh = { access_token: 'a2', refresh_token: 'r2' };
  const client = auth(none, { data: { session: fresh }, error: null });
  assert.equal(await activeSession(client, known), fresh);
  assert.deepEqual(client.calls, [known]);
});

test('une session révoquée ou absente demande une reconnexion', async () => {
  const refused = { data: { session: null }, error: { name: 'AuthApiError' } };
  assert.equal(await activeSession(auth(none, refused), known), null);
  assert.equal(await activeSession(auth(none), null), null);
});

test('une panne réseau ne déconnecte pas', async () => {
  const offline = { data: { session: null }, error: { name: 'AuthRetryableFetchError' } };
  await assert.rejects(activeSession(auth(none, offline), known));
  await assert.rejects(activeSession(auth(offline), known));
});

test('seul un 401 prouve que rien n’est parti', () => {
  assert.equal(isUnauthorized({ context: { status: 401 } }), true);
  assert.equal(isUnauthorized({ context: { status: 502 } }), false);
  assert.equal(isUnauthorized(new Error('réseau')), false);
});
