import test from 'node:test';
import assert from 'node:assert/strict';
import { validateActionDialog } from '../src/actionValidation.js';

test('les actions sont bloquées lorsque les champs requis sont vides ou hors bornes', () => {
  const fields = [
    { key: 'amount', type: 'number', min: 1, max: 100, validate: (amount) => amount === 0 ? 'non nul' : null },
    { key: 'currency', options: ['CDF'] },
    { key: 'reference' },
  ];
  assert.deepEqual(validateActionDialog(fields, { amount: '', currency: '', reference: '  ' }, true, '  '), {
    amount: 'Saisissez une valeur numérique.',
    currency: 'Sélectionnez une valeur.',
    reference: 'Ce champ est obligatoire.',
    reason: 'La justification doit contenir au moins 3 caractères.',
  });
  assert.deepEqual(validateActionDialog(fields, { amount: 101, currency: 'CDF', reference: 'ticket' }, true, 'vérification'), {
    amount: 'Maximum 100.',
  });
});

test('les options structurées et montants valides passent; une justification désactivée reste facultative', () => {
  const fields = [
    { key: 'decision', options: [{ value: 'resolve', label: 'Résoudre' }] },
    { key: 'amount', type: 'number', min: 0 },
  ];
  assert.deepEqual(
    validateActionDialog(fields, { decision: 'resolve', amount: '42.5' }, false, ''),
    {}
  );
  assert.deepEqual(
    validateActionDialog([{ key: 'amount', type: 'number', validate: (amount) => amount === 0 ? 'non nul' : null }], { amount: 0 }, false, ''),
    { amount: 'non nul' }
  );
  assert.deepEqual(
    validateActionDialog([{ key: 'amount', type: 'number', validate: (amount) => amount === 0 ? 'non nul' : null }], { amount: 42 }, false, ''),
    {}
  );
});
