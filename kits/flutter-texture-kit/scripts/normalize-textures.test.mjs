import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import {
  decodePng,
  encodeGrayscaleAsRgbPng,
  extractLuminance,
  foldSeamlessToroidal,
  highPassDelight,
  normalizeNeutralGray,
  tile2x2,
} from './normalize-textures.mjs';

const BASE_LUMA_OFFSET = 100;

describe('normalize-textures', () => {
  it('round-trips grayscale RGB PNG encoding and decoding accurately', () => {
    const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'kernel-tex-norm-'));
    try {
      const width = 4;
      const height = 4;
      const input = new Uint8Array(width * height);
      for (let i = 0; i < input.length; i += 1) input[i] = i * 16;
      const filePath = path.join(tmpDir, 'sample.png');
      encodeGrayscaleAsRgbPng(input, width, height, filePath);

      const decoded = decodePng(filePath);
      assert.equal(decoded.width, width);
      assert.equal(decoded.height, height);
      assert.equal(decoded.bpp, 3);
      const lum = extractLuminance(decoded);
      for (let i = 0; i < input.length; i += 1) {
        assert.equal(Math.round(lum[i]), input[i]);
      }
    } finally {
      fs.rmSync(tmpDir, { recursive: true, force: true });
    }
  });

  it('delights, folds seamlessly, normalizes to neutral gray, and tiles 2x2', () => {
    const srcSize = 20;
    const outSize = 16;
    const field = new Float32Array(srcSize * srcSize);
    for (let y = 0; y < srcSize; y += 1) {
      for (let x = 0; x < srcSize; x += 1) {
        field[y * srcSize + x] = BASE_LUMA_OFFSET + x * 3 + Math.sin(x * 0.9) * 18 + Math.cos(y * 1.1) * 14;
      }
    }
    const hp = highPassDelight(field, srcSize, srcSize, 3);
    const seamless = foldSeamlessToroidal(hp, srcSize, outSize);
    const { pixels, stats } = normalizeNeutralGray(seamless, outSize, 20.0);

    assert.equal(pixels.length, outSize * outSize);
    assert.ok(stats.mean >= 120 && stats.mean <= 136, `Unexpected mean: ${stats.mean}`);
    assert.ok(stats.stdDev >= 10 && stats.stdDev <= 32, `Unexpected stdDev: ${stats.stdDev}`);

    const tiled = tile2x2(pixels, outSize);
    assert.equal(tiled.length, outSize * outSize * 4);
    assert.equal(tiled[0], pixels[0]);
    assert.equal(tiled[outSize], pixels[0]);
    assert.equal(tiled[outSize * (outSize * 2)], pixels[0]);
  });
});
