'use strict';
// Only check the three direct packages and executable entry points. npm owns
// dependency resolution, lockfiles, integrity and lifecycle policy.
const fs = require('node:fs');
const path = require('node:path');
const deps = require('../runtime/package.json').dependencies;
const bins = {'@deepseek-ai/dsh':'dsh','@deepseek-harness-tui/dsh-tui':'dsh-tui',pnpm:'pnpm'};
try {
  const [modules, bindir] = process.argv.slice(2);
  for (const [name, version] of Object.entries(deps)) {
    const pkg = JSON.parse(fs.readFileSync(path.join(modules,name,'package.json'),'utf8'));
    if (pkg.name !== name || pkg.version !== version) throw Error('Version mismatch: '+name);
    fs.accessSync(path.join(bindir,bins[name]),fs.constants.X_OK);
  }
} catch(e) { console.error('[dsh-TUI] '+e.message); process.exitCode=1; }
