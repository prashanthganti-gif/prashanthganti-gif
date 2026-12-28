# Relay — Real-time chat

A small, dependency-free Node.js chat application. Open two browser tabs and messages arrive instantly via Server-Sent Events (SSE), without a manual refresh.

## Features

- Live messages, online connection count and automatic reconnection
- Server-side validation and a bounded 100-message history
- Responsive interface; message text is rendered safely as text

## Run

Requires Node.js 18 or later.

```sh
node server.js
```

Visit http://127.0.0.1:3000 in two tabs. Enter different names and send messages.

## Architecture

`POST /messages` validates and broadcasts messages. `GET /events` streams history, presence and new messages to connected browsers. History is stored in memory and resets on restart.

This is a local learning/demo project, not a production messaging service. Authentication, persistence, rate limiting and moderation would be needed before public deployment. The default bind address is loopback.
