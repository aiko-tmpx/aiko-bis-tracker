const fs = require('fs');
const path = require('path');
const luaparse = require('luaparse');

const ROOT = path.resolve(__dirname, '..');
const TOC_FILE = path.join(ROOT, 'AikoBiSTracker.toc');

console.log('=== AikoBiSTracker Build & Syntax Verification ===\n');

let hasError = false;

// 1. Verify TOC file and its entries
if (!fs.existsSync(TOC_FILE)) {
  console.error('[FAIL] Missing AikoBiSTracker.toc');
  process.exit(1);
}

const tocContent = fs.readFileSync(TOC_FILE, 'utf8');
const lines = tocContent.split(/\r?\n/);
const tocLuaFiles = [];

for (const line of lines) {
  const trimmed = line.trim();
  if (trimmed && !trimmed.startsWith('#')) {
    const filePath = path.join(ROOT, trimmed.replace(/\\/g, '/'));
    if (!fs.existsSync(filePath)) {
      console.error(`[FAIL] File listed in TOC not found: ${trimmed}`);
      hasError = true;
    } else {
      tocLuaFiles.push(filePath);
    }
  }
}

console.log(`[TOC] Verified ${tocLuaFiles.length} file entries.`);

// 2. Parse and validate syntax of each Lua file
for (const fullPath of tocLuaFiles) {
  const relPath = path.relative(ROOT, fullPath);
  try {
    const content = fs.readFileSync(fullPath, 'utf8');

    // Check for UTF-8 BOM
    if (content.charCodeAt(0) === 0xFEFF) {
      console.warn(`[WARN] File contains UTF-8 BOM (please remove): ${relPath}`);
    }

    luaparse.parse(content, {
      luaVersion: '5.1',
      locations: true,
      ranges: true
    });

    console.log(`[PASS] ${relPath}`);
  } catch (err) {
    console.error(`\n[SYNTAX ERROR] ${relPath}`);
    console.error(`  Line ${err.line}, Column ${err.column}: ${err.message}\n`);
    hasError = true;
  }
}

if (hasError) {
  console.error('\n>>> BUILD FAILED: Syntax or file integrity errors detected. <<<');
  process.exit(1);
} else {
  console.log('\n>>> BUILD SUCCESS: All Lua files parsed and validated clean! <<<');
}
