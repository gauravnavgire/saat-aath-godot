# Saat-Aath (7-8) WebSocket Relay Server

A tiny Node.js WebSocket relay that lets two players **host and join directly inside itch.io (Web)** or Desktop using a **Room Code** + **Password**, without port-forwarding or `cloudflared`.

## Local Testing
```bash
cd relay_server
npm install
npm start
# Listening on ws://localhost:8910
```

## Free Cloud Deployment (Render.com / Railway / Fly.io)
1. Push this repo to GitHub (already done).
2. On [Render.com](https://render.com), click **New → Web Service**, connect `gauravnavgire/saat-aath-godot`, set **Root Directory** to `relay_server`, **Build Command** to `npm install`, **Start Command** to `npm start`, and choose the **Free** plan.
3. Once deployed, Render gives you an HTTPS URL like `https://saat-aath-relay.onrender.com`.
4. Use `wss://saat-aath-relay.onrender.com` as your Relay URL in `NetworkManager.DEFAULT_RELAY_URL` (in `scripts/core/network_manager.gd`) or paste it into the **Relay URL** box in the game's **2 Player (Online)** menu!
