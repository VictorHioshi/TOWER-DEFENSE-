import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {runInNewContext} from 'node:vm';

const shell = readFileSync(new URL('../web/drearia.html', import.meta.url), 'utf8');
const functionSource = shell.match(/function bufferSize\([\s\S]*?\n\t\}/)?.[0];
assert.ok(functionSource, 'Web shell exposes the drawing-buffer calculation');
const buffer = runInNewContext(`(${functionSource})`);
for (const [input, expected] of [
	[[1280, 720, 1, false], [1280, 720]],
	[[2560, 1440, 1, false], [2560, 1440]],
	[[1280, 720, 2, false], [2560, 1440]],
	[[844, 390, 3, true], [1688, 780]],
]) assert.deepEqual(Array.from(buffer(...input)), expected);
const [w, h] = buffer(3840, 2160, 2, false);
assert.ok(w <= 3200 && w*h <= 5752000 && w > 1920);
const [mw, mh] = buffer(915, 412, 3, true);
assert.ok(mw <= 1920 && mw*mh <= 2452000);
console.log('PASS: desktop 1440p and Retina draw at native resolution; desktop 4K and mobile remain bounded.');
