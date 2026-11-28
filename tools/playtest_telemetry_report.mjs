#!/usr/bin/env node
// Summarizes playtest receipts exported from Comfort & Controls -> Playtest
// receipt (FirstSessionFunnel.export_receipt). Receipts never leave the
// player's machine unless they choose to share them; this tool only reads
// files a moderator was given.
//
// Usage: node tools/playtest_telemetry_report.mjs receipt1.json receipt2.json ...
//        node tools/playtest_telemetry_report.mjs path/to/folder
//        add --json for machine-readable output
import fs from 'node:fs';
import path from 'node:path';

const args = process.argv.slice(2);
const asJson = args.includes('--json');
const inputs = args.filter((a) => a !== '--json');
if (inputs.length === 0) {
	console.error('Usage: node tools/playtest_telemetry_report.mjs <receipt.json|folder>... [--json]');
	process.exit(2);
}

const files = inputs.flatMap((input) => {
	const stat = fs.statSync(input);
	if (!stat.isDirectory()) return [input];
	return fs.readdirSync(input).filter((f) => f.endsWith('.json')).map((f) => path.join(input, f));
});

const receipts = [];
for (const file of files) {
	try {
		const data = JSON.parse(fs.readFileSync(file, 'utf8'));
		if (!Array.isArray(data.milestones)) throw new Error('not a playtest receipt');
		receipts.push({ file: path.basename(file), data });
	} catch (error) {
		console.error(`skip ${file}: ${error.message}`);
	}
}
if (receipts.length === 0) {
	console.error('No valid receipts.');
	process.exit(1);
}

const median = (values) => {
	const sorted = values.filter((v) => Number.isFinite(v) && v >= 0).sort((a, b) => a - b);
	if (sorted.length === 0) return null;
	const mid = Math.floor(sorted.length / 2);
	return sorted.length % 2 ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2;
};

const milestoneIds = receipts[0].data.milestones.map((m) => m.id);
const milestones = milestoneIds.map((id) => {
	const rows = receipts.map((r) => r.data.milestones.find((m) => m.id === id)).filter(Boolean);
	const reached = rows.filter((m) => m.reached);
	return {
		id,
		label: rows[0]?.label ?? id,
		reached: reached.length,
		of: receipts.length,
		median_seconds: median(reached.map((m) => m.elapsed_seconds)),
		target_seconds: rows[0]?.target_seconds ?? null,
		inside_budget: reached.filter((m) => m.inside_budget).length,
	};
});

// Drop-off: the first required milestone each player did not reach.
const dropOff = {};
for (const { data } of receipts) {
	const key = data.complete ? '(completed first shift)' : (data.next_id || '(unknown)');
	dropOff[key] = (dropOff[key] ?? 0) + 1;
}

const signals = {};
for (const { data } of receipts) {
	for (const [id, count] of Object.entries(data.signals ?? {})) {
		signals[id] = (signals[id] ?? 0) + count;
	}
}
const friction = {};
for (const { data } of receipts) {
	for (const flag of data.friction_flags ?? []) friction[flag] = (friction[flag] ?? 0) + 1;
}

const campaign = receipts.map((r) => r.data.campaign).filter(Boolean);
const furthestShift = {};
const endings = {};
for (const c of campaign) {
	furthestShift[c.furthest_shift] = (furthestShift[c.furthest_shift] ?? 0) + 1;
	if (c.ending_id) endings[c.ending_id] = (endings[c.ending_id] ?? 0) + 1;
}

// Optional survey (playtest mode): mean ratings and short answers per stage.
const survey = {};
for (const { data } of receipts) {
	for (const [stage, answers] of Object.entries(data.survey ?? {})) {
		const row = (survey[stage] ??= { responses: 0, clarity: [], fun: [], about: [] });
		row.responses += 1;
		if (Number.isFinite(answers.clarity)) row.clarity.push(answers.clarity);
		if (Number.isFinite(answers.fun)) row.fun.push(answers.fun);
		if (answers.about) row.about.push(answers.about);
	}
}
const mean = (values) => (values.length ? values.reduce((a, b) => a + b, 0) / values.length : null);
for (const row of Object.values(survey)) {
	row.mean_clarity = mean(row.clarity);
	row.mean_fun = mean(row.fun);
}

// Bars agreed before the sessions (design/PLAYTEST_PLAN.md).
const bars = {
	first_egg_under_90s: receipts.filter((r) => (r.data.opening_timing?.route_to_delivery_seconds ?? Infinity) <= 90).length,
	first_shift_completed: receipts.filter((r) => r.data.complete).length,
};

const report = {
	players: receipts.length,
	bars,
	survey,
	first_shift_completed: receipts.filter((r) => r.data.complete).length,
	median_route_to_delivery_seconds: median(receipts.map((r) => r.data.opening_timing?.route_to_delivery_seconds)),
	milestones,
	drop_off: dropOff,
	signals,
	friction_flags: friction,
	furthest_shift: furthestShift,
	endings,
};

if (asJson) {
	console.log(JSON.stringify(report, null, 2));
	process.exit(0);
}

const fmt = (s) => (s == null ? '   -  ' : `${s.toFixed(0).padStart(4)}s`);
console.log(`Playtest receipts: ${report.players}   first shift completed: ${report.first_shift_completed}/${report.players}`);
console.log(`Median route -> first delivered egg: ${fmt(report.median_route_to_delivery_seconds)}\n`);
console.log('Milestone                 reached   median   target   in budget');
for (const m of milestones) {
	console.log(`${m.label.padEnd(24)}  ${String(m.reached).padStart(2)}/${m.of}    ${fmt(m.median_seconds)}   ${fmt(m.target_seconds)}    ${m.inside_budget}`);
}
console.log('\nWhere players stopped (first unreached required milestone):');
for (const [id, count] of Object.entries(dropOff).sort((a, b) => b[1] - a[1])) console.log(`  ${String(count).padStart(2)}  ${id}`);
console.log('\nFriction signals (totals):', JSON.stringify(signals));
if (Object.keys(friction).length) console.log('Friction flags (players):', JSON.stringify(friction));
if (campaign.length) {
	console.log('\nFurthest shift reached:', JSON.stringify(furthestShift));
	console.log('Endings:', JSON.stringify(endings));
}
console.log(`\nBars: first egg under 90s ${bars.first_egg_under_90s}/${report.players} (target 5/5), first shift completed ${bars.first_shift_completed}/${report.players} (target 4/5)`);
for (const [stage, row] of Object.entries(survey)) {
	const f = (v) => (v == null ? '-' : v.toFixed(1));
	console.log(`Survey ${stage}: ${row.responses} responses, clarity ${f(row.mean_clarity)}/5, fun ${f(row.mean_fun)}/5`);
	for (const answer of row.about) console.log(`  "${answer}"`);
}
