'use strict';
const http = require('node:http');
const fs = require('node:fs');
const { randomUUID } = require('node:crypto');
const page = fs.readFileSync(__dirname + '/index.html');
const clients = new Set();
const history = [];
function event(res, type, data) {
  res.write('event: ' + type + '\ndata: ' + JSON.stringify(data) + '\n\n');
}
function broadcast(type, data) {
  for (const res of clients) event(res, type, data);
}
const server = http.createServer(async (req, res) => {
  const path = new URL(req.url, 'http://localhost').pathname;
  if (req.method === 'GET' && path === '/') {
    res.writeHead(200, {'Content-Type': 'text/html; charset=utf-8'});
    return res.end(page);
  }
  if (req.method === 'GET' && path === '/events') {
    res.writeHead(200, {'Content-Type':'text/event-stream','Cache-Control':'no-cache','Connection':'keep-alive'});
    clients.add(res);
    event(res, 'history', history);
    broadcast('presence', clients.size);
    res.on('close', () => { clients.delete(res); broadcast('presence', clients.size); });
    return;
  }
  if (req.method === 'POST' && path === '/messages') {
    let body = '';
    try {
      for await (const chunk of req) {
        body += chunk;
        if (Buffer.byteLength(body) > 4096) { res.writeHead(413); return res.end(); }
      }
      const { name, message } = JSON.parse(body);
      if (typeof name !== 'string' || typeof message !== 'string' || !name.trim() || !message.trim() || name.length > 30 || message.length > 500) {
        res.writeHead(400); return res.end('Invalid name or message');
      }
      const item = { id:randomUUID(), name:name.trim(), message:message.trim(), time:new Date().toISOString() };
      history.push(item);
      if (history.length > 100) history.shift();
      broadcast('message', item);
      res.writeHead(201, {'Content-Type':'application/json'}); return res.end(JSON.stringify(item));
    } catch { res.writeHead(400); return res.end('Invalid request'); }
  }
  res.writeHead(404); res.end('Not found');
});
const ping = setInterval(() => { for (const res of clients) res.write(': heartbeat\n\n'); }, 15000);
ping.unref();
const port = Number(process.env.PORT || 3000);
server.listen(port, process.env.HOST || '127.0.0.1', () => console.log('Live Chat: http://127.0.0.1:' + server.address().port));
