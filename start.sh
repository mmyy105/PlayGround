#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
PROJECT_DIR="$(pwd)"
PORT="${PORT:-3000}"
[[ "$PORT" =~ ^[0-9]+$ ]] || { echo "PORT must be a number" >&2; exit 1; }

/usr/bin/time -p node --input-type=module - "$PROJECT_DIR" "$PORT" <<'NODE'
import fs from 'node:fs'
import path from 'node:path'
const project = path.resolve(process.argv[2])
const out = path.join(project, 'dist')
const source = path.join(project, 'index.html')
if (!fs.existsSync(source)) throw new Error(`Missing game source: ${source}`)
fs.mkdirSync(out, { recursive: true })
let html = fs.readFileSync(source, 'utf8')
if (!html.includes('function drawFlower(')) {
  const anchor = 'function drawTree(x,y)'
  if (!html.includes(anchor)) throw new Error('Cannot build: drawTree insertion point is missing')
  const flower = "function drawFlower(x,y,color){ctx.fillStyle='#427846';ctx.fillRect(x+14,y+17,3,13);ctx.fillStyle=color;ctx.beginPath();ctx.arc(x+15,y+13,4,0,Math.PI*2);ctx.arc(x+10,y+16,3,0,Math.PI*2);ctx.arc(x+20,y+16,3,0,Math.PI*2);ctx.fill();ctx.fillStyle='#f6c84b';ctx.fillRect(x+14,y+12,3,3)}\n"
  html = html.replace(anchor, flower + anchor)
}
html = html.replaceAll('e.prevent();keys[k]=true', 'e.preventDefault();keys[k]=true')
fs.writeFileSync(path.join(out, 'index.html'), html)
const deployment = '/home/runner/work/_temp/omgithub-web/deployment-output.json'
fs.mkdirSync(path.dirname(deployment), { recursive: true })
fs.writeFileSync(deployment, JSON.stringify({ project, directory: out }) + '\n')
console.log(`Built static game in ${out}`)
NODE

# No third-party runtime dependencies are required for this static HTML game.
/usr/bin/time -p node --input-type=module - "$PROJECT_DIR/dist" "$PORT" <<'NODE'
import http from 'node:http'
import fs from 'node:fs'
import path from 'node:path'
const root = path.resolve(process.argv[2])
const port = Number(process.argv[3])
const types = { '.html': 'text/html; charset=utf-8', '.css': 'text/css; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.png': 'image/png', '.jpg': 'image/jpeg', '.svg': 'image/svg+xml' }
http.createServer((req, res) => {
  let pathname
  try { pathname = decodeURIComponent(new URL(req.url, 'http://localhost').pathname) } catch { res.writeHead(400).end('Bad request'); return }
  const candidate = path.resolve(root, `.${pathname === '/' ? '/index.html' : pathname}`)
  if (!candidate.startsWith(root + path.sep) && candidate !== path.join(root, 'index.html')) { res.writeHead(403).end('Forbidden'); return }
  fs.stat(candidate, (statError, stat) => {
    const file = statError || !stat.isFile() ? path.join(root, 'index.html') : candidate
    fs.readFile(file, (error, data) => {
      if (error) { res.writeHead(404).end('Not found'); return }
      res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-store' })
      res.end(data)
    })
  })
}).listen(port, '0.0.0.0', () => console.log(`Verdant Quest serving ${root} on port ${port}`))
NODE
