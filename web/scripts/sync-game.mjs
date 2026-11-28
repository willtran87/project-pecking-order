// Copies the Godot Web export from ../docs (the single committed copy) into
// public/game so the wrapper serves byte-identical files. Runs automatically
// before dev, build, and start; safe to run repeatedly.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const webRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const source = path.resolve(webRoot, '..', 'docs');
const target = path.join(webRoot, 'public', 'game');

const EXPORT_FILES = [
	'index.apple-touch-icon.png',
	'index.audio.position.worklet.js',
	'index.audio.worklet.js',
	'index.html',
	'index.icon.png',
	'index.js',
	'index.pck',
	'index.png',
	'index.startup-shaders.json.gz',
	'index.wasm',
];

const OPTIONAL_FILES = new Set(['index.startup-shaders.json.gz']);

fs.mkdirSync(target, { recursive: true });
// Keep Godot's importer out of the copied export.
fs.writeFileSync(path.join(target, '.gdignore'), '');

let copied = 0;
for (const name of EXPORT_FILES) {
	const from = path.join(source, name);
	const to = path.join(target, name);
	if (!fs.existsSync(from)) {
		// A fresh export has no startup-shader manifest until
		// tools/prepare_web_startup.mjs writes one. Keep any existing copy: its
		// runtime key will not match the new export, so the wrapper falls back to
		// normal compilation, and the unprepared capture sees no 404.
		if (OPTIONAL_FILES.has(name)) continue;
		console.error(`sync-game: missing export file ${from}`);
		process.exit(1);
	}
	if (fs.existsSync(to) && fs.readFileSync(to).equals(fs.readFileSync(from))) continue;
	fs.copyFileSync(from, to);
	copied += 1;
}
console.log(`sync-game: ${copied} of ${EXPORT_FILES.length} export files refreshed in public/game`);
