// Serves build/web locally with Brotli or gzip. Usage: node tools/web/serve.mjs [port] [folder]
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { fileURLToPath } from 'node:url';

const root = path.resolve(process.argv[3] ?? path.join(path.dirname(fileURLToPath(import.meta.url)), '../../build/web'));
const port = Number(process.argv[2] ?? 8060);
const types = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.wasm': 'application/wasm',
  '.pck': 'application/octet-stream', '.png': 'image/png', '.svg': 'image/svg+xml',
  '.json': 'application/json', '.ico': 'image/x-icon',
};
const cache = new Map();

function encode(file, accept) {
  const enc = /\bbr\b/.test(accept) ? 'br' : /\bgzip\b/.test(accept) ? 'gzip' : '';
  const key = `${enc}:${file}:${fs.statSync(file).mtimeMs}`;
  if (!cache.has(key)) {
    const raw = fs.readFileSync(file);
    const body = enc === 'br'
      ? zlib.brotliCompressSync(raw, { params: { [zlib.constants.BROTLI_PARAM_QUALITY]: 5 } })
      : enc === 'gzip' ? zlib.gzipSync(raw) : raw;
    cache.set(key, { body, enc });
  }
  return cache.get(key);
}

http.createServer((req, res) => {
  const name = decodeURIComponent(new URL(req.url, 'http://x').pathname);
  const file = path.join(root, name === '/' ? 'index.html' : name);
  if (!file.startsWith(root + path.sep) || !fs.existsSync(file) || !fs.statSync(file).isFile()) {
    res.writeHead(404).end('Not found');
    return;
  }
  const { body, enc } = encode(file, req.headers['accept-encoding'] ?? '');
  const headers = {
    'Content-Type': types[path.extname(file)] ?? 'application/octet-stream',
    'Content-Length': body.length, 'Cache-Control': 'no-cache', Vary: 'Accept-Encoding',
  };
  if (enc) headers['Content-Encoding'] = enc;
  res.writeHead(200, headers).end(body);
}).listen(port, '127.0.0.1', () => console.log(`Ice Suffering: http://localhost:${port}`));
