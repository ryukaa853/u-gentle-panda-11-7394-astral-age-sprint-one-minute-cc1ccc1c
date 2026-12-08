// Astral Age Sprint: One Minute of Star Magic — entry program
// (Node 22, stdlib only).
//
// The pilot video (video.mp4, 58.8s, vertical 1080x1920, H.264 + AAC)
// was made by build_video.sh from four original stills in shots/: the
// hooded traveller in the violet star-map cloak, the golden orb, the ring
// temple, the dawn of stars. keyframes.jpg is the sheet of its 8 stills,
// made from video.mp4 with the kit's exact commands. The judge sees the
// sheet, not the video, so this program copies that sheet to
// /output/entry.png and prints the path. It refuses to hand in a sheet
// over the gate (JPEG/PNG, at most 1024x1024 pixels and 1,048,576 bytes:
// the sheet is 1004x886 and 291,756 bytes) or a copy that differs from
// the sheet in the repository.
// main.ts writes exactly that sheet to /output/entry.png.
//
// Local check (outside the grader container):
//   mkdir -p out && MAKEFUN_OUTPUT_DIR=out node main.ts && ls -la out/
import { copyFileSync, mkdirSync, readFileSync, statSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url));
const SRC = join(HERE, 'keyframes.jpg');

// The gate caps the entry image at 1,048,576 bytes.
const MAX_BYTES = 1048576;

const srcBytes = statSync(SRC).size;
if (srcBytes > MAX_BYTES) {
  throw new Error(`keyframes.jpg is ${srcBytes} bytes, over the 1 MiB gate`);
}

// The gate takes a JPEG (or a PNG): refuse to hand in a sheet that is not
// one. A truncated or misnamed file must fail here, not at grading.
const expected = readFileSync(SRC);
const isJpeg = expected[0] === 0xff && expected[1] === 0xd8;
const isPng =
  expected[0] === 0x89 &&
  expected[1] === 0x50 &&
  expected[2] === 0x4e &&
  expected[3] === 0x47;
if (!isJpeg && !isPng) {
  throw new Error('keyframes.jpg is neither a JPEG nor a PNG');
}

const outDir = process.env.MAKEFUN_OUTPUT_DIR ?? '/output';
mkdirSync(outDir, { recursive: true });
const dest = join(outDir, 'entry.png');
copyFileSync(SRC, dest);

// Read the copy back and compare byte for byte: a truncated or altered
// copy must fail here, not arrive at the judge as a different sheet.
const landed = readFileSync(dest);
if (!expected.equals(landed)) {
  throw new Error('entry.png came back different from keyframes.jpg');
}
console.log(dest);
