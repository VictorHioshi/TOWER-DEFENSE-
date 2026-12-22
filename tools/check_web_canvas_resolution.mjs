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
	[[844, 390, 3, true], [1266, 585]],
	[[844, 390, 3, true, 'fast'], [1024, 473]],
	[[844, 390, 3, true, 'lite'], [800, 370]],
	[[844, 390, 3, true, 'hd'], [1688, 780]],
]) assert.deepEqual(Array.from(buffer(...input)), expected);
const [w, h] = buffer(3840, 2160, 2, false);
assert.ok(w <= 3200 && w*h <= 5752000 && w > 1920);
const [mw, mh] = buffer(915, 412, 3, true);
assert.ok(mw <= 1280 && mw*mh <= 1002000);
const [fw,fh] = buffer(915,412,3,true,'fast');
const [hw,hh] = buffer(915,412,3,true,'hd');
assert.ok(fw <= 1024 && fw*fh <= 652000 && fw*fh < mw*mh);
assert.ok(hw <= 1920 && hw*hh <= 2452000 && hw*hh > mw*mh);
assert.ok(mw*mh <= 0.55*hw*hh, 'balanced mobile cuts at least 45% of this phone buffer');
console.log('PASS: PC resolution unchanged; mobile Auto, Fluid, Lite and HD have distinct bounded buffers.');

const slowSource = shell.match(/function nextSlowWindow\([\s\S]*?\n\t\}/)?.[0];
assert.ok(slowSource);
const nextSlow = runInNewContext(`(${slowSource})`);
let windows = 0;
for (let i=0;i<3;i++) windows = nextSlow(windows,85,2500);
assert.equal(windows,3,'three sustained slow windows lower Auto');
assert.equal(nextSlow(2,145,2500),0,'one healthy window resets streak');
assert.equal(nextSlow(2,0,0),0,'invalid measurement does not degrade');
