'use strict';
// Verify a candidate runtime against its own prefix manifest when available.
// Reading the runtime's manifest (instead of a fixed copy in the plugin) keeps
// Workbench working after dsh-tui self-updates its runtime dependencies.
const fs = require('node:fs');
const path = require('node:path');

const coreBins = {
  '@deepseek-ai/dsh': 'dsh',
  '@deepseek-harness-tui/dsh-tui': 'dsh-tui',
  pnpm: 'pnpm',
};

function readJson(file) {
  return JSON.parse(fs.readFileSync(file, 'utf8'));
}

function profileTuiVersion() {
  const home = process.env.DSH_HOME || path.join(process.env.HOME || '', '.dsh');
  if (!home) return undefined;
  try {
    return readJson(path.join(
      home, 'profiles', 'dsh-tui', 'node_modules',
      '@deepseek-harness-tui', 'dsh-tui', 'package.json',
    )).version;
  } catch (_missingProfile) {
    return undefined;
  }
}

try {
  const [modules, bindir] = process.argv.slice(2);
  if (!modules || !bindir) throw Error('usage: verify-runtime.cjs <node_modules> <bin>');

  const prefix = path.dirname(modules);
  const runtimeManifest = path.join(prefix, 'package.json');
  const manifest = fs.existsSync(runtimeManifest)
    ? readJson(runtimeManifest)
    : require('../runtime/package.json');
  const deps = manifest.dependencies || {};

  for (const name of Object.keys(coreBins)) {
    if (!deps[name]) throw Error('Missing required dependency: ' + name);
  }

  const versions = {};
  for (const [name, version] of Object.entries(deps)) {
    const pkg = readJson(path.join(modules, name, 'package.json'));
    if (pkg.name !== name || pkg.version !== version) throw Error('Version mismatch: ' + name);
    versions[name] = pkg.version;
  }

  // Only CLI packages have executable entry points; library dependencies do not.
  for (const [name, bin] of Object.entries(coreBins)) {
    fs.accessSync(path.join(bindir, bin), fs.constants.X_OK);
  }

  const profileVersion = profileTuiVersion();
  const runtimeTuiVersion = versions['@deepseek-harness-tui/dsh-tui'];
  if (profileVersion && runtimeTuiVersion && profileVersion !== runtimeTuiVersion) {
    throw Error(`Profile version mismatch: profile ${profileVersion}, runtime ${runtimeTuiVersion}`);
  }

  console.log(
    `[dsh-TUI] runtime verified: dsh ${versions['@deepseek-ai/dsh']}, ` +
    `dsh-tui ${runtimeTuiVersion}, pnpm ${versions.pnpm}`,
  );
} catch (e) {
  console.error('[dsh-TUI] ' + e.message);
  process.exitCode = 1;
}
