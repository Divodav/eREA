import test from 'node:test';
import assert from 'node:assert/strict';
import { SERVICE_LABELS, tariffError } from '../src/tariffs.js';

test('le tarif d’une prestation est un entier en CDF dans les bornes', () => {
  assert.equal(tariffError(10000), '');
  assert.equal(tariffError(1000), '');
  assert.equal(tariffError(1000000), '');
  assert.match(tariffError(999), /entre 1 000 et 1 000 000/);
  assert.match(tariffError(1000001), /entre 1 000 et 1 000 000/);
  assert.match(tariffError(10000.5), /entier/);
  assert.match(tariffError('abc'), /entier/);
});

test('les trois prestations eREA ont un libellé', () => {
  assert.deepEqual(Object.keys(SERVICE_LABELS), ['coiffure_homme', 'nails', 'makeup']);
});
