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
	[[844, 390, 3, true], [1800, 832]],
	[[844, 390, 3, true, 'fast'], [1350, 624]],
	[[844, 390, 3, true, 'lite'], [1055, 488]],
	[[844, 390, 3, true, 'hd'], [2400, 1109]],
]) assert.deepEqual(Array.from(buffer(...input)), expected);
const [w, h] = buffer(3840, 2160, 2, false);
assert.ok(w <= 3200 && w*h <= 5752000 && w > 1920);
const [mw, mh] = buffer(915, 412, 3, true);
assert.ok(mw <= 1800 && mw*mh <= 1702000);
const [fw,fh] = buffer(915,412,3,true,'fast');
const [hw,hh] = buffer(915,412,3,true,'hd');
assert.ok(fw <= 1360 && fw*fh <= 1002000 && fw*fh < mw*mh);
assert.ok(hw <= 2400 && hw*hh <= 2902000 && hw*hh > mw*mh);
assert.ok(mw*mh <= 0.65*hw*hh, 'balanced mobile still saves a third of the HD buffer');
console.log('PASS: PC resolution unchanged; mobile Auto, Fluid, Lite and HD have distinct bounded buffers.');

const slowSource = shell.match(/function nextSlowWindow\([\s\S]*?\n\t\}/)?.[0];
assert.ok(slowSource);
const nextSlow = runInNewContext(`(${slowSource})`);
let windows = 0;
for (let i=0;i<3;i++) windows = nextSlow(windows,85,2500);
assert.equal(windows,3,'three sustained slow windows lower Auto');
assert.equal(nextSlow(2,145,2500),0,'one healthy window resets streak');
assert.equal(nextSlow(2,0,0),0,'invalid measurement does not degrade');
