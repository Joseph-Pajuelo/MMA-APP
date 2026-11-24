import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const AUDIO_DIR = path.resolve(__dirname, '..', 'assets', 'audio');
const SAMPLE_RATE = 44100;

function writeWav(samples) {
  const numSamples = samples.length;
  const buffer = Buffer.alloc(44 + numSamples * 2);

  buffer.write('RIFF', 0);
  buffer.writeUInt32LE(36 + numSamples * 2, 4);
  buffer.write('WAVE', 8);
  buffer.write('fmt ', 12);
  buffer.writeUInt32LE(16, 16); // PCM chunk size
  buffer.writeUInt16LE(1, 20); // PCM format
  buffer.writeUInt16LE(1, 22); // Mono
  buffer.writeUInt32LE(SAMPLE_RATE, 24);
  buffer.writeUInt32LE(SAMPLE_RATE * 2, 28);
  buffer.writeUInt16LE(2, 32);
  buffer.writeUInt16LE(16, 34);
  buffer.write('data', 36);
  buffer.writeUInt32LE(numSamples * 2, 40);

  for (let i = 0; i < numSamples; i++) {
    const s = Math.max(-1, Math.min(1, samples[i]));
    buffer.writeInt16LE(Math.round(s * 32767), 44 + i * 2);
  }
  return buffer;
}

function synthToneSequence(notes) {
  const totalDur = notes.reduce((max, n) => Math.max(max, n.start + n.dur), 0);
  const out = new Float32Array(Math.ceil(totalDur * SAMPLE_RATE));

  for (const n of notes) {
    const startIdx = Math.floor(n.start * SAMPLE_RATE);
    const len = Math.floor(n.dur * SAMPLE_RATE);
    for (let i = 0; i < len; i++) {
      const t = i / SAMPLE_RATE;
      const env = Math.min(1, t / 0.008) * Math.exp((-t * (n.decay ?? 7.5)) / n.dur);
      let wave = 0;
      if (n.type === 'saw') {
        wave = 2 * ((t * n.freq) % 1) - 1;
      } else if (n.type === 'square') {
        wave = Math.sin(2 * Math.PI * n.freq * t) >= 0 ? 0.7 : -0.7;
      } else {
        wave =
          Math.sin(2 * Math.PI * n.freq * t) +
          0.35 * Math.sin(2 * Math.PI * n.freq * 2 * t) +
          0.12 * Math.sin(2 * Math.PI * n.freq * 3 * t);
      }
      if (startIdx + i < out.length) {
        out[startIdx + i] += wave * env * (n.gain ?? 0.35);
      }
    }
  }
  return out;
}

async function main() {
  await fs.mkdir(AUDIO_DIR, { recursive: true });

  // 1. hit.wav — Crisp triumphant major chime (C5 -> E5 -> G5)
  const hit = synthToneSequence([
    { start: 0.0, dur: 0.14, freq: 523.25, gain: 0.35, decay: 4.5 },
    { start: 0.06, dur: 0.18, freq: 659.25, gain: 0.35, decay: 4.5 },
    { start: 0.12, dur: 0.24, freq: 783.99, gain: 0.4, decay: 4.0 },
  ]);
  await fs.writeFile(path.join(AUDIO_DIR, 'hit.wav'), writeWav(hit));

  // 2. miss.wav — Short low fight-night buzzer (G2 -> D2)
  const miss = synthToneSequence([
    { start: 0.0, dur: 0.16, freq: 146.83, type: 'saw', gain: 0.28, decay: 3.0 },
    { start: 0.1, dur: 0.24, freq: 110.0, type: 'saw', gain: 0.3, decay: 3.5 },
  ]);
  await fs.writeFile(path.join(AUDIO_DIR, 'miss.wav'), writeWav(miss));

  // 3. levelup.wav — Golden championship arpeggio (C5 -> E5 -> G5 -> C6)
  const levelup = synthToneSequence([
    { start: 0.0, dur: 0.12, freq: 523.25, gain: 0.3, decay: 4.0 },
    { start: 0.07, dur: 0.14, freq: 659.25, gain: 0.3, decay: 4.0 },
    { start: 0.14, dur: 0.16, freq: 783.99, gain: 0.34, decay: 3.5 },
    { start: 0.21, dur: 0.36, freq: 1046.5, gain: 0.4, decay: 3.2 },
  ]);
  await fs.writeFile(path.join(AUDIO_DIR, 'levelup.wav'), writeWav(levelup));

  // 4. bell.wav — Metallic octagon fight bell ring (inharmonic partials)
  const bell = synthToneSequence([
    { start: 0.0, dur: 0.72, freq: 880.0, gain: 0.36, decay: 4.2 },
    { start: 0.0, dur: 0.72, freq: 1318.5, gain: 0.22, decay: 4.8 },
    { start: 0.0, dur: 0.65, freq: 1768.0, gain: 0.16, decay: 5.5 },
    { start: 0.0, dur: 0.45, freq: 2490.0, gain: 0.1, decay: 6.5 },
  ]);
  await fs.writeFile(path.join(AUDIO_DIR, 'bell.wav'), writeWav(bell));

  console.log('Generated 4 SFX WAV files in assets/audio/');
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
