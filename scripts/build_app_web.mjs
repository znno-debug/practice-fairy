// 레슨요정 앱(Capacitor)용 화면 파일 모으기 → www/
// 앱은 웹사이트를 원격으로 불러오지 않고, 이 파일들을 앱 안에 담아서 연다(애플 심사 4.2 대비).
// 사용: npm run build:app  (= 이 스크립트 + npx cap sync)
// 웹사이트(GitHub Pages)는 지금처럼 저장소 루트 파일을 그대로 쓴다. www/는 git에 올리지 않는다.
import { cpSync, mkdirSync, rmSync, existsSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const out = join(root, 'www');

// 앱 화면이 실제로 읽는 파일만 (sw.js는 앱에서 쓰지 않음)
const FILES = ['index.html', 'share.html', 'privacy.html', 'tailwind.css', 'manifest.json'];
const DIRS = ['icons'];

rmSync(out, { recursive: true, force: true });
mkdirSync(out, { recursive: true });
for (const f of FILES) {
  if (!existsSync(join(root, f))) throw new Error(`없는 파일: ${f}`);
  cpSync(join(root, f), join(out, f));
}
for (const d of DIRS) cpSync(join(root, d), join(out, d), { recursive: true });
console.log(`www/ 준비 완료: ${FILES.length}개 파일 + ${DIRS.join(', ')}/`);
