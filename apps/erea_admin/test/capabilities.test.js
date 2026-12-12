import test from 'node:test';
import assert from 'node:assert/strict';
import {
  ACTION_ACCESS,
  ROLES,
  SECTION_ACCESS,
  can,
  canAct,
  canRead,
  masksPii,
  navigationFor,
  sectionsForRole,
} from '../src/capabilities.js';
import {
  ageSeconds,
  durationFR,
  formatPhone,
  initials,
  maskCoord,
  maskName,
  maskPhone,
  percent,
  relativeTime,
  slaInfo,
} from '../src/format.js';
import { catalog } from '../src/catalog.js';

test('la matrice de lecture couvre chaque rôle sans fuite entre Support et Finance', () => {
  ROLES.forEach((role) => {
    assert.equal(canRead(role, 'dashboard'), true, `${role} doit lire le tableau de bord`);
    assert.equal(canRead(role, 'inconnue'), false);
  });
  assert.equal(canRead('support', 'finance'), false);
  assert.equal(canRead('support', 'transactions'), false);
  assert.equal(canRead('finance', 'kyc'), false);
  assert.equal(canRead('finance', 'disputes'), false);
  assert.equal(canRead('read_only', 'finance'), false);
  assert.equal(canRead('read_only', 'audit'), false);
  assert.equal(canRead('read_only', 'clients'), false);
  assert.equal(canRead('read_only', 'dashboard'), true);
  assert.equal(canRead('read_only', 'settings'), true);
  assert.equal(canRead('support', 'audit'), false);
  assert.equal(canRead(undefined, 'orders'), false);
  assert.equal(canRead('', ''), false);
  assert.equal(canRead('support', ''), true);
});

test('les écritures sont limitées à une capacité par rôle', () => {
  Object.keys(ACTION_ACCESS)
    .filter((action) => action !== 'export')
    .forEach((action) => {
      assert.equal(canAct('read_only', action), false, `read_only ne peut pas ${action}`);
    });
  assert.equal(canAct('read_only', 'export'), false, 'lecture seule ne peut pas exporter des données métier');
  assert.equal(canAct('support', 'approve_kyc'), true);
  assert.equal(canAct('support', 'adjust_wallet'), false);
  assert.equal(canAct('support', 'settings'), false);
  assert.equal(canAct('finance', 'adjust_wallet'), true);
  assert.equal(canAct('finance', 'reconcile_recharge'), true);
  assert.equal(canAct('finance', 'approve_kyc'), false);
  assert.equal(canAct('finance', 'moderate_review'), false);
  assert.equal(canAct('super_admin', 'membership'), true);
  assert.equal(canAct('super_admin', 'inconnue'), false);
  assert.equal(can('finance', 'finance'), true);
  assert.equal(can('support', 'support'), true);
  assert.equal(can('read_only', 'support'), false);
});

test('la navigation ne propose jamais une rubrique non autorisée', () => {
  const support = navigationFor('support').flatMap((group) => group.items.map((item) => item.section));
  assert.ok(support.includes('disputes'));
  assert.ok(!support.includes('finance'));
  assert.ok(!support.includes('audit'));

  const finance = navigationFor('finance').flatMap((group) => group.items.map((item) => item.section));
  assert.ok(finance.includes('finance'));
  assert.ok(!finance.includes('kyc'));
  assert.ok(!finance.includes('disputes'));

  const admin = navigationFor('super_admin').flatMap((group) => group.items.map((item) => item.section));
  Object.keys(SECTION_ACCESS).forEach((section) => {
    if (section === 'documents') return;
    assert.ok(admin.includes(section), `le super admin doit voir ${section}`);
  });

  const readOnly = navigationFor('read_only').flatMap((group) => group.items.map((item) => item.section));
  assert.deepEqual(readOnly.sort(), ['dashboard', 'settings']);

  assert.deepEqual(sectionsForRole('inconnu'), []);
});

test('le masquage des données personnelles protège les rôles non super-admin', () => {
  assert.equal(masksPii('super_admin'), false);
  assert.equal(masksPii('support'), true);
  assert.equal(masksPii('finance'), true);
  assert.equal(masksPii('read_only'), true);
  assert.equal(maskName('Junior Malonga'), 'J••••• M••••••');
  assert.equal(maskName('Sarah'), 'S••••');
  assert.equal(maskName('J••••• M••••••'), 'J••••• M••••••');
  assert.equal(maskPhone('+243810000000').endsWith('00'), true);
  assert.ok(maskPhone('+243810000000').includes('•'));
  assert.equal(maskCoord(-4.32567), '-4.33');
  assert.equal(maskCoord(null), '—');
  assert.equal(formatPhone('+243810000000'), '+243 81 000 0000');
  assert.equal(initials('Junior Malonga'), 'JM');
  assert.equal(initials('Sarah'), 'SA');
  assert.equal(initials(''), '?');
  assert.equal(percent(0.2), '20 %');
});

test('les délais de traitement distinguent conforme, à surveiller et dépassé', () => {
  const now = new Date('2026-11-12T12:00:00Z').getTime();
  const iso = (hoursAgo) => new Date(now - hoursAgo * 3600000).toISOString();

  assert.equal(slaInfo(iso(2), 24 * 3600, now).state, 'ok');
  assert.equal(slaInfo(iso(20), 24 * 3600, now).state, 'warn');
  assert.equal(slaInfo(iso(25), 24 * 3600, now).state, 'breach');
  assert.equal(slaInfo(iso(1), 0, now).state, 'none');
  assert.equal(slaInfo(null, 3600, now).state, 'none');
  assert.equal(ageSeconds(iso(1), now), 3600);
  assert.equal(durationFR(45), 'à l’instant');
  assert.equal(durationFR(600), '10 min');
  assert.equal(durationFR(3900), '1 h 05');
  assert.equal(durationFR(90000), '1 j 1 h');
  assert.match(relativeTime(iso(2), now), /il y a 2 h/);
});

test('le catalogue ne lit jamais toutes les colonnes et reste cohérent', () => {
  Object.entries(catalog).forEach(([kind, config]) => {
    assert.ok(config.select && config.select !== '*', `${kind} doit lister ses colonnes`);
    assert.ok(config.table, `${kind} doit définir une table`);
    assert.ok(config.columns.length > 0, `${kind} doit définir des colonnes`);
    assert.ok(config.filters.length > 0, `${kind} doit définir des filtres`);
    if (config.detail) {
      assert.ok(
        config.detail === 'pros' || Boolean(catalog[config.detail]),
        `${kind} référence un détail existant`
      );
    }
  });
  assert.equal(catalog.orders.searchMode, 'uuid');
  assert.equal(catalog.pros.searchMode, 'profiles');
  assert.ok(!catalog.transactions.select.includes('*'));
});
