import assert from 'node:assert/strict';
import test from 'node:test';

import {
  accountError, clearSignupFlag, completion, defaultHours, documentsPayload, friendlyError,
  isAuthReturn, profileError, readSignupFlag, resumeStep, salonError, salonPayload,
  servicesPayload, whatsappNumber, writeSignupFlag,
} from '../src/lib/inscription.js';

function memoryStorage() {
  const values = new Map();
  return {
    getItem: (key) => values.get(key) ?? null,
    setItem: (key, value) => values.set(key, value),
    removeItem: (key) => values.delete(key),
  };
}

test('numéro WhatsApp ramené au format du profil', () => {
  for (const input of ['0812345678', '812345678', '+243 812 345 678', '00243812345678', '243812345678']) {
    assert.equal(whatsappNumber(input), '+243812345678');
  }
  for (const input of ['', '08123', '+33612345678', null]) assert.equal(whatsappNumber(input), null);
});

test('création de compte : majorité et conditions obligatoires', () => {
  const valid = { email: 'pro@exemple.cd', password: '12345678', accepted: true, creating: true };
  assert.equal(accountError(valid), '');
  assert.match(accountError({ ...valid, accepted: false }), /conditions/);
  assert.equal(accountError({ ...valid, accepted: false, creating: false }), '');
  assert.match(accountError({ ...valid, email: 'pro@' }), /email/);
  assert.match(accountError({ ...valid, password: '1234567' }), /8 caractères/);
});

test('profil : photo, nom et numéro requis', () => {
  const valid = { name: 'Grâce Mbuyi', phone: '0812345678', hasPhoto: true };
  assert.equal(profileError(valid), '');
  assert.match(profileError({ ...valid, hasPhoto: false }), /photo/);
  assert.match(profileError({ ...valid, name: ' G ' }), /nom/);
  assert.match(profileError({ ...valid, name: 'a'.repeat(121) }), /nom/);
  assert.match(profileError({ ...valid, phone: '123' }), /WhatsApp/);
});

test('services : seuls ceux d’eREA partent, sans prix', () => {
  assert.deepEqual(servicesPayload(['makeup', 'coiffure_femme', 'coiffure_homme']), [
    { service_type: 'coiffure_homme', currency: 'CDF' },
    { service_type: 'makeup', currency: 'CDF' },
  ]);
});

test('salon : position et horaires contrôlés', () => {
  const valid = { name: 'Salon Grâce', address: 'Av. Kasa-Vubu 12, Bandalungwa', lat: -4.33, lng: 15.28, hours: defaultHours() };
  assert.equal(salonError(valid), '');
  assert.match(salonError({ ...valid, lat: null }), /position/);
  assert.match(salonError({ ...valid, hours: { Lun: { open: true, start: '18:00', end: '09:00' } } }), /horaires/);
  assert.match(salonError({ ...valid, hours: { Lun: { open: false } } }), /jour/);
  const payload = salonPayload({ ...valid, share: true, accuracy: 12, is_active: true });
  assert.deepEqual(Object.keys(payload).sort(), ['address', 'hours', 'lat', 'lng', 'name', 'photos', 'share_opening']);
  assert.equal(payload.share_opening, true);
});

test('reprise à la première étape incomplète', () => {
  const profile = { avatar_path: 'a', phone_number: '+243812345678', full_name: 'Grâce' };
  const documents = { front: 'f', back: 'b', selfie: 's' };
  assert.equal(resumeStep(completion({})), 'profil');
  assert.equal(resumeStep(completion({ profile })), 'services');
  assert.equal(resumeStep(completion({ profile, services: ['nails'] })), 'salon');
  assert.equal(resumeStep(completion({ profile, services: ['nails'], salon: { is_active: true } })), 'identite');
  assert.equal(resumeStep(completion({ profile, services: ['nails'], documents })), 'envoi');
  assert.deepEqual(documentsPayload(documents).map((item) => item.kind), ['front', 'back', 'selfie']);
});

test('retour de Google : drapeau récent et résultat de connexion exigés', () => {
  const storage = memoryStorage();
  assert.equal(readSignupFlag(storage, 1000), false);
  writeSignupFlag(storage, 1000);
  assert.equal(readSignupFlag(storage, 2000), true);
  assert.equal(readSignupFlag(storage, 1000 + 31 * 60 * 1000), false);
  clearSignupFlag(storage);
  assert.equal(readSignupFlag(storage, 2000), false);
  assert.equal(isAuthReturn('#access_token=x&refresh_token=y'), true);
  assert.equal(isAuthReturn('#error=access_denied'), true);
  assert.equal(isAuthReturn('#pro_handoff=abc'), false);
  assert.equal(isAuthReturn('', ''), false);
});

test('messages d’erreur : aucun détail technique', () => {
  assert.match(friendlyError({ code: 'user_already_exists', message: 'User already registered' }), /existe déjà/);
  assert.equal(friendlyError({ code: 'P0001', message: 'Ajoutez au moins un service.' }), 'Ajoutez au moins un service.');
  assert.match(friendlyError(new TypeError('Failed to fetch')), /connexion internet/);
  assert.match(friendlyError({ code: '23514', message: 'violates check constraint' }), /connexion internet/);
});
