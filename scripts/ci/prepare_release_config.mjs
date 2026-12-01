import { chmod, mkdir, writeFile } from 'node:fs/promises';
import { resolve } from 'node:path';

const [platform, app] = process.argv.slice(2);
if (process.env.GITHUB_ACTIONS !== 'true') {
  throw new Error('Release secrets may only be materialized on a GitHub Actions runner.');
}
if (!['android', 'ios'].includes(platform) || !['client', 'pro'].includes(app)) {
  throw new Error('Usage: node scripts/ci/prepare_release_config.mjs <android|ios> <client|pro>');
}

const encoded = process.env.EREA_PROD_PUBLIC_JSON_BASE64;
if (!encoded) throw new Error('Missing GitHub secret EREA_PROD_PUBLIC_JSON_BASE64.');

let config;
try {
  config = JSON.parse(Buffer.from(encoded, 'base64').toString('utf8'));
} catch {
  throw new Error('EREA_PROD_PUBLIC_JSON_BASE64 must contain a valid production config JSON.');
}

if (
  config.APP_ENV !== 'production' ||
  config.SUPABASE_URL !== 'https://jlhxekawyooctjoigbbe.supabase.co' ||
  typeof config.SUPABASE_PUBLISHABLE_KEY !== 'string' ||
  !config.SUPABASE_PUBLISHABLE_KEY.startsWith('sb_publishable_')
) {
  throw new Error('The production config must target the eREA production project with a publishable key.');
}

if (platform === 'android' && config.GOOGLE_MAPS_ENABLED === true && !process.env.EREA_GOOGLE_MAPS_ANDROID_KEY) {
  throw new Error('Missing GitHub secret EREA_GOOGLE_MAPS_ANDROID_KEY.');
}

const appRoot = resolve(`apps/erea_${app}`);
if (platform === 'ios' && config.GOOGLE_MAPS_IOS_ENABLED === true) {
  const mapsKey = process.env.EREA_GOOGLE_MAPS_IOS_KEY;
  if (!mapsKey) throw new Error('Missing GitHub secret EREA_GOOGLE_MAPS_IOS_KEY.');
  await writeFile(
    resolve(appRoot, 'ios/Flutter/Secrets.xcconfig'),
    `GOOGLE_MAPS_API_KEY=${mapsKey}\n`,
    { mode: 0o600 },
  );
}

const localConfig = resolve('.local/prod-public.json');
await mkdir(resolve('.local'), { recursive: true });
await writeFile(localConfig, `${JSON.stringify(config, null, 2)}\n`, { mode: 0o600 });
await chmod(localConfig, 0o600);
