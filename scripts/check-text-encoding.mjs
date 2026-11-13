import { readdir, readFile, stat } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const roots = [
  'apps/erea_client/lib',
  'apps/erea_pro/lib',
  'apps/erea_admin/src',
  'apps/erea_admin/index.html',
  'apps/erea_web/src',
  'apps/erea_web/index.html',
  'packages/erea_mobile/lib',
  'packages/erea_ui/lib',
];
const extensions = new Set([
  '.arb', '.css', '.dart', '.html', '.js', '.jsx', '.json', '.md', '.scss',
  '.ts', '.tsx', '.yaml',
]);
const corruptedText = /Ã[\u0080-\u00ff]|Ãƒ|Â[\u0080-\u00ff]|â[€\u0080-\u00bf]|ðŸ|\uFFFD/u;
const failures = [];

async function collectFiles(target) {
  const absolute = path.join(root, target);
  let info;
  try {
    info = await stat(absolute);
  } catch {
    return [];
  }

  if (info.isFile()) {
    return extensions.has(path.extname(absolute).toLowerCase()) ? [absolute] : [];
  }

  const entries = await readdir(absolute, { withFileTypes: true });
  const nested = await Promise.all(
    entries
      .filter((entry) => entry.isDirectory() || extensions.has(path.extname(entry.name).toLowerCase()))
      .map((entry) => collectFiles(path.relative(root, path.join(absolute, entry.name)))),
  );
  return nested.flat();
}

for (const file of (await Promise.all(roots.map(collectFiles))).flat()) {
  const contents = await readFile(file, 'utf8');
  for (const [index, line] of contents.split(/\r?\n/u).entries()) {
    if (corruptedText.test(line)) {
      failures.push(`${path.relative(root, file)}:${index + 1}: suspicious text encoding`);
    }
  }
}

if (failures.length > 0) {
  console.error(failures.join('\n'));
  process.exitCode = 1;
} else {
  console.log('No suspicious text encoding found in application sources.');
}
