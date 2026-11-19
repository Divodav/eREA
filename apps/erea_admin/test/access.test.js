import test from 'node:test';
import assert from 'node:assert/strict';
import {can,canRead,csvContent,money,sanitizeCurrencyHistory} from '../src/format.js';
import {validateProductionEnvironment} from '../vite.config.js';
test('support and finance access remain separated; read only cannot act',()=>{
  assert.equal(canRead('support','finance'),false);
  assert.equal(canRead('finance','disputes'),false);
  assert.equal(canRead('support','orders'),true);
  assert.equal(canRead('read_only','finance'),false);
  assert.equal(can('read_only','finance'),false);
  assert.equal(can('support','finance'),false);
  assert.equal(canRead(null,'orders'),false);
});
test('CSV neutralizes formulas including leading whitespace and escapes newlines and quotes',()=>{
  const csv=csvContent([{name:'  =HYPERLINK("evil")'},{name:'Pro\nKinshasa'}],[{key:'name',label:'Nom'}]);
  assert.ok(csv.includes('"\'  =HYPERLINK(""evil"")"'));
  assert.ok(csv.includes('"Pro\nKinshasa"'));
  assert.ok(csv.startsWith('\ufeff'));
});
test('money views and audit history expose only CDF',()=>{
  assert.equal(money(12,'XXX'),'À rapprocher');
  assert.match(money(15000,'CDF'),/15.*CDF/);
  assert.deepEqual(sanitizeCurrencyHistory({currency:'XXX',amount:12}),{note:'Opération antérieure à rapprocher'});
  assert.deepEqual(sanitizeCurrencyHistory({currency:'CDF',minimum_xxx:5,minimum_cdf:15000}),{currency:'CDF',minimum_cdf:15000});
  assert.equal(sanitizeCurrencyHistory('Wallet 15 XXX crédité'),'devise antérieure');
});
test('production build rejects DEV and service credentials',()=>{
  assert.throws(()=>validateProductionEnvironment({VITE_APP_ENV:'production',VITE_SUPABASE_URL:'https://uxqrnhyvynjsrggkaldl.supabase.co',VITE_SUPABASE_ANON_KEY:'sb_publishable_test'}));
  assert.throws(()=>validateProductionEnvironment({VITE_APP_ENV:'production',VITE_SUPABASE_URL:'https://jlhxekawyooctjoigbbe.supabase.co',VITE_SUPABASE_ANON_KEY:'sb_secret_test'}));
});
