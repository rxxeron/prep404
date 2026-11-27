import { readFileSync, writeFileSync } from 'fs';
import { execFileSync } from 'child_process';
const raw = JSON.parse(readFileSync('vo_timings.json', 'utf8').replace(/^\uFEFF/, ''));
const VO = {};
for (const [id, v] of Object.entries(raw)) {
  const dur = parseFloat(execFileSync('ffprobe', ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', `vo/${id}.wav`]).toString());
  VO[id] = { dur: +dur.toFixed(3), words: (v.words || []).map(w => ({ w: w.w, t: +(w.t * 2 / 3).toFixed(3) })) };  // SAPI reports positions at 16 kHz; clips are 24 kHz
}
const logo = 'data:image/png;base64,' + readFileSync('image2.png').toString('base64');
let html = readFileSync('piece.src.html', 'utf8').replace('/*VO*/null', JSON.stringify(VO)).replace("/*LOGO*/''", JSON.stringify(logo));
writeFileSync('piece.html', html);
console.log('built piece.html', Object.entries(VO).map(([k, v]) => `${k}:${v.dur}s/${v.words.length}w`).join(' '));
