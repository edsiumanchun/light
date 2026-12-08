// Run from the project root: node tools/generate_inn_ambience.mjs
import { writeFileSync } from "node:fs";

const rate = 24000;
const length = rate * 12;
const tau = 2 * Math.PI;
const noise = new Float32Array(length);
const wave = Buffer.alloc(44 + length * 2);
let seed = 3617;
for (let i = 0; i < length; i++) {
  seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
  noise[i] = seed / 2147483648 - 1;
}

// Prime the filters with the same cycle so the boundary is continuous.
let slow = 0, body = 0, hiss = 0;
for (let i = -length; i < length; i++) {
  const sample = noise[(i + length) % length];
  slow += 0.004 * (sample - slow);
  body += 0.037 * (sample - body);
  hiss += 0.13 * (sample - hiss);
  if (i < 0) continue;
  const time = i / rate;
  const phase = i / length * tau;
  const gust = 0.55 + 0.22 * Math.sin(2 * phase - 0.8) + 0.12 * Math.sin(5 * phase + 0.3);
  let value = gust * (0.76 * body + 0.90 * slow + 0.15 * (hiss - body));
  for (const [start, pitch] of [[1.25, 293.66], [4.6, 220], [7.4, 261.63], [10.2, 196]]) {
    const age = (time - start + 12) % 12;
    if (age >= 2) continue;
    const envelope = Math.sin(Math.PI * Math.min(age / 0.22, 0.5)) * Math.exp(-age * 2.6) * (1 - age / 2);
    value += 0.045 * envelope * (Math.sin(tau * pitch * age) + 0.24 * Math.sin(tau * pitch * 2 * age));
  }
  wave.writeInt16LE(Math.round(Math.max(-1, Math.min(1, value)) * 32767), 44 + i * 2);
}
wave.write("RIFF", 0);
wave.writeUInt32LE(wave.length - 8, 4);
wave.write("WAVEfmt ", 8);
wave.writeUInt32LE(16, 16);
wave.writeUInt16LE(1, 20);
wave.writeUInt16LE(1, 22);
wave.writeUInt32LE(rate, 24);
wave.writeUInt32LE(rate * 2, 28);
wave.writeUInt16LE(2, 32);
wave.writeUInt16LE(16, 34);
wave.write("data", 36);
wave.writeUInt32LE(length * 2, 40);
writeFileSync("Resources/BGM/InnWind.wav", wave);
