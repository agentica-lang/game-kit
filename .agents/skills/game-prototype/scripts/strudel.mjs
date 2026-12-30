#!/usr/bin/env node
// Renders a Strudel file to a mono 16-bit WAV, or to an OGG with ffmpeg, in
// plain Node.
//
//   npm ci --ignore-scripts                 (once, in this folder)
//   node strudel.mjs TUNE.strudel OUT.wav|OUT.ogg [--cycles N] [--loop] [--peak 0.8]
//
// A cycle lasts 60 / setcpm(N) seconds, 2 when the file has no setcpm.
// --loop makes it start over with no seam: what still sounds at the end is
// mixed into the start.
// --peak is the loudest point, from 0 to 1. There are no samples: only the
// synths (sine, square, sawtooth, triangle, supersaw, white, pink, brown, z_*).
import { spawnSync } from "node:child_process";
import { readFileSync, writeFileSync } from "node:fs";
import { parseArgs } from "node:util";
import * as audio from "node-web-audio-api";

const RATE = 44100;

const { values, positionals } = parseArgs({
  allowPositionals: true,
  options: {
    cycles: { type: "string", default: "1" },
    loop: { type: "boolean", default: false },
    peak: { type: "string", default: "0.8" },
  },
});
const [source, out] = positionals;
const cycles = Number(values.cycles);
const peak = Number(values.peak);
const ogg = out?.endsWith(".ogg");
if (!source || !(ogg || out?.endsWith(".wav")) || !(cycles > 0) || !(peak > 0 && peak <= 1)) {
  console.error("usage: strudel.mjs TUNE.strudel OUT.wav|OUT.ogg [--cycles N] [--loop] [--peak 0.8]");
  process.exit(2);
}

function fail(text) {
  complain(`${source}: ${text}`);
  process.exit(1);
}

// Strudel looks for the audio classes of a browser. Its worklets come as a
// data: URL, and the Node library reads only blob: ones.
Object.assign(globalThis, audio);
const addModule = audio.AudioWorklet.prototype.addModule;
audio.AudioWorklet.prototype.addModule = async function (url) {
  if (!url.startsWith("data:")) return addModule.call(this, url);
  const code = Buffer.from(url.slice(url.indexOf(",") + 1), "base64");
  return addModule.call(this, URL.createObjectURL(new Blob([code])));
};

const problems = [];
// The libraries talk a lot: this program says what matters itself.
const { log: say, error: complain } = console;
console.log = console.warn = console.error = () => {};
const core = await import("@strudel/core");
const mini = await import("@strudel/mini");
const tonal = await import("@strudel/tonal");
const { transpiler } = await import("@strudel/transpiler");
const dough = await import("superdough");
await core.evalScope(core, mini, tonal);
mini.miniAllStrings();

const code = readFileSync(source, "utf8");
const cps = Number(code.match(/setcpm\(\s*([\d.]+)\s*\)/)?.[1] ?? 30) / 60;
const repl = core.repl({
  getTime: () => 0,
  onSchedule: () => {},
  transpiler,
  onEvalError: (e) => problems.push(e.message),
});
const pattern = await repl.evaluate(code, false);
if (problems.length || !pattern) fail(problems.join("; ") || "the file gives no pattern");

const seconds = cycles / cps;
// A loop is played twice and the second time is kept.
const times = values.loop ? 2 : 1;
const length = Math.round(seconds * RATE);
const context = new audio.OfflineAudioContext(2, times * length, RATE);
dough.setAudioContext(context);
// All the events are scheduled before the render: with a limit of voices, the
// later ones would stop the earlier ones and notes would be lost.
dough.setMaxPolyphony(1e6);
dough.registerSynthSounds();
dough.registerZZFXSounds();
await dough.loadWorklets();
const events = pattern.queryArc(0, cycles, { _cps: cps }).filter((event) => event.hasOnset());
if (events.length === 0) fail("the pattern has no events");
for (let time = 0; time < times; time++) {
  for (const event of events) {
    event.ensureObjectValue();
    const at = time * cycles + event.whole.begin.valueOf();
    try {
      await dough.superdough(event.value, at / cps, event.duration.valueOf() / cps, cps, at);
    } catch (e) {
      fail(e.message);
    }
  }
}
const rendered = await context.startRendering();
const [left, right] = [rendered.getChannelData(0), rendered.getChannelData(1)];
const mono = left.map((value, i) => (value + right[i]) / 2).subarray((times - 1) * length);
const loudest = mono.reduce((most, value) => Math.max(most, Math.abs(value)), 0);
if (!(loudest > 0.0001)) fail("the audio is silent");

const data = Buffer.alloc(44 + mono.length * 2);
data.write("RIFF", 0);
data.writeUInt32LE(36 + mono.length * 2, 4);
data.write("WAVEfmt ", 8);
data.writeUInt32LE(16, 16);
data.writeUInt16LE(1, 20);
data.writeUInt16LE(1, 22);
data.writeUInt32LE(RATE, 24);
data.writeUInt32LE(RATE * 2, 28);
data.writeUInt16LE(2, 32);
data.writeUInt16LE(16, 34);
data.write("data", 36);
data.writeUInt32LE(mono.length * 2, 40);
mono.forEach((value, i) => {
  // Both ends go to zero in 3 ms, so that a sound does not click. A loop goes on.
  const edge = values.loop ? 1 : Math.min(1, i / 132, (mono.length - 1 - i) / 132);
  data.writeInt16LE(Math.round((value / loudest) * peak * edge * 32767), 44 + i * 2);
});
if (ogg) {
  const args = ["-v", "error", "-y", "-i", "pipe:0", "-c:a", "libvorbis", "-q:a", "5", out];
  const run = spawnSync("ffmpeg", args, { input: data, encoding: "utf8" });
  if (run.status !== 0) fail(`ffmpeg: ${run.error?.message ?? run.stderr}`);
} else {
  writeFileSync(out, data);
}
say(`${source}: ${seconds.toFixed(2)} s, ${events.length} events`);
process.exit(0);
