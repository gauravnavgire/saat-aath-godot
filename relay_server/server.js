const http = require("http");
const { WebSocketServer, WebSocket } = require("ws");

const PORT = Number(process.env.PORT || 8910);

// rooms: Map<roomCode, { password: string, host: WebSocket, client: WebSocket | null, createdAt: number }>
const rooms = new Map();

function generateRoomCode() {
  const chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  let code = "";
  for (let i = 0; i < 6; i++) {
    code += chars[Math.floor(Math.random() * chars.length)];
  }
  return rooms.has(code) ? generateRoomCode() : code;
}

function sendJson(ws, obj) {
  if (ws && ws.readyState === WebSocket.OPEN) {
    ws.send(JSON.stringify(obj));
  }
}

const server = http.createServer((req, res) => {
  res.writeHead(200, { "Content-Type": "text/plain" });
  res.end("Saat-Aath (7-8) WebSocket Relay OK\n");
});

const wss = new WebSocketServer({ server });

wss.on("connection", (ws) => {
  ws._roomCode = null;
  ws._role = null; // "host" | "client"

  ws.on("message", (data, isBinary) => {
    // Forward raw Godot multiplayer binary packets between host (peer 1) and client (peer 2)
    if (isBinary) {
      const room = rooms.get(ws._roomCode);
      if (!room) return;
      const target = ws._role === "host" ? room.client : room.host;
      if (target && target.readyState === WebSocket.OPEN) {
        target.send(data, { binary: true });
      }
      return;
    }

    // Handle JSON control messages
    let msg;
    try {
      msg = JSON.parse(data.toString("utf8"));
    } catch {
      return;
    }

    if (msg.type === "create") {
      const password = String(msg.password || "").trim();
      const requestedCode = String(msg.roomCode || "").trim().toUpperCase();
      const roomCode = requestedCode && !rooms.has(requestedCode) ? requestedCode : generateRoomCode();

      rooms.set(roomCode, {
        password,
        host: ws,
        client: null,
        createdAt: Date.now(),
      });
      ws._roomCode = roomCode;
      ws._role = "host";

      sendJson(ws, { type: "created", roomCode });
    } else if (msg.type === "join") {
      const roomCode = String(msg.roomCode || "").trim().toUpperCase();
      const password = String(msg.password || "").trim();
      const room = rooms.get(roomCode);

      if (!room || room.host.readyState !== WebSocket.OPEN) {
        sendJson(ws, { type: "error", reason: "Room not found or host disconnected." });
        return;
      }
      if (room.client && room.client.readyState === WebSocket.OPEN) {
        sendJson(ws, { type: "error", reason: "Room is already full (2/2 players)." });
        return;
      }
      if (room.password !== password) {
        sendJson(ws, { type: "error", reason: "Incorrect room password." });
        return;
      }

      room.client = ws;
      ws._roomCode = roomCode;
      ws._role = "client";

      sendJson(ws, { type: "joined", roomCode, peerId: 2 });
      sendJson(room.host, { type: "peer_connected", peerId: 2 });
    }
  });

  ws.on("close", () => {
    const code = ws._roomCode;
    if (!code) return;
    const room = rooms.get(code);
    if (!room) return;

    if (ws._role === "host") {
      if (room.client && room.client.readyState === WebSocket.OPEN) {
        sendJson(room.client, { type: "peer_disconnected", peerId: 1 });
        room.client.close();
      }
      rooms.delete(code);
    } else if (ws._role === "client") {
      room.client = null;
      if (room.host && room.host.readyState === WebSocket.OPEN) {
        sendJson(room.host, { type: "peer_disconnected", peerId: 2 });
      }
    }
  });
});

server.listen(PORT, () => {
  console.log(`Saat-Aath WebSocket Relay listening on port ${PORT}`);
});
