'use strict';
const http = require('node:http');
const os = require('node:os');
const fs = require('node:fs');
const page = fs.readFileSync(__dirname + '/index.html');
const clients = new Set();
function cpuTotals() {
  return os.cpus().reduce((acc, cpu) => {
    acc.idle += cpu.times.idle;
    acc.total += Object.values(cpu.times).reduce((a,b)=>a+b,0);
    return acc;
  }, {idle:0,total:0});
}
let last = cpuTotals(), current;
function sample() {
  const next = cpuTotals(), elapsed = next.total-last.total;
  const cpu = elapsed > 0 ? Math.max(0, Math.min(100, 100*(1-(next.idle-last.idle)/elapsed))) : 0;
  last = next;
  return { time:new Date().toISOString(), cpu:Number(cpu.toFixed(1)), memory:Number((100*(1-os.freemem()/os.totalmem())).toFixed(1)), totalRam:os.totalmem(), freeRam:os.freemem(), uptime:os.uptime(), cores:os.cpus().length };
}
current = sample();
const interval = setInterval(()=>{
  current = sample();
  for (const res of clients) res.write('data: '+JSON.stringify(current)+'\n\n');
},1000);
interval.unref();
const server = http.createServer((req,res)=>{
  const path = new URL(req.url,'http://localhost').pathname;
  if(req.method==='GET' && path==='/'){
    res.writeHead(200,{'Content-Type':'text/html; charset=utf-8'});return res.end(page);
  }
  if(req.method==='GET' && path==='/metrics'){
    res.writeHead(200,{'Content-Type':'application/json','Cache-Control':'no-cache'});return res.end(JSON.stringify(current));
  }
  if(req.method==='GET' && path==='/events'){
    res.writeHead(200,{'Content-Type':'text/event-stream','Cache-Control':'no-cache','Connection':'keep-alive'});
    clients.add(res);res.write('data: '+JSON.stringify(current)+'\n\n');
    res.on('close',()=>clients.delete(res));return;
  }
  res.writeHead(404);res.end('Not found');
});
server.listen(Number(process.env.PORT||3001),process.env.HOST||'127.0.0.1',()=>console.log('System Pulse: http://127.0.0.1:'+server.address().port));
