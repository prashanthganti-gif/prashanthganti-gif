'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { spawn } = require('node:child_process');
const path = require('node:path');

async function start(t, project) {
  const child = spawn(process.execPath, ['server.js'], {
    cwd: path.join(__dirname, '..', 'projects', project),
    env: { ...process.env, HOST: '127.0.0.1', PORT: '0' },
    stdio: ['ignore', 'pipe', 'pipe']
  });
  t.after(() => child.kill());
  const url = await new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error('Server did not start')), 5000);
    let output = '';
    child.stdout.on('data', chunk => {
      output += chunk;
      const match = output.match(/http:\/\/127\.0\.0\.1:\d+/);
      if (match) { clearTimeout(timer); resolve(match[0]); }
    });
    child.once('error', error => { clearTimeout(timer); reject(error); });
    child.once('exit', code => { clearTimeout(timer); reject(new Error('Server exited: ' + code)); });
  });
  return url;
}

async function stream(t, url) {
  const response = await fetch(url + '/events', { signal: AbortSignal.timeout(7000) });
  assert.match(response.headers.get('content-type'), /text\/event-stream/);
  const reader = response.body.getReader();
  t.after(() => reader.cancel().catch(() => {}));
  let buffer = '';
  return async function readUntil(pattern) {
    while (!pattern.test(buffer)) {
      const { value, done } = await reader.read();
      if (done) throw new Error('Event stream closed unexpectedly');
      buffer += Buffer.from(value).toString('utf8');
    }
    const received = buffer;
    buffer = '';
    return received;
  };
}

test('Relay serves the interface and broadcasts messages to two clients', { timeout: 10000 }, async t => {
  const url = await start(t, 'live-chat');
  const page = await fetch(url);
  assert.equal(page.status, 200);
  assert.match(await page.text(), /Relay/);

  const client1 = await stream(t, url);
  const client2 = await stream(t, url);
  await client1(/event: history/);
  await client2(/event: history/);

  const response = await fetch(url + '/messages', {
    method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ name: 'Developer', message: 'Live test' })
  });
  assert.equal(response.status, 201);
  assert.equal((await response.json()).message, 'Live test');
  assert.match(await client1(/Live test/), /event: message/);
  assert.match(await client2(/Live test/), /event: message/);
  const invalid = await fetch(url + '/messages', {
    method: 'POST', body: JSON.stringify({ name: '', message: 'Invalid' })
  });
  assert.equal(invalid.status, 400);
});

test('System Pulse returns valid metrics and streams new samples', { timeout: 10000 }, async t => {
  const url = await start(t, 'system-pulse');
  const page = await fetch(url);
  assert.equal(page.status, 200);
  assert.match(await page.text(), /System Pulse/);

  const response = await fetch(url + '/metrics');
  assert.equal(response.status, 200);
  const metrics = await response.json();
  assert.ok(metrics.cpu >= 0 && metrics.cpu <= 100);
  assert.ok(metrics.memory >= 0 && metrics.memory <= 100);
  assert.ok(metrics.cores > 0);
  const events = await stream(t, url);
  const first = await events(/"cpu":/);
  const second = await events(/"cpu":/);
  assert.notEqual(first, second);
});
