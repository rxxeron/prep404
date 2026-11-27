import { readFileSync } from 'fs'; import { execFileSync } from 'child_process';
const html = readFileSync('piece.html', 'utf8'); const VO = JSON.parse(html.match(/const VO = (\{.*?\});\s*\r?\n/s)[1]);
const ORDER = ['title','problem','solution','features','loop','market','competitors','moats','roadmap','business','team','close'];
let acc = 0; const starts = ORDER.map(id => { const lead = id === 'title' ? 1.5 : .7, extra = id === 'close' ? 5 : 0; const len = Math.ceil((lead + VO[id].dur + .6 + extra) / .5) * .5; const s = acc + lead; acc += len; return [id, s]; });
const args = ['-y', '-v', 'error', '-i', 'music.mp4'];
starts.forEach(([id]) => args.push('-i', `vo/${id}.wav`));
const f = starts.map(([id, s], i) => `[${i + 1}:a]aresample=48000,aformat=channel_layouts=stereo,adelay=${Math.round(s * 1000)}|${Math.round(s * 1000)}[v${i}]`).join(';');
const filter = `${f};${starts.map((_, i) => `[v${i}]`).join('')}amix=inputs=${starts.length}:normalize=0,highpass=f=90,acompressor=threshold=0.1:ratio=3:attack=5:release=120,volume=1.6[vo];`
 + `[vo]asplit=2[vo1][vosc];[0:a]aresample=48000,volume=0.9[mus];[mus][vosc]sidechaincompress=threshold=0.02:ratio=8:attack=30:release=450[duck];`
 + `[duck][vo1]amix=inputs=2:normalize=0,loudnorm=I=-15:TP=-1.5:LRA=11,aresample=48000[a]`;
args.push('-filter_complex', filter, '-map', '0:v', '-map', '[a]', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '192k', 'Prep404_Pitch_Video.mp4');
execFileSync('ffmpeg', args, { stdio: 'inherit' }); console.log(starts.map(([i, s]) => `${i}@${s.toFixed(2)}`).join(' '), 'total', acc);
