import { execFile } from 'child_process';
import { promises as fs } from 'fs';
import * as os from 'os';
import * as path from 'path';
import { promisify } from 'util';
import { logger } from 'firebase-functions';

const execFileP = promisify(execFile);

/** First frame of an mp4 as JPEG, or null when ffmpeg is missing or fails. */
export async function firstFrameJpeg(video: Buffer): Promise<Buffer | null> {
  let ffmpeg: string | null = null;
  try {
    // eslint-disable-next-line @typescript-eslint/no-require-imports
    ffmpeg = require('ffmpeg-static') as string | null;
  } catch {
    ffmpeg = null;
  }
  if (!ffmpeg) {
    logger.warn('ffmpeg-static binary not available; skipping thumbnail');
    return null;
  }
  const dir = await fs.mkdtemp(path.join(os.tmpdir(), 'thumb-'));
  const input = path.join(dir, 'in.mp4');
  const output = path.join(dir, 'out.jpg');
  try {
    await fs.writeFile(input, video);
    await execFileP(
      ffmpeg,
      ['-hide_banner', '-loglevel', 'error', '-y', '-i', input, '-frames:v', '1', '-q:v', '3', output],
      { timeout: 30_000 },
    );
    const jpg = await fs.readFile(output);
    return jpg.length ? jpg : null;
  } catch (err) {
    logger.warn('thumbnail extraction failed', { error: err instanceof Error ? err.message : String(err) });
    return null;
  } finally {
    await fs.rm(dir, { recursive: true, force: true }).catch(() => undefined);
  }
}
