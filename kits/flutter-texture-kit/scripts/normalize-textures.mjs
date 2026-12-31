import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const STANDARD_TILE_SIZE = 512;
const ASSETS_DIR_NAME = 'assets';
const MAX_BYTE_VALUE = 255;
const DEFAULT_MARGIN = 96;
const DEFAULT_BLUR_RADIUS = 44;
const DEFAULT_TARGET_STD = 20.0;
const NEUTRAL_GRAY_MID = 128;
const MIN_CLAMP_LUMA = 44;
const MAX_CLAMP_LUMA = 212;
const PNG_SIGNATURE = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
const CHANNELS_BY_COLOR_TYPE = { 0: 1, 2: 3, 4: 2, 6: 4 };

// Precompute CRC32 table for valid PNG chunk encoding.
const CRC_TABLE = new Uint32Array(256);
for (let i = 0; i < 256; i += 1) {
  let c = i;
  for (let k = 0; k < 8; k += 1) {
    c = (c & 1) !== 0 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  }
  CRC_TABLE[i] = c >>> 0;
}

function crc32(buf) {
  let c = 0xffffffff;
  for (let i = 0; i < buf.length; i += 1) {
    c = CRC_TABLE[(c ^ buf[i]) & MAX_BYTE_VALUE] ^ (c >>> 8);
  }
  return (c ^ 0xffffffff) >>> 0;
}

function makeChunk(type, data) {
  const typeBuf = Buffer.from(type, 'ascii');
  const lenBuf = Buffer.alloc(4);
  lenBuf.writeUInt32BE(data.length, 0);
  const crcBuf = Buffer.alloc(4);
  crcBuf.writeUInt32BE(crc32(Buffer.concat([typeBuf, data])), 0);
  return Buffer.concat([lenBuf, typeBuf, data, crcBuf]);
}

function paeth(a, b, c) {
  const p = a + b - c;
  const pa = Math.abs(p - a);
  const pb = Math.abs(p - b);
  const pc = Math.abs(p - c);
  if (pa <= pb && pa <= pc) return a;
  return pb <= pc ? b : c;
}

function readPngMetadata(raw, filePath) {
  let offset = 8;
  let width = 0;
  let height = 0;
  let bitDepth = 0;
  let colorType = 0;
  let interlace = 0;
  const idatChunks = [];
  while (offset < raw.length) {
    const length = raw.readUInt32BE(offset);
    const type = raw.subarray(offset + 4, offset + 8).toString('ascii');
    const data = raw.subarray(offset + 8, offset + 8 + length);
    offset += 12 + length;
    if (type === 'IHDR') {
      width = data.readUInt32BE(0);
      height = data.readUInt32BE(4);
      bitDepth = data[8];
      colorType = data[9];
      interlace = data[12];
    } else if (type === 'IDAT') {
      idatChunks.push(data);
    } else if (type === 'IEND') {
      break;
    }
  }
  if (bitDepth !== 8 || interlace !== 0) {
    throw new Error(`Unsupported PNG format (bitDepth=${bitDepth}, interlace=${interlace}) in ${filePath}`);
  }
  const bpp = CHANNELS_BY_COLOR_TYPE[colorType];
  if (!bpp) {
    throw new Error(`Unsupported PNG colorType=${colorType} in ${filePath}`);
  }
  return { width, height, bpp, colorType, idatChunks };
}

function applyPngFilter(filter, rawByte, neighbors, rowIndex) {
  const [a, b, c] = neighbors;
  if (filter === 0) return rawByte;
  if (filter === 1) return (rawByte + a) & MAX_BYTE_VALUE;
  if (filter === 2) return (rawByte + b) & MAX_BYTE_VALUE;
  if (filter === 3) return (rawByte + ((a + b) >> 1)) & MAX_BYTE_VALUE;
  if (filter === 4) return (rawByte + paeth(a, b, c)) & MAX_BYTE_VALUE;
  throw new Error(`Unknown PNG filter ${filter} at row ${rowIndex}`);
}

function unfilterScanlines(inflated, meta) {
  const stride = meta.width * meta.bpp;
  const pixels = new Uint8Array(meta.height * stride);
  for (let y = 0; y < meta.height; y += 1) {
    const srcStart = y * (stride + 1);
    const filter = inflated[srcStart];
    const rowOff = y * stride;
    const prevOff = (y - 1) * stride;
    for (let x = 0; x < stride; x += 1) {
      const a = x >= meta.bpp ? pixels[rowOff + x - meta.bpp] : 0;
      const b = y > 0 ? pixels[prevOff + x] : 0;
      const c = x >= meta.bpp && y > 0 ? pixels[prevOff + x - meta.bpp] : 0;
      pixels[rowOff + x] = applyPngFilter(filter, inflated[srcStart + 1 + x], [a, b, c], y);
    }
  }
  return pixels;
}

function decodePng(filePath) {
  const raw = fs.readFileSync(filePath);
  if (raw.length < 8 || !raw.subarray(0, 8).equals(PNG_SIGNATURE)) {
    throw new Error(`Invalid PNG signature: ${filePath}`);
  }
  const meta = readPngMetadata(raw, filePath);
  const inflated = zlib.inflateSync(Buffer.concat(meta.idatChunks));
  const pixels = unfilterScanlines(inflated, meta);
  return { width: meta.width, height: meta.height, bpp: meta.bpp, colorType: meta.colorType, pixels };
}

function encodeGrayscaleAsRgbPng(grayUint8, width, height, outPath) {
  const stride = width * 3 + 1;
  const raw = Buffer.alloc(stride * height);
  for (let y = 0; y < height; y += 1) {
    const rowStart = y * stride;
    raw[rowStart] = 0;
    for (let x = 0; x < width; x += 1) {
      const v = grayUint8[y * width + x];
      const px = rowStart + 1 + x * 3;
      raw[px] = v;
      raw[px + 1] = v;
      raw[px + 2] = v;
    }
  }
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8;
  ihdr[9] = 2;
  const compressed = zlib.deflateSync(raw, { level: 9 });
  const png = Buffer.concat([
    PNG_SIGNATURE,
    makeChunk('IHDR', ihdr),
    makeChunk('IDAT', compressed),
    makeChunk('IEND', Buffer.alloc(0)),
  ]);
  fs.mkdirSync(path.dirname(outPath), { recursive: true });
  fs.writeFileSync(outPath, png);
}

function extractLuminance(img) {
  const lum = new Float32Array(img.width * img.height);
  for (let i = 0; i < img.width * img.height; i += 1) {
    const p = i * img.bpp;
    if (img.colorType === 0 || img.colorType === 4) {
      lum[i] = img.pixels[p];
    } else {
      lum[i] = 0.299 * img.pixels[p] + 0.587 * img.pixels[p + 1] + 0.114 * img.pixels[p + 2];
    }
  }
  return lum;
}

function blurHorizontal(src, width, height, radius) {
  const dst = new Float32Array(width * height);
  const win = radius * 2 + 1;
  for (let y = 0; y < height; y += 1) {
    const row = y * width;
    let sum = 0;
    for (let k = -radius; k <= radius; k += 1) {
      sum += src[row + Math.max(0, Math.min(width - 1, k))];
    }
    for (let x = 0; x < width; x += 1) {
      dst[row + x] = sum / win;
      const outX = Math.max(0, Math.min(width - 1, x - radius));
      const inX = Math.max(0, Math.min(width - 1, x + radius + 1));
      sum += src[row + inX] - src[row + outX];
    }
  }
  return dst;
}

function blurVertical(src, width, height, radius) {
  const dst = new Float32Array(width * height);
  const win = radius * 2 + 1;
  for (let x = 0; x < width; x += 1) {
    let sum = 0;
    for (let k = -radius; k <= radius; k += 1) {
      sum += src[Math.max(0, Math.min(height - 1, k)) * width + x];
    }
    for (let y = 0; y < height; y += 1) {
      dst[y * width + x] = sum / win;
      const outY = Math.max(0, Math.min(height - 1, y - radius));
      const inY = Math.max(0, Math.min(height - 1, y + radius + 1));
      sum += src[inY * width + x] - src[outY * width + x];
    }
  }
  return dst;
}

function boxBlurPass(src, width, height, radius) {
  return blurVertical(blurHorizontal(src, width, height, radius), width, height, radius);
}

function highPassDelight(lum, width, height, radius = DEFAULT_BLUR_RADIUS) {
  let blurred = boxBlurPass(lum, width, height, radius);
  blurred = boxBlurPass(blurred, width, height, radius);
  blurred = boxBlurPass(blurred, width, height, radius);
  const out = new Float32Array(width * height);
  for (let i = 0; i < out.length; i += 1) {
    out[i] = lum[i] - blurred[i];
  }
  return out;
}

function blendFoldValue(primary, secondary, x, margin) {
  const t = 0.5 - 0.5 * Math.cos((Math.PI * x) / margin);
  const gain = 1.0 / Math.sqrt((1.0 - t) * (1.0 - t) + t * t);
  return ((1.0 - t) * primary + t * secondary) * gain;
}

function foldSeamlessToroidal(src, srcSize, outSize) {
  const margin = srcSize - outSize;
  const horiz = new Float32Array(srcSize * outSize);
  for (let y = 0; y < srcSize; y += 1) {
    const srcRow = y * srcSize;
    const dstRow = y * outSize;
    for (let x = 0; x < outSize; x += 1) {
      horiz[dstRow + x] = x < margin
        ? blendFoldValue(src[srcRow + x + outSize], src[srcRow + x], x, margin)
        : src[srcRow + x];
    }
  }
  const out = new Float32Array(outSize * outSize);
  for (let y = 0; y < outSize; y += 1) {
    const dstRow = y * outSize;
    for (let x = 0; x < outSize; x += 1) {
      out[dstRow + x] = y < margin
        ? blendFoldValue(horiz[(y + outSize) * outSize + x], horiz[y * outSize + x], y, margin)
        : horiz[y * outSize + x];
    }
  }
  return out;
}

function computeMeanAndStd(values) {
  let sum = 0;
  for (let i = 0; i < values.length; i += 1) sum += values[i];
  const mean = sum / values.length;
  let varSum = 0;
  for (let i = 0; i < values.length; i += 1) {
    const d = values[i] - mean;
    varSum += d * d;
  }
  return { mean, stdDev: Math.sqrt(varSum / values.length) };
}

function measureSeamStats(out, size) {
  const mid = Math.floor(size / 2);
  let lrEdgeDiff = 0;
  let tbEdgeDiff = 0;
  let interiorDiff = 0;
  let interiorCount = 0;
  for (let y = 0; y < size; y += 1) {
    lrEdgeDiff += Math.abs(out[y * size] - out[y * size + size - 1]);
    if (y > 0) {
      interiorDiff += Math.abs(out[y * size + mid] - out[(y - 1) * size + mid]);
      interiorCount += 1;
    }
  }
  for (let x = 0; x < size; x += 1) {
    tbEdgeDiff += Math.abs(out[x] - out[(size - 1) * size + x]);
    if (x > 0) {
      interiorDiff += Math.abs(out[mid * size + x] - out[mid * size + x - 1]);
      interiorCount += 1;
    }
  }
  return {
    lrSeamDiff: Number((lrEdgeDiff / size).toFixed(2)),
    tbSeamDiff: Number((tbEdgeDiff / size).toFixed(2)),
    interiorDiff: Number((interiorDiff / Math.max(interiorCount, 1)).toFixed(2)),
  };
}

function normalizeNeutralGray(field, size, targetStd = DEFAULT_TARGET_STD) {
  const { mean: meanRaw, stdDev: stdRaw } = computeMeanAndStd(field);
  const scale = targetStd / Math.max(stdRaw, 1e-4);
  const out = new Uint8Array(size * size);
  let minV = MAX_BYTE_VALUE;
  let maxV = 0;
  for (let i = 0; i < out.length; i += 1) {
    const v = Math.max(MIN_CLAMP_LUMA, Math.min(MAX_CLAMP_LUMA, Math.round(NEUTRAL_GRAY_MID + (field[i] - meanRaw) * scale)));
    out[i] = v;
    if (v < minV) minV = v;
    if (v > maxV) maxV = v;
  }
  const { mean: outMean, stdDev: outStd } = computeMeanAndStd(out);
  const seams = measureSeamStats(out, size);
  return {
    pixels: out,
    stats: {
      mean: Number(outMean.toFixed(2)),
      stdDev: Number(outStd.toFixed(2)),
      min: minV,
      max: maxV,
      ...seams,
    },
  };
}

function tile2x2(tile, size) {
  const big = size * 2;
  const out = new Uint8Array(big * big);
  for (let y = 0; y < big; y += 1) {
    const sy = y % size;
    for (let x = 0; x < big; x += 1) {
      out[y * big + x] = tile[sy * size + (x % size)];
    }
  }
  return out;
}

function parseCliArgs(args) {
  let defaultMargin = DEFAULT_MARGIN;
  const marginOverrides = new Map();
  const pairs = [];
  for (let i = 0; i < args.length; i += 1) {
    if (args[i] === '--margin' && args[i + 1]) {
      const [id, m] = args[i + 1].split('=');
      if (m) marginOverrides.set(id, Number(m));
      else defaultMargin = Number(id);
      i += 1;
    } else if (args[i].includes('=')) {
      const eq = args[i].indexOf('=');
      pairs.push([args[i].slice(0, eq), args[i].slice(eq + 1)]);
    }
  }
  return { defaultMargin, marginOverrides, pairs };
}

function main() {
  const { defaultMargin, marginOverrides, pairs } = parseCliArgs(process.argv.slice(2));
  if (pairs.length === 0) {
    console.error('Usage: node normalize-textures.mjs [--margin id=48] <id>=<rawPngPath> ...');
    process.exit(1);
  }
  const projectRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
  const outDir = path.join(projectRoot, ASSETS_DIR_NAME, 'textures');
  const verifyDir = path.join(projectRoot, ASSETS_DIR_NAME, 'textures_verify');
  const tmpDir = path.join(projectRoot, ASSETS_DIR_NAME, '.tmp_tex');
  fs.mkdirSync(tmpDir, { recursive: true });
  try {
    for (const [id, rawPath] of pairs) {
      const margin = marginOverrides.get(id) ?? defaultMargin;
      const srcSize = STANDARD_TILE_SIZE + margin;
      const tmpPng = path.join(tmpDir, `${id}_${srcSize}.png`);
      execFileSync('/usr/bin/sips', ['-s', 'format', 'png', '-z', String(srcSize), String(srcSize), rawPath, '--out', tmpPng], {
        stdio: 'pipe',
      });
      const decoded = decodePng(tmpPng);
      const highPassed = highPassDelight(extractLuminance(decoded), decoded.width, decoded.height, DEFAULT_BLUR_RADIUS);
      const seamless = foldSeamlessToroidal(highPassed, srcSize, STANDARD_TILE_SIZE);
      const { pixels, stats } = normalizeNeutralGray(seamless, STANDARD_TILE_SIZE, DEFAULT_TARGET_STD);
      encodeGrayscaleAsRgbPng(pixels, STANDARD_TILE_SIZE, STANDARD_TILE_SIZE, path.join(outDir, `${id}.png`));
      encodeGrayscaleAsRgbPng(tile2x2(pixels, STANDARD_TILE_SIZE), STANDARD_TILE_SIZE * 2, STANDARD_TILE_SIZE * 2, path.join(verifyDir, `verify_${id}_2x2.png`));
      console.log(
        `${id} (margin=${margin}): mean=${stats.mean} std=${stats.stdDev} [${stats.min}..${stats.max}] lrSeam=${stats.lrSeamDiff} tbSeam=${stats.tbSeamDiff} interior=${stats.interiorDiff}`,
      );
    }
  } finally {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  }
}

export {
  decodePng,
  encodeGrayscaleAsRgbPng,
  extractLuminance,
  highPassDelight,
  foldSeamlessToroidal,
  normalizeNeutralGray,
  tile2x2,
};

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main();
}
