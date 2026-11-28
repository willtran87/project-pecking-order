// Smoke test for a deployed Web build (run by .github/workflows/pages.yml after
// each deploy, or by hand): the page boots, the game publishes its diagnostic
// state, the canvas presents frames, and nothing logs an error.
//
// Usage: node tests/live-smoke.mjs [url] [--out=dir]
import fs from 'node:fs';
import path from 'node:path';
import { chromium } from 'playwright';

const url = process.argv.find((a) => a.startsWith('http')) ?? 'https://willtran87.github.io/project-pecking-order/';
const out = path.resolve(process.argv.find((a) => a.startsWith('--out='))?.slice(6) ?? '../output/live-smoke');
fs.mkdirSync(out, { recursive: true });
const backend = process.env.WEBGL_BACKEND ?? 'swiftshader';
const browser = await chromium.launch({ headless: true, args: ['--use-gl=angle', `--use-angle=${backend}`] });
const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
const errors = [];
page.on('pageerror', (e) => errors.push(String(e)));
page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text()); });
const started = Date.now();
let result = { url, passed: false };
try {
	await page.goto(url, { waitUntil: 'domcontentloaded', timeout: 60000 });
	await page.waitForFunction(() => JSON.parse(window.render_game_to_text?.() ?? '{}').loaded === true, null, { timeout: 180000 });
	const readyMs = Date.now() - started;
	const state = JSON.parse(await page.evaluate(() => window.render_game_to_text()));
	const frames = await page.evaluate(() => new Promise((resolve) => {
		let count = 0;
		const end = performance.now() + 2000;
		const step = () => { count += 1; if (performance.now() < end) requestAnimationFrame(step); else resolve(count); };
		requestAnimationFrame(step);
	}));
	await page.screenshot({ path: path.join(out, 'live-smoke.png') });
	result = {
		url,
		ready_ms: readyMs,
		frames_in_2s: frames,
		loaded: state?.loaded === true,
		errors,
		passed: errors.length === 0 && frames > 3 && state?.loaded === true,
	};
} catch (error) {
	result = { url, passed: false, error: String(error), errors };
} finally {
	await browser.close();
}
fs.writeFileSync(path.join(out, 'live-smoke.json'), JSON.stringify(result, null, 2));
console.log(JSON.stringify(result, null, 2));
if (process.env.GITHUB_STEP_SUMMARY) {
	fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY, `### Live smoke: ${result.passed ? 'passed' : 'FAILED'}\n- ready in ${result.ready_ms ?? '-'} ms, ${result.frames_in_2s ?? '-'} frames in 2 s, ${errors.length} console errors\n`);
}
process.exit(result.passed ? 0 : 1);
