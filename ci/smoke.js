'use strict';
const assert = require('assert');
const crypto = require('crypto');
const zlib = require('zlib');
const fs = require('fs');
const os = require('os');
const http = require('http');
const { Worker } = require('worker_threads');

assert.strictEqual(process.platform, 'openharmony', 'platform');
assert.strictEqual(process.arch, process.env.EXPECTED_ARCH || 'x64', 'arch');
assert.ok(process.versions.node, 'node version');
assert.ok(process.versions.v8, 'v8 version');

assert.strictEqual(
  crypto.createHash('sha256').update('abc').digest('hex'),
  'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
  'sha256');
assert.strictEqual(crypto.randomBytes(16).length, 16, 'randomBytes');
assert.strictEqual(zlib.gunzipSync(zlib.gzipSync('harmony')).toString(), 'harmony', 'zlib');
assert.ok(typeof Intl.DateTimeFormat === 'function', 'icu');
assert.strictEqual(new Intl.NumberFormat('de-DE').format(1234.5), '1.234,5', 'icu number');
assert.ok(os.cpus().length > 0, 'os.cpus');
assert.ok(os.totalmem() > 0, 'os.totalmem');

const tmp = '/tmp/ohos-node-smoke.txt';
fs.writeFileSync(tmp, 'freedom');
assert.strictEqual(fs.readFileSync(tmp, 'utf8'), 'freedom', 'fs');

const wasm = new WebAssembly.Module(new Uint8Array([0, 97, 115, 109, 1, 0, 0, 0]));
assert.ok(wasm instanceof WebAssembly.Module, 'wasm');

(async () => {
  const server = http.createServer((req, res) => res.end('ok'));
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const port = server.address().port;
  const body = await (await fetch(`http://127.0.0.1:${port}/`)).text();
  assert.strictEqual(body, 'ok', 'http+fetch');

  const worker = new Worker(
    "const {parentPort}=require('node:worker_threads'); parentPort.postMessage(1+1)",
    { eval: true });
  const value = await new Promise((resolve, reject) => {
    worker.on('message', resolve);
    worker.on('error', reject);
  });
  assert.strictEqual(value, 2, 'worker_threads');
  await worker.terminate();
  server.close();

  console.log(`SMOKE_OK node=${process.version} platform=${process.platform} arch=${process.arch}`);
})().catch((err) => {
  console.error(err);
  process.exit(1);
});
