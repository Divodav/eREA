import test from 'node:test';
import assert from 'node:assert/strict';
import {
  MINIMUM_RECHARGE_CDF,
  formatCdf,
  normalizedPhone,
  parseAmount,
  rechargeAmountError,
} from '../src/lib/recharge.js';

test('le numéro Mobile Money est normalisé au format 243XXXXXXXXX', () => {
  assert.equal(normalizedPhone('0812345678'), '243812345678');
  assert.equal(normalizedPhone('+243 812 345 678'), '243812345678');
  assert.equal(normalizedPhone('00243812345678'), '243812345678');
  assert.equal(normalizedPhone('812345678'), '243812345678');
  assert.throws(() => normalizedPhone('12345'), /numéro Mobile Money RDC valide/);
  assert.throws(() => normalizedPhone('+33612345678'), /numéro Mobile Money RDC valide/);
});

test('le montant minimum de recharge est 15 000 CDF entiers', () => {
  assert.equal(MINIMUM_RECHARGE_CDF, 15000);
  assert.equal(rechargeAmountError(15000), '');
  assert.equal(rechargeAmountError(100000), '');
  assert.match(rechargeAmountError(14999), /15 000 CDF/);
  assert.match(rechargeAmountError(15000.5), /15 000 CDF/);
  assert.match(rechargeAmountError(Number.NaN), /15 000 CDF/);
});

test('la saisie tolère espaces et virgules', () => {
  assert.equal(parseAmount('25 000'), 25000);
  assert.equal(parseAmount('25,000'), 25000);
  assert.ok(Number.isNaN(parseAmount('')));
});

test('les montants CDF s’affichent sans décimales', () => {
  assert.match(formatCdf(25000), /^25\s?000 CDF$/);
  assert.match(formatCdf(12338.4), /^12\s?338 CDF$/);
  assert.equal(formatCdf(null), '0 CDF');
});
