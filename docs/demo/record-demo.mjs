// Records the Loot Generator demo video, its poster and the README GIF with Playwright.
//
// With the backend (http://localhost:3000) and frontend (http://localhost:5173) running:
//   cd docs/demo
//   npm run setup     # once: Playwright, its Chromium and ffmpeg
//   npm run record    # about 2 minutes; writes out/tour.mp4, out/tour-poster.jpg and out/tour.gif
// Then copy the mp4 and poster to frontend/public/ and the GIF to docs/screenshots/.
//
// Recording needs a fast machine. If it stutters inside WSL, copy this folder to Windows and run it there;
// it still reaches the servers through localhost.
//
// It signs in (or signs up) a local demo account, resets that account's folders to demo data, rolls
// loot until a good set turns up, then walks the shot list with a fake cursor, captions and zoom-ins.
// The video is 1280x800 to match the 16:10 player on the login page.

import { chromium, request } from 'playwright'
import ffmpegPath from 'ffmpeg-static'
import { execFile } from 'node:child_process'
import { promisify } from 'node:util'
import fs from 'node:fs'
import path from 'node:path'

const APP = process.env.APP_URL ?? 'http://localhost:5173'
const API = process.env.API_URL ?? 'http://localhost:3000'
// A throwaway account that only exists in the local dev database. Its email shows in the account menu.
const EMAIL = process.env.DEMO_EMAIL ?? 'demo.dm@example.com'
const PASSWORD = process.env.DEMO_PASSWORD ?? 'local-demo-only'
const W = 1280
const H = 800
const OUT = path.resolve('out')

const FOLDER = 'Goblin Camp' // where the video saves things
const OTHER_FOLDERS = ['Cursed Items', "Dragon's Hoard"]
const SEARCH = 'lantern'
const CUSTOM = {
  name: 'Spoon of Second Helpings',
  type: 'Wondrous',
  description: 'Once a day, it refills any bowl it stirs, but always with soup.',
}

const ROLLS_TO_TRY = 60
// Effects that show the idea off best, matched against an item's name and effect. Edit to taste.
const FAVORITES = [
  /freeze for just as long/i, /horse/i, /animal skeleton/i, /prop sword/i, /spring snakes/i, /kitchenware/i,
  /fires whatever/i, /late-night-radio/i, /into a pig/i, /ferryman/i, /never normally burn/i, /isn't there/i,
  /figuratively/i, /seed and some gold/i, /shaped like an ear/i, /like a pancake/i, /impossibly lucky/i,
  /random outfit/i, /good job/i, /good lighting/i, /stage prop/i, /welded/i, /gossip/i, /mountaintops/i,
]
const SKIP = [/underwear/i, /DM gets to pick/i, /counts into the negatives/i]

const sleep = (ms) => new Promise((r) => setTimeout(r, ms))

// ---------------------------------------------------------------- demo data
async function signIn(api) {
  let res = await api.post('/api/session', { data: { email: EMAIL, password: PASSWORD } })
  if (res.status() === 401) {
    res = await api.post('/api/users', { data: { user: { email: EMAIL, password: PASSWORD } } })
  }
  if (!res.ok()) throw new Error(`Could not sign the demo account in: ${res.status()} ${await res.text()}`)
}

const isFavorite = (item) => FAVORITES.some((f) => f.test(`${item.name} ${item.description}`))

// The two neighbours in a row that are best to zoom in on: favourites, short enough to read together
function bestPair(items, starts) {
  let best = { score: -Infinity }
  for (const i of starts) {
    const two = [items[i], items[i + 1]]
    const length = two[0].description.length + two[1].description.length
    let score = 5 * two.filter(isFavorite).length - Math.max(0, length - 170) / 20
    if (two[0].item_type !== two[1].item_type) score += 1
    if (score > best.score) best = { score, pair: [i, i + 1] }
  }
  return best
}

// Rolls a lot of loot with the real generator and keeps the best set, with one pair of items to zoom in
// on from each row. The rest are returned too, for filling the folders.
async function pickRoll(api) {
  const pool = []
  while (pool.length < ROLLS_TO_TRY) {
    const batch = await Promise.all(
      Array.from({ length: 4 }, async () => (await (await api.post('/api/generate', { data: { mode: 'classic' } })).json()).items),
    )
    pool.push(...batch)
  }
  const usable = pool.filter((items) => {
    const effects = new Set(items.map((i) => i.description))
    return items.length === 8 && effects.size === 8 && !items.some((i) => SKIP.some((s) => s.test(i.description)))
  })
  if (!usable.length) throw new Error('No good rolls: raise ROLLS_TO_TRY or trim SKIP')
  const [best] = usable
    .map((items) => {
      const rows = [bestPair(items, [0, 1, 2]), bestPair(items, [4, 5, 6])]
      return { items, pairs: rows.map((r) => r.pair), score: 2 * (rows[0].score + rows[1].score) + items.filter(isFavorite).length }
    })
    .sort((a, b) => b.score - a.score)
  // Leave out this roll's effects, so the folders don't repeat them
  const seen = new Set(best.items.map((i) => i.description))
  return { roll: best, spare: usable.flat().filter((i) => !seen.has(i.description)) }
}

// Resets the demo account's folders and fills them with rolled items, no effect twice
async function seedFolders(api, spare) {
  for (const f of await (await api.get('/api/folders')).json()) await api.delete(`/api/folders/${f.id}`)

  const used = new Set()
  const take = (count) => {
    const picked = []
    for (const item of [...spare].sort((a, b) => isFavorite(b) - isFavorite(a))) {
      if (picked.length === count) break
      if (used.has(item.description) || item.description.length > 130) continue
      used.add(item.description)
      picked.push(item)
    }
    return picked
  }
  for (const name of [FOLDER, ...OTHER_FOLDERS]) {
    const folder = await (await api.post('/api/folders', { data: { folder: { name } } })).json()
    // The video saves one more to FOLDER before opening it, which makes two full rows
    for (const item of take(name === FOLDER ? 5 : 4)) await api.post(`/api/folders/${folder.id}/items`, { data: { item } })
  }
}

// ---------------------------------------------------------- page overlays
// A fake cursor, captions, a title card and a zoom helper, injected into every page.
// They live on <html>, outside <body>, so the zoom (a transform on <body>) leaves them alone.
const overlayScript = () => {
  const css = `
    #__vue-devtools-container__, #vue-inspector-container, .vue-devtools__anchor, [data-v-inspector] { display: none !important; }
    /* The app reserves room for a scrollbar, which records as an empty strip on the right */
    html { scrollbar-gutter: auto !important; scrollbar-width: none !important; }
    /* Chrome can drop the last screen update before a still moment; this invisible ticker keeps frames coming */
    #demo-tick { position: fixed; z-index: 2147483647; right: 0; bottom: 0; width: 2px; height: 2px; background: #888;
      pointer-events: none; animation: demo-tick 1s steps(15) infinite; }
    @keyframes demo-tick { from { opacity: .01 } to { opacity: .04 } }
    #demo-cursor { position: fixed; z-index: 2147483647; left: 0; top: 0; width: 22px; height: 22px;
      pointer-events: none; transition: opacity .3s; filter: drop-shadow(0 1px 2px rgba(0,0,0,.35)); }
    #demo-cursor.hidden { opacity: 0; }
    .demo-ripple { position: fixed; z-index: 2147483646; width: 36px; height: 36px; margin: -18px 0 0 -18px;
      border-radius: 50%; background: rgba(59,130,246,.35); pointer-events: none; animation: demo-ripple .5s ease-out forwards; }
    @keyframes demo-ripple { from { transform: scale(.3); opacity: 1 } to { transform: scale(1.6); opacity: 0 } }
    #demo-caption { position: fixed; z-index: 2147483645; left: 32px; bottom: 32px; padding: 12px 20px 12px 16px;
      display: flex; align-items: center; gap: 12px; border-radius: 14px; background: rgba(15,23,42,.88); color: #fff;
      font: 600 20px/1.2 Inter, system-ui, -apple-system, "Segoe UI", sans-serif; box-shadow: 0 10px 30px rgba(0,0,0,.25);
      opacity: 0; transform: translateY(12px); transition: opacity .4s, transform .4s; pointer-events: none; }
    #demo-caption.show { opacity: 1; transform: none; }
    #demo-caption .num { display: grid; place-items: center; width: 30px; height: 30px; border-radius: 50%;
      background: #3b82f6; font-size: 16px; }
    #demo-caption .sub { display: block; margin-top: 3px; font-weight: 400; font-size: 15px; opacity: .8; }
    #demo-title { position: fixed; z-index: 2147483644; inset: 0; display: grid; place-items: center; text-align: center;
      background: radial-gradient(circle at 50% 40%, #1e3a8a, #0f172a 70%); color: #fff;
      font-family: Inter, system-ui, -apple-system, "Segoe UI", sans-serif; transition: opacity .7s; }
    #demo-title.gone { opacity: 0; pointer-events: none; }
    #demo-title img { width: 114px; height: 114px; image-rendering: pixelated; }
    #demo-title h1 { margin: 18px 0 8px; font-size: 52px; letter-spacing: -.02em; }
    #demo-title p { margin: 0; font-size: 22px; opacity: .8; }
    body.demo-zoom { transition: transform .8s cubic-bezier(.45,0,.2,1); transform-origin: 0 0; }`
  const install = () => {
    if (document.getElementById('demo-style')) return
    const style = Object.assign(document.createElement('style'), { id: 'demo-style', textContent: css })
    document.documentElement.appendChild(style)
    document.documentElement.appendChild(Object.assign(document.createElement('div'), { id: 'demo-tick' }))
    const cursor = document.createElement('div')
    cursor.id = 'demo-cursor'
    cursor.innerHTML = `<svg viewBox="0 0 24 24" width="22" height="22"><path d="M3 2l7.5 19 2.6-7.9L21 10.5z"
      fill="#fff" stroke="#111" stroke-width="1.6" stroke-linejoin="round"/></svg>`
    const pos = JSON.parse(sessionStorage.getItem('demo-cursor') ?? '[640,400]')
    cursor.style.transform = `translate(${pos[0] - 3}px, ${pos[1] - 2}px)`
    document.documentElement.appendChild(cursor)
    addEventListener('mousemove', (e) => {
      cursor.style.transform = `translate(${e.clientX - 3}px, ${e.clientY - 2}px)`
      sessionStorage.setItem('demo-cursor', JSON.stringify([e.clientX, e.clientY]))
    }, true)
    addEventListener('mousedown', (e) => {
      const r = Object.assign(document.createElement('div'), { className: 'demo-ripple' })
      r.style.left = e.clientX + 'px'
      r.style.top = e.clientY + 'px'
      document.documentElement.appendChild(r)
      setTimeout(() => r.remove(), 600)
    }, true)
  }
  if (document.documentElement) install()
  document.addEventListener('DOMContentLoaded', install)

  window.demo = {
    caption(num, text, sub) {
      let el = document.getElementById('demo-caption')
      if (!el) {
        el = Object.assign(document.createElement('div'), { id: 'demo-caption' })
        document.documentElement.appendChild(el)
      }
      el.innerHTML = `<span class="num">${num}</span><span>${text}${sub ? `<span class="sub">${sub}</span>` : ''}</span>`
      requestAnimationFrame(() => el.classList.add('show'))
    },
    hideCaption() { document.getElementById('demo-caption')?.classList.remove('show') },
    title(logo, heading, sub) {
      const el = Object.assign(document.createElement('div'), { id: 'demo-title' })
      el.innerHTML = `<div><img src="${logo}" alt=""><h1>${heading}</h1><p>${sub}</p></div>`
      document.documentElement.appendChild(el)
    },
    hideTitle() { document.getElementById('demo-title')?.classList.add('gone') },
    // Zoom so the given viewport rectangle is centred, without showing past the page edges
    zoom(rect, scale) {
      const b = document.body
      b.classList.add('demo-zoom')
      document.getElementById('demo-cursor')?.classList.add('hidden')
      const W = innerWidth, H = innerHeight
      const cx = rect.x + rect.width / 2, cy = rect.y + rect.height / 2
      let tx = W / 2 - scale * cx, ty = H / 2 - scale * cy
      tx = Math.min(0, Math.max(W - scale * W, tx))
      ty = Math.min(0, Math.max(H - scale * H, ty))
      b.style.transform = `translate(${tx}px, ${ty}px) scale(${scale})`
    },
    unzoom() {
      document.body.style.transform = 'none'
      setTimeout(() => document.getElementById('demo-cursor')?.classList.remove('hidden'), 500)
    },
  }
}

// ------------------------------------------------------------------ actions
let page
let cursor = { x: 640, y: 400 }

async function moveTo(locator) {
  await locator.waitFor({ state: 'visible' })
  await locator.scrollIntoViewIfNeeded()
  const box = await locator.boundingBox()
  const x = box.x + box.width / 2
  const y = box.y + box.height / 2
  const steps = Math.max(12, Math.round(Math.hypot(x - cursor.x, y - cursor.y) / 22))
  // ease in and out instead of a constant-speed glide
  for (let i = 1; i <= steps; i++) {
    const t = i / steps
    const e = t < 0.5 ? 2 * t * t : 1 - Math.pow(-2 * t + 2, 2) / 2
    await page.mouse.move(cursor.x + (x - cursor.x) * e, cursor.y + (y - cursor.y) * e)
    await sleep(10)
  }
  cursor = { x, y }
}

async function click(locator) {
  // Lists can re-render under the cursor (the save popover reloads its folders): retry a few times
  for (let attempt = 0; ; attempt++) {
    try {
      await moveTo(locator)
      break
    } catch (e) {
      if (attempt >= 3) throw e
      await sleep(300)
    }
  }
  await sleep(180)
  await page.mouse.down()
  await sleep(70)
  await page.mouse.up()
  await sleep(300)
}

// The box around one or more elements. Measure while zoomed out: a zoom changes what this returns.
async function rectOf(...locators) {
  const boxes = await Promise.all(locators.map((l) => l.boundingBox()))
  const pad = 24
  const x = Math.min(...boxes.map((b) => b.x)) - pad
  const y = Math.min(...boxes.map((b) => b.y)) - pad
  return {
    x,
    y,
    width: Math.max(...boxes.map((b) => b.x + b.width)) + pad - x,
    height: Math.max(...boxes.map((b) => b.y + b.height)) + pad - y,
  }
}

// Zoom in on a rectangle, or pan to it if already zoomed in. Never below 1x, which would show the page's edges.
async function zoomTo(rect, scale = 1.9) {
  const s = Math.max(1, Math.min(scale, (W * 0.96) / rect.width, (H * 0.9) / rect.height))
  await page.evaluate(([r, sc]) => window.demo.zoom(r, sc), [rect, s])
  await sleep(850)
}
async function zoomOut() {
  await page.evaluate(() => window.demo.unzoom())
  await sleep(850)
}

const caption = (num, text, sub) => page.evaluate(([n, t, s]) => window.demo.caption(n, t, s), [num, text, sub])
const hideCaption = () => page.evaluate(() => window.demo.hideCaption())
const nav = (name) => page.locator('nav[aria-label="Main"] a', { hasText: name })
const cards = () => page.locator('.item-grid article.item-card')
const folderRow = (name) => page.locator('.folder-sidebar [role="option"]', { hasText: name })
const popoverOption = (name) => page.locator('.p-popover [role="option"]', { hasText: name })

// Open a save popover, tick a folder and save
async function saveTo(button, folder, { closeUp = false } = {}) {
  await click(button)
  const option = page.locator('.p-popover [role="option"]').first()
  // a card lifts on hover, so the first press can miss: press again if nothing opened
  for (let i = 0; i < 3 && !(await option.isVisible().catch(() => false)); i++) {
    await option.waitFor({ timeout: 1500 }).catch(() => button.click())
  }
  await page.waitForLoadState('networkidle').catch(() => {})
  await sleep(350)
  await click(popoverOption(folder))
  if (closeUp) {
    await zoomTo(await rectOf(page.locator('.p-popover')), 1.7)
    await sleep(700)
    await zoomOut()
  }
  await click(page.locator('.p-popover button', { hasText: /^Save$/ }))
  await page.locator('.p-toast-message').first().waitFor()
}

// Long enough to read an item once, without dragging on
const readingTime = (...items) => {
  const chars = items.reduce((n, i) => n + i.name.length + i.description.length, 0)
  return Math.min(7500, Math.max(3200, 900 + chars * 30))
}

// ----------------------------------------------------------------- the shots
async function main() {
  fs.mkdirSync(OUT, { recursive: true })
  const frameDir = path.join(OUT, 'frames')
  fs.rmSync(frameDir, { recursive: true, force: true })
  fs.mkdirSync(frameDir)

  const api = await request.newContext({ baseURL: API, extraHTTPHeaders: { Origin: APP, 'X-Requested-With': 'XMLHttpRequest' } })
  await signIn(api)
  const { roll, spare } = await pickRoll(api)
  await seedFolders(api, spare)
  const storage = await api.storageState() // the demo login cookie
  await api.dispose()
  console.log(roll.items.map((i) => i.name).join('  |  '))

  const browser = await chromium.launch()
  const context = await browser.newContext({
    viewport: { width: W, height: H },
    deviceScaleFactor: 2, // render at 2x and scale down: text stays sharp even inside the zoom-ins
    storageState: storage,
    colorScheme: 'light',
    reducedMotion: 'no-preference',
  })
  await context.addInitScript(overlayScript)
  page = await context.newPage()

  // Clicking Generate shows the roll picked above. It came from the real generator.
  await page.route('**/api/generate', async (route) => {
    await sleep(200)
    await route.fulfill({
      status: 200,
      contentType: 'application/json',
      headers: { 'Access-Control-Allow-Origin': APP, 'Access-Control-Allow-Credentials': 'true' },
      body: JSON.stringify({ mode: 'classic', notice: null, items: roll.items }),
    })
  })

  const marks = {}
  const mark = (name) => (marks[name] = Date.now() / 1000)

  // Chrome's own screencast as high-quality JPEGs: much sharper than Playwright's recordVideo (VP8)
  const frames = []
  const cdp = await context.newCDPSession(page)
  cdp.on('Page.screencastFrame', ({ data, metadata, sessionId }) => {
    const file = path.join(frameDir, `f${String(frames.length).padStart(5, '0')}.jpg`)
    fs.writeFileSync(file, Buffer.from(data, 'base64'))
    frames.push({ file, t: metadata.timestamp })
    cdp.send('Page.screencastFrameAck', { sessionId }).catch(() => {})
  })

  // Load everything off camera first (Browse and each folder), so no page shows a loading placeholder
  await page.goto(`${APP}/browse`)
  await cards().first().waitFor()
  await nav('Saved').click()
  for (const name of [...OTHER_FOLDERS, FOLDER]) {
    await folderRow(name).click()
    await page.getByRole('heading', { name, exact: true }).waitFor()
    await page.locator('article.item-card').first().waitFor()
    await page.waitForLoadState('networkidle')
  }
  await nav('Generate').click()
  await page.getByRole('heading', { name: 'Generate Loot' }).waitFor()
  await page.waitForLoadState('networkidle')
  await page.evaluate(() => document.fonts.ready)
  const logo = await page.locator('.brand-logo').getAttribute('src')
  await page.evaluate(([l]) => window.demo.title(l, 'Loot Generator', 'Strange, rule-light magic items for D&amp;D'), [logo])
  await page.mouse.move(cursor.x, cursor.y)
  await sleep(300)
  await cdp.send('Page.startScreencast', { format: 'jpeg', quality: 92, maxWidth: W * 2, maxHeight: H * 2, everyNthFrame: 1 })
  await sleep(500)
  mark('start')
  await sleep(1500)
  await page.evaluate(() => window.demo.hideTitle())
  await sleep(500)

  // 1. Generate, straight away, and read a few of the items
  await caption(1, 'Generate loot', 'Eight items, one effect each')
  mark('gifA')
  await click(page.locator('.generate-empty button', { hasText: 'Generate loot' }))
  await cards().first().waitFor()
  mark('firstRoll')
  await sleep(1800)
  await hideCaption()
  const rects = []
  for (const pair of roll.pairs) rects.push(await rectOf(...pair.map((i) => cards().nth(i))))
  for (const [n, pair] of roll.pairs.entries()) {
    await zoomTo(rects[n])
    await sleep(readingTime(...pair.map((i) => roll.items[i])))
  }
  await zoomOut()
  mark('gifAEnd')

  // 2. Save one of them to a folder
  const index = roll.pairs[1][0]
  await caption(2, 'Save it to a folder')
  mark('gifB')
  await saveTo(cards().nth(index).locator('button', { hasText: 'Save' }), FOLDER, { closeUp: true })
  await sleep(700)

  // 3. Open the folder: there it is
  await caption(3, 'Find it in the folder')
  await click(nav('Saved'))
  await click(folderRow(FOLDER))
  const savedCard = page.locator('article.item-card', { has: page.getByRole('heading', { name: roll.items[index].name, exact: true }) })
  await savedCard.waitFor()
  await sleep(1300)
  await zoomTo(await rectOf(savedCard), 1.7)
  await sleep(1600)
  await zoomOut()
  mark('gifBEnd')

  // 4. Write a custom item, watching the preview fill in
  await caption(4, 'Create your own', 'With a live preview')
  await click(nav('Create'))
  await click(page.locator('#item-name'))
  await page.keyboard.type(CUSTOM.name, { delay: 40 })
  await click(page.locator('.type-chip').filter({ hasText: new RegExp(`^\\s*${CUSTOM.type}\\s*$`) }))
  await click(page.locator('#item-description'))
  await hideCaption()
  await zoomTo(await rectOf(page.locator('.preview-card')), 2)
  await page.keyboard.type(CUSTOM.description, { delay: 30 })
  await sleep(1600)
  await zoomOut()
  await saveTo(page.locator('button', { hasText: 'Save to folder' }), FOLDER)
  await sleep(900)

  // 5. Search the SRD equipment
  await caption(5, 'Search the equipment list')
  await click(nav('Browse'))
  await sleep(500)
  await click(page.getByRole('searchbox', { name: 'Search items' }))
  await page.keyboard.type(SEARCH, { delay: 110 })
  await sleep(3500)
  mark('end')

  await cdp.send('Page.stopScreencast').catch(() => {})
  await sleep(200)
  await context.close()
  await browser.close()

  // Chrome only sends a frame when something changes: give each frame its on-screen time for ffmpeg
  // Frames can arrive out of order, which would stretch the timeline: sort them first
  frames.sort((a, b) => a.t - b.t)
  const lines = []
  frames.forEach((f, i) => {
    const until = frames[i + 1]?.t ?? marks.end + 0.5
    lines.push(`file '${f.file.replace(/\\/g, '/')}'`, `duration ${Math.max(0.001, until - f.t).toFixed(4)}`)
  })
  lines.push(`file '${frames.at(-1).file.replace(/\\/g, '/')}'`)
  const listFile = path.join(OUT, 'frames.txt')
  fs.writeFileSync(listFile, lines.join('\n'))
  const rel = Object.fromEntries(Object.entries(marks).map(([k, v]) => [k, +(v - frames[0].t).toFixed(3)]))
  fs.writeFileSync(path.join(OUT, 'marks.json'), JSON.stringify(rel, null, 2))
  console.log(`${frames.length} frames`, rel)
  await encode(listFile, rel)
}

// ----------------------------------------------------------------- encoding
const ff = (args) => promisify(execFile)(ffmpegPath, ['-y', '-loglevel', 'error', ...args])

async function encode(listFile, m) {
  // A near-lossless constant 30 fps master first; trimming a concat list directly is unreliable
  const master = path.join(OUT, 'master.mp4')
  await ff(['-f', 'concat', '-safe', '0', '-i', listFile, '-vf', `fps=30,scale=${W}:${H}:flags=lanczos,format=yuv420p`,
    '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '10', master])

  const video = ff(['-ss', `${m.start}`, '-t', (m.end - m.start).toFixed(2), '-i', master, '-vf', 'fade=t=in:st=0:d=0.3',
    '-c:v', 'libx264', '-preset', 'slow', '-crf', '20', '-tune', 'animation', '-pix_fmt', 'yuv420p',
    '-movflags', '+faststart', '-an', path.join(OUT, 'tour.mp4')])
  // Poster: the first roll, zoomed out with no caption (the login page puts its own label in that corner)
  const poster = ff(['-ss', `${m.gifAEnd - 0.05}`, '-i', master, '-frames:v', '1', '-q:v', '3', path.join(OUT, 'tour-poster.jpg')])
  // README GIF: the first roll, then saving an item and opening its folder, in about 18 seconds
  const a = m.gifAEnd - m.gifA
  const b = m.gifBEnd - m.gifB
  const speed = Math.max(1, (a + b) / 18)
  const cut = (from, to, out) => `[0:v]trim=${from}:${to},setpts=PTS-STARTPTS[${out}]`
  const gif = ff(['-i', master, '-lavfi',
    `${cut(m.gifA, m.gifAEnd, 'a')};${cut(m.gifB, m.gifBEnd, 'b')};[a][b]concat=n=2:v=1,setpts=PTS/${speed.toFixed(3)},` +
    `fps=10,scale=800:-1:flags=lanczos,split[x][y];[x]palettegen=stats_mode=diff[p];[y][p]paletteuse=dither=none:diff_mode=rectangle`,
    path.join(OUT, 'tour.gif')])
  await Promise.all([video, poster, gif])
}

main().catch((e) => {
  console.error(e)
  process.exit(1)
})
