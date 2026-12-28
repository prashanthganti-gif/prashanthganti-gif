# System Pulse — Real-time system monitor

A responsive dashboard for tracking the host machine's CPU utilization, memory usage and uptime. Metrics come directly from Node.js's standard OS module and stream to the browser once a second.

## Run

Requires Node.js 18 or later.

```sh
node server.js
```

Open http://127.0.0.1:3001. No npm packages or API keys are required.

## Features

- Live CPU and memory percentages
- 60-sample performance history chart
- System uptime, logical core count and available RAM
- JSON endpoint at `GET /metrics` and SSE stream at `GET /events`

CPU utilization is calculated from changes in cumulative CPU times. Metrics represent the machine running Node.js, which may be a VM or container. The default bind address is loopback; do not expose host metrics publicly without access controls.
