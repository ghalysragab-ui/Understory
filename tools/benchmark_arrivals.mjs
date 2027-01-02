// Browser-only wildlife startup comparison. Never rewrites an export.
// Requires Chromium and playwright-core. See docs/VERIFY.md.
import { createRequire } from 'node:module'
import { createServer } from 'node:http'
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs'
import { join } from 'node:path'
import { strict as assert } from 'node:assert'
import { createHash } from 'node:crypto'

const { chromium } = createRequire(import.meta.url)('playwright-core')
const [previous, updated, output, ...seeds] = process.argv.slice(2)
if (!output) throw new Error('Provide previous and updated Web directories, output directory, and optional seeds')
const frames = Number(process.env.TITLE_FRAMES || 22)
const runs = seeds.length ? seeds.map(Number) : [61283, 61283, 61283]
assert(Number.isInteger(frames) && frames >= 2 && runs.every(Number.isSafeInteger))
mkdirSync(output, { recursive: true })

// Pass the normal engine and data to Godot. Supply the two test files and
// override only the initial scene in the temporary browser filesystem.
const home = `<!doctype html><style>body{margin:0}</style>
<canvas id="canvas" width="640" height="360"></canvas><script src="index.js"></script><script>
const params = new URLSearchParams(location.search)
window.benchSeed = Number(params.get('seed'))
window.benchFrames = Number(params.get('frames'))
const engine = new Engine({ executable: 'index', canvas: document.querySelector('canvas') })
const files = ['probe.tscn', 'probe.gd', 'override.cfg', 'index.pck']
Promise.all([engine.init('index'), ...files.map(f => engine.preloadFile(f, '/tmp/' + f))])
  .then(() => engine.start({ args: ['--main-pack', '/tmp/index.pck', '--fixed-fps', '30'] }))
  .catch(e => console.error(e))
</script>`
const probe = `[gd_scene format=3]
[ext_resource type="Script" path="/tmp/probe.gd" id="1"]
[node name="BrowserReplay" type="Node"]
script = ExtResource("1")`
const assets = new Map([
  ['/', ['text/html', home]],
  ['/override.cfg', ['text/plain', '[application]\nrun/main_scene="/tmp/probe.tscn"\n']],
  ['/probe.tscn', ['text/plain', probe]],
  ['/probe.gd', ['text/plain', readFileSync(new URL('../tests/browser_arrivals.gd', import.meta.url))]],
])
const types = {
  'index.js': 'text/javascript', 'index.wasm': 'application/wasm',
  'index.audio.worklet.js': 'text/javascript', 'index.audio.position.worklet.js': 'text/javascript',
}
for (const [name, type] of Object.entries(types)) {
  const content = readFileSync(join(previous, name))
  assert(content.equals(readFileSync(join(updated, name))), 'Engine changed: ' + name)
  assets.set('/' + name, [type, content])
}
assets.set('/favicon.ico', ['image/png', readFileSync(join(updated, 'index.icon.png'))])
const packs = { previous: readFileSync(join(previous, 'index.pck')), updated: readFileSync(join(updated, 'index.pck')) }
const server = createServer((req, res) => {
  const entry = assets.get(req.url.split('?')[0])
  if (!entry) return res.writeHead(404).end()
  res.writeHead(200, { 'Content-Type': entry[0], 'Cache-Control': 'no-store' })
  res.end(entry[1])
})
await new Promise(resolve => server.listen(0, '127.0.0.1', resolve))
const url = 'http://127.0.0.1:' + server.address().port

async function measure(which, seed, pair) {
  const data = packs[which]
  assets.set('/index.pck', ['application/octet-stream', data])
  const browser = await chromium.launch({
    executablePath: process.env.CHROMIUM || '/usr/bin/chromium', headless: false,
    args: ['--enable-gpu', '--ignore-gpu-blocklist', '--use-gl=angle', '--use-angle=gl', '--disable-dev-shm-usage'],
  })
  try {
    const page = await browser.newPage({ viewport: { width: 640, height: 360 } })
    let ready = false, result, failure, setup
    page.on('pageerror', error => { failure = error })
    page.on('console', msg => {
      const t = msg.text()
      if (/^(READY |FIRST |ENTER )/.test(t)) console.log(which, t)
      if (msg.type() === 'error') failure = new Error(t)
      if (t.startsWith('READY ')) setup = Number(t.split(' ').at(-1))
      if (t.startsWith('ENTER ')) ready = true
      if (t.startsWith('RESULT ')) result = JSON.parse(t.slice(7))
    })
    await page.goto(url + '/?seed=' + seed + '&frames=' + frames)
    const limit = Date.now() + 210000
    let confirmed = false
    while (!result && !failure && Date.now() < limit) {
      if (ready && !confirmed) {
        confirmed = true
        await page.keyboard.press('Enter')
      }
      await page.waitForTimeout(50)
    }
    if (failure) throw failure
    assert(confirmed && result && result.seed === seed && result.active > 0, 'No valid Web replay')
    assert(result.first_draw_us > 0 && result.handoff_us > 0 && result.wild_us.length === 8)
    const renderer = await page.evaluate(() => {
      if (!document.pointerLockElement) throw new Error('No pointer lock')
      const gl = document.querySelector('canvas').getContext('webgl2')
      const ext = gl.getExtension('WEBGL_debug_renderer_info')
      return gl.getParameter(ext ? ext.UNMASKED_RENDERER_WEBGL : gl.RENDERER)
    })
    const row = { pair, which, chromium: browser.version(), renderer, frames, setup_us: setup,
      sha256: createHash('sha256').update(data).digest('hex'), ...result }
    const path = join(output, pair + '-' + which)
    writeFileSync(path + '.json', JSON.stringify(row, null, 2) + '\n')
    await page.screenshot({ path: path + '.png', timeout: 90000 })
    if (failure) throw failure
    console.log(pair, which, 'seed', seed, 'active', row.active, 'prepared', row.prepared,
      'wildlife ms', row.wild_us[0] / 1000, 'first draw ms', row.first_draw_us / 1000)
    return row
  } finally {
    await browser.close()
  }
}

try {
  for (const [i, seed] of runs.entries()) {
    const order = i % 2 ? ['updated', 'previous'] : ['previous', 'updated']
    const first = await measure(order[0], seed, i + 1)
    const second = await measure(order[1], seed, i + 1)
    for (const key of ['active', 'state', 'poses', 'renderer', 'chromium']) {
      assert.equal(first[key], second[key], 'Mismatch in ' + key)
    }
  }
} finally {
  server.close()
}
