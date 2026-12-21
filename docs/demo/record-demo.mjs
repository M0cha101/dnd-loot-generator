// Records the Loot Generator demo video (and the README GIF) with Playwright.
//
// Needs the app running locally: backend on http://localhost:3000, frontend on http://localhost:5173.
// Run from a folder with the two dev tools installed:
//   npm i playwright ffmpeg-static && npx playwright install chromium
//   node record-demo.mjs            -> out/tour.mp4, out/tour.gif, out/tour-poster.jpg
//
// It signs in (or signs up) a local demo account, resets its folders to known demo data,
// then walks the shot list with a fake cursor, captions and zoom-ins, so it looks edited.
// The video is 1280x800 to match the 16:10 player on the login page.

import { chromium, request } from 'playwright'
import ffmpegPath from 'ffmpeg-static'
import { execFileSync } from 'node:child_process'
import fs from 'node:fs'
import path from 'node:path'

const APP = process.env.APP_URL ?? 'http://localhost:5173'
const API = process.env.API_URL ?? 'http://localhost:3000'
// A throwaway account that exists only in the local dev database
const EMAIL = process.env.DEMO_EMAIL ?? 'dungeon.master@example.com'
const PASSWORD = process.env.DEMO_PASSWORD ?? 'loot-demo-pass'
const W = 1280
const H = 800
const OUT = path.resolve('out')
const NEW_FOLDER = 'Session 12 Loot'
const MAX_SECONDS = Infinity // set a number (e.g. 88) to speed a long take up evenly to that length

const sleep = (ms) => new Promise((r) => setTimeout(r, ms))

// ---------------------------------------------------------------- demo data
async function seed(api) {
  let res = await api.post('/api/session', { data: { email: EMAIL, password: PASSWORD } })
  if (res.status() === 401) {
    res = await api.post('/api/users', { data: { user: { email: EMAIL, password: PASSWORD } } })
  }
  if (!res.ok()) throw new Error(`Could not sign in the demo account: ${res.status()} ${await res.text()}`)

  // Start from a clean slate every time
  for (const f of await (await api.get('/api/folders')).json()) await api.delete(`/api/folders/${f.id}`)

  const folder = async (name) => (await (await api.post('/api/folders', { data: { folder: { name } } })).json()).id
  const add = (id, item) => api.post(`/api/folders/${id}/items`, { data: { item } })

  // Real generated items, so the folders show the app's own quirks and histories
  const rolled = []
  for (let i = 0; i < 4; i++) rolled.push(...(await (await api.post('/api/generate', { data: { mode: 'classic' } })).json()).items)
  const weapons = rolled.filter((i) => i.item_type === 'weapons').slice(0, 6)
  const gear = rolled.filter((i) => i.item_type !== 'weapons').slice(0, 2)

  const weaponsId = await folder('Weapons')
  for (const item of weapons) await add(weaponsId, item)

  const scrollsId = await folder('Scrolls & Potions')
  const official = await (await api.get('/api/base_items')).json()
  for (const name of ['Cantrip Spell Scroll', 'Level 1 Spell Scroll', 'Potion of Healing']) {
    const b = official.find((x) => x.name === name)
    if (b) await add(scrollsId, { name: b.name, description: '', item_type: b.category, source: 'official' })
  }
  await add(scrollsId, {
    name: 'Scroll of Mostly Fireball',
    item_type: 'Scroll',
    source: 'custom',
    description: 'Casts fireball about two thirds of the time. The rest of the time it casts a very warm breeze. Sold by a wizard who left town in a hurry.',
  })

  const funnyId = await folder('Funny')
  await add(funnyId, {
    name: 'Boots of Dramatic Entrance',
    item_type: 'Wondrous item',
    source: 'custom',
    description: 'A gust of wind and a faint drumroll follow the wearer through every doorway. Cannot be turned off. Made for a bard who was never once on time.',
  })
  await add(funnyId, {
    name: 'Polite Mimic Coin Purse',
    item_type: 'Wondrous item',
    source: 'custom',
    description: 'Bites anyone who reaches in without saying please. Once belonged to a goblin accountant.',
  })
  for (const item of gear) await add(funnyId, item)
}

// ---------------------------------------------------------- page overlays
// A fake cursor, captions, a title card and a zoom helper, injected into every page.
// They live on <html>, outside <body>, so the zoom (a transform on <body>) leaves them alone.
const overlayScript = () => {
  const css = `
    #__vue-devtools-container__, #vue-inspector-container, .vue-devtools__anchor, [data-v-inspector] { display: none !important; }
    #demo-cursor { position: fixed; z-index: 2147483647; left: 0; top: 0; width: 22px; height: 22px;
      pointer-events: none; transition: opacity .3s; filter: drop-shadow(0 1px 2px rgba(0,0,0,.35)); }
    #demo-cursor.hidden { opacity: 0; }
    .demo-ripple { position: fixed; z-index: 2147483646; width: 36px; height: 36px; margin: -18px 0 0 -18px;
      border-radius: 50%; background: rgba(59,130,246,.35); pointer-events: none; animation: demo-ripple .5s ease-out forwards; }
    @keyframes demo-ripple { from { transform: scale(.3); opacity: 1 } to { transform: scale(1.6); opacity: 0 } }
    #demo-caption { position: fixed; z-index: 2147483645; left: 32px; bottom: 32px; padding: 12px 20px 12px 16px;
      display: flex; align-items: center; gap: 12px; border-radius: 14px; background: rgba(15,23,42,.88); color: #fff;
      font: 600 20px/1.2 system-ui, -apple-system, "Segoe UI", sans-serif; box-shadow: 0 10px 30px rgba(0,0,0,.25);
      opacity: 0; transform: translateY(12px); transition: opacity .4s, transform .4s; pointer-events: none; }
    #demo-caption.show { opacity: 1; transform: none; }
    #demo-caption .num { display: grid; place-items: center; width: 30px; height: 30px; border-radius: 50%;
      background: #3b82f6; font-size: 16px; }
    #demo-caption .sub { display: block; margin-top: 3px; font-weight: 400; font-size: 15px; opacity: .8; }
    #demo-title { position: fixed; z-index: 2147483644; inset: 0; display: grid; place-items: center; text-align: center;
      background: radial-gradient(circle at 50% 40%, #1e3a8a, #0f172a 70%); color: #fff;
      font-family: system-ui, -apple-system, "Segoe UI", sans-serif; transition: opacity .7s; }
    #demo-title.gone { opacity: 0; pointer-events: none; }
    #demo-title img { width: 114px; height: 114px; image-rendering: pixelated; }
    #demo-title h1 { margin: 18px 0 8px; font-size: 52px; letter-spacing: -.02em; }
    #demo-title p { margin: 0; font-size: 22px; opacity: .8; }
    body.demo-zoom { transition: transform .8s cubic-bezier(.45,0,.2,1); transform-origin: 0 0; }`
  const install = () => {
    if (document.getElementById('demo-style')) return
    const style = Object.assign(document.createElement('style'), { id: 'demo-style', textContent: css })
    document.documentElement.appendChild(style)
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

async function moveTo(locator, { dx = 0, dy = 0 } = {}) {
  await locator.waitFor({ state: 'visible' })
  await locator.scrollIntoViewIfNeeded()
  const box = await locator.boundingBox()
  const x = box.x + box.width / 2 + dx
  const y = box.y + box.height / 2 + dy
  const dist = Math.hypot(x - cursor.x, y - cursor.y)
  const steps = Math.max(12, Math.round(dist / 18))
  // ease in/out instead of a straight constant-speed glide
  for (let i = 1; i <= steps; i++) {
    const t = i / steps
    const e = t < 0.5 ? 2 * t * t : 1 - Math.pow(-2 * t + 2, 2) / 2
    await page.mouse.move(cursor.x + (x - cursor.x) * e, cursor.y + (y - cursor.y) * e)
    await sleep(12)
  }
  cursor = { x, y }
}

async function click(locator, opts) {
  // Lists can re-render under the cursor (the save popover reloads its folders): retry a few times
  for (let attempt = 0; ; attempt++) {
    try {
      await moveTo(locator, opts)
      break
    } catch (e) {
      if (attempt >= 3) throw e
      await sleep(400)
    }
  }
  await sleep(250)
  await page.mouse.down()
  await sleep(70)
  await page.mouse.up()
  await sleep(350)
}

async function type(locator, text, delay = 55) {
  await click(locator)
  await page.keyboard.type(text, { delay })
}

// Zoom in on one element (or several: the box around them all), hold, then zoom back out
async function zoom(locators, { scale = 1.8, hold = 2500, pad = 24 } = {}) {
  const list = Array.isArray(locators) ? locators : [locators]
  const boxes = []
  for (const l of list) boxes.push(await l.boundingBox())
  const x = Math.min(...boxes.map((b) => b.x)) - pad
  const y = Math.min(...boxes.map((b) => b.y)) - pad
  const r = { x, y, width: Math.max(...boxes.map((b) => b.x + b.width)) + pad - x, height: Math.max(...boxes.map((b) => b.y + b.height)) + pad - y }
  // don't zoom so far that the rectangle no longer fits
  const s = Math.min(scale, (W * 0.92) / r.width, (H * 0.88) / r.height)
  if (s < 1.1) {
    // too big to zoom into (a zoom below 1 would shrink the page and show its edges): just hold
    await sleep(hold)
    return
  }
  await page.evaluate(([rect, sc]) => window.demo.zoom(rect, sc), [r, s])
  await sleep(800 + hold)
  await page.evaluate(() => window.demo.unzoom())
  await sleep(750)
}

const caption = (num, text, sub) => page.evaluate(([n, t, s]) => window.demo.caption(n, t, s), [num, text, sub])
const hideCaption = () => page.evaluate(() => window.demo.hideCaption())
const nav = (name) => page.locator('nav[aria-label="Main"] a', { hasText: name })
const card = (name) => page.locator('article.item-card', { has: page.locator('h3', { hasText: name }) }).first()
const popoverOption = (name) => page.locator('.p-popover [role="option"]', { hasText: name })
// open a card's save popover and wait for its folder list to finish reloading
async function openSave(button) {
  await click(button)
  const option = page.locator('.p-popover [role="option"]').first()
  // a card lifts on hover, so the first press can miss: press again if nothing opened
  for (let i = 0; i < 3 && !(await option.isVisible().catch(() => false)); i++) {
    await option.waitFor({ timeout: 1500 }).catch(() => button.click())
  }
  await option.waitFor()
  await page.waitForLoadState('networkidle').catch(() => {})
  await sleep(500)
}
const popoverSave = () => page.locator('.p-popover button', { hasText: /^Save$/ })

// ----------------------------------------------------------------- the shots
async function main() {
  fs.mkdirSync(OUT, { recursive: true })
  const frameDir = path.join(OUT, 'frames')
  fs.rmSync(frameDir, { recursive: true, force: true })
  fs.mkdirSync(frameDir)

  const api = await request.newContext({ baseURL: API, extraHTTPHeaders: { Origin: APP } })
  await seed(api)
  const storage = await api.storageState() // the demo login cookie
  await api.dispose()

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

  // Load everything off camera first (Browse too, so its library never shows a loading skeleton),
  // then put up the title card, so the video opens on the title, not a blank page
  await page.goto(`${APP}/browse`)
  await page.locator('article.item-card').first().waitFor()
  await nav('Generate').click()
  await page.getByRole('heading', { name: 'Generate Loot' }).waitFor()
  await page.waitForLoadState('networkidle')
  const logo = await page.locator('.brand-logo').getAttribute('src')
  await page.evaluate(([l]) => window.demo.title(l, 'Loot Generator', 'Loot with a story for D&amp;D Dungeon Masters'), [logo])
  await page.mouse.move(cursor.x, cursor.y)
  await sleep(300)
  await cdp.send('Page.startScreencast', { format: 'jpeg', quality: 92, maxWidth: W * 2, maxHeight: H * 2, everyNthFrame: 1 })
  await sleep(600)
  mark('start')
  await sleep(1700)
  await page.evaluate(() => window.demo.hideTitle())
  await sleep(900)

  // 1. Already logged in, on Generate
  await caption(1, 'Generate loot', 'SRD gear with hand-written quirks and histories')
  await sleep(800)
  mark('gifStart')
  const generateBtn = page.locator('.empty-state button, button', { hasText: 'Generate loot' }).last()
  await moveTo(generateBtn)
  await zoom(generateBtn, { scale: 2.2, hold: 400 })
  await click(generateBtn)
  await page.locator('.item-grid article.item-card').first().waitFor()
  await sleep(900)
  await hideCaption()

  // Pause on a few cards so each quirk and history can be read
  const cards = page.locator('.item-grid article.item-card')
  for (const i of [0, 1]) await zoom(cards.nth(i), { scale: 2.0, hold: 2200 })

  // Roll again
  await caption(1, 'Roll again for a fresh batch')
  const firstBefore = await cards.first().locator('h3').innerText()
  await click(page.locator('.header-actions button', { hasText: 'Generate loot' }))
  await page.waitForFunction((n) => document.querySelector('.item-grid article.item-card h3')?.textContent.trim() !== n.trim(), firstBefore)
  await sleep(1500)
  await hideCaption()

  // Save one into a folder: prefer a weapon, so it lands nicely in Weapons
  await caption(2, 'Save the good ones', 'Into one or more folders')
  let pick = page.locator('.item-grid article.item-card', { has: page.locator('.item-type', { hasText: /weapon/i }) }).first()
  if (!(await pick.count())) pick = cards.first()
  await openSave(pick.locator('button', { hasText: 'Save' }))
  // the popover's title names exactly the item being saved
  const savedName = (await page.locator('.p-popover strong').innerText()).match(/"(.+)"/)[1]
  await click(popoverOption('Weapons'))
  await zoom([page.locator('.p-popover')], { scale: 1.7, hold: 400 })
  await click(popoverSave())
  await page.locator('.p-toast-message').first().waitFor()
  await sleep(1100)
  await hideCaption()

  // 2. Saved: open the folder to find it, then make a new folder
  await caption(3, 'Folders', 'Everything you save, organized')
  await click(nav('Saved'))
  await click(page.locator('.folder-sidebar [role="option"]', { hasText: 'Weapons' }))
  await card(savedName).waitFor()
  await sleep(600)
  await zoom(card(savedName), { scale: 1.9, hold: 1500 })
  mark('gifEnd')
  await click(page.getByRole('button', { name: 'New folder' }))
  await page.locator('.folder-sidebar .rename-input').waitFor()
  await sleep(400)
  await page.keyboard.press('Control+A')
  await page.keyboard.type(NEW_FOLDER, { delay: 70 })
  await sleep(300)
  await page.keyboard.press('Enter')
  await sleep(700)
  await zoom(page.locator('.folder-sidebar'), { scale: 1.7, hold: 600 })
  await hideCaption()

  // 3. Browse: search the SRD and save a longsword
  await caption(4, 'Browse the SRD', 'Search every item in the library')
  await click(nav('Browse'))
  const search = page.getByRole('searchbox', { name: 'Search items' })
  await type(search, 'longsword', 80)
  await sleep(600)
  const longsword = card('Longsword')
  await zoom([search, longsword], { scale: 1.6, hold: 1000 })
  await openSave(longsword.locator('button', { hasText: 'Save' }))
  await click(popoverOption(NEW_FOLDER))
  await click(popoverSave())
  await sleep(1500)
  await hideCaption()

  // 4. Create a custom item
  await caption(5, 'Create your own', 'With a live preview')
  await click(nav('Create'))
  await type(page.locator('#item-name'), 'Lantern of Last Words', 35)
  await click(page.locator('.type-chip', { hasText: 'Wondrous' }).or(page.locator('.type-chip').first()).first())
  await type(
    page.locator('#item-description'),
    'Its flame whispers the last words of whoever held it before you. Found in a flooded crypt.',
    8,
  )
  await sleep(400)
  await zoom(page.locator('.preview-card'), { scale: 1.8, hold: 1600 })
  await openSave(page.locator('button', { hasText: 'Save to folder' }))
  await click(popoverOption(NEW_FOLDER))
  await click(popoverSave())
  await sleep(1500)
  await hideCaption()

  // 5. Dark mode, from the account menu at the top right
  // the "Saved" toast sits over the avatar: wait for it to go
  await page.locator('.p-toast-message').first().waitFor({ state: 'detached', timeout: 8000 }).catch(() => {})
  await caption(6, 'Dark mode')
  await click(page.locator('.profile-button'))
  if (!(await page.locator('#profile-menu').isVisible())) {
    await page.screenshot({ path: path.join(OUT, 'debug-menu.png') })
    await page.locator('.profile-button').click()
  }
  const darkRow = page.locator('#profile-menu a', { hasText: 'Dark mode' })
  await darkRow.waitFor()
  await moveTo(darkRow)
  await sleep(300)
  await page.evaluate(() => window.demo.zoom(document.querySelector('#profile-menu').getBoundingClientRect(), 1.8))
  await sleep(1100)
  await darkRow.click() // Playwright aims through the zoom; the ripple shows where it landed
  await sleep(1600)
  await page.evaluate(() => window.demo.unzoom())
  await sleep(750)
  await page.keyboard.press('Escape')
  await sleep(300)
  if (await page.locator('#profile-menu').isVisible()) await click(page.locator('.app-header .brand'))
  await sleep(600)
  await hideCaption()

  // 6. The new folder, then end on a full one
  await click(nav('Saved'))
  await click(page.locator('.folder-sidebar [role="option"]', { hasText: NEW_FOLDER }))
  await sleep(1000)
  await caption(7, 'Ready for game night')
  await click(page.locator('.folder-sidebar [role="option"]', { hasText: 'Weapons' }))
  await sleep(1200)
  await moveTo(page.locator('.saved-content h1'), { dy: -120 })
  // a close look at the top row, then pull back and hold on the whole folder
  const folderCards = page.locator('.saved-content .item-grid article.item-card')
  await zoom([folderCards.nth(0), folderCards.nth(2)], { scale: 1.6, hold: 2000 })
  await sleep(1800)
  mark('end')

  await cdp.send('Page.stopScreencast').catch(() => {})
  await sleep(200)
  await context.close()
  await browser.close()

  // Chrome only sends a frame when something changes: give each frame its on-screen time for ffmpeg
  const lines = []
  frames.forEach((f, i) => {
    const next = frames[i + 1]?.t ?? marks.end + 0.5
    lines.push(`file '${f.file.replace(/\\/g, '/')}'`, `duration ${Math.max(0.001, next - f.t).toFixed(4)}`)
  })
  lines.push(`file '${frames.at(-1).file.replace(/\\/g, '/')}'`)
  const listFile = path.join(OUT, 'frames.txt')
  fs.writeFileSync(listFile, lines.join('\n'))
  const rel = Object.fromEntries(Object.entries(marks).map(([k, v]) => [k, v - frames[0].t]))
  fs.writeFileSync(path.join(OUT, 'marks.json'), JSON.stringify(rel, null, 2))
  encode(listFile, rel)
  console.log(`Done: ${frames.length} frames`, rel)
}

// ----------------------------------------------------------------- encoding
function ff(args) {
  execFileSync(ffmpegPath, ['-y', '-loglevel', 'error', ...args], { stdio: 'inherit' })
}

function encode(listFile, m) {
  // A near-lossless constant 30 fps master first; trimming a concat list directly is unreliable
  const master = path.join(OUT, 'master.mp4')
  ff(['-f', 'concat', '-safe', '0', '-i', listFile, '-vf', `fps=30,scale=${W}:${H}:flags=lanczos,format=yuv420p`,
    '-c:v', 'libx264', '-preset', 'fast', '-crf', '10', master])
  const len = (m.end - m.start).toFixed(2)
  // Capturing at 2x slows the run a little: if the take ran long, speed it up evenly (a few % is invisible)
  const speedUp = Math.max(1, (m.end - m.start) / MAX_SECONDS)
  ff(['-ss', m.start.toFixed(2), '-t', len, '-i', master, '-vf', `setpts=PTS/${speedUp.toFixed(4)},fps=30,fade=t=in:st=0:d=0.4`,
    '-c:v', 'libx264', '-preset', 'slow', '-crf', '20', '-tune', 'animation', '-pix_fmt', 'yuv420p',
    '-movflags', '+faststart', '-an', path.join(OUT, 'tour.mp4')])
  // Poster: the title card
  ff(['-ss', '1.2', '-i', path.join(OUT, 'tour.mp4'), '-frames:v', '1', '-q:v', '2', path.join(OUT, 'tour-poster.jpg')])
  // README GIF: generate -> save -> open the folder, sped up to about 18 seconds
  const span = m.gifEnd - m.gifStart
  const speed = Math.max(1, span / 18)
  const g = `setpts=PTS/${speed.toFixed(3)},fps=10,scale=720:-1:flags=lanczos`
  const cut = ['-ss', m.gifStart.toFixed(2), '-t', span.toFixed(2), '-i', master]
  ff([...cut, '-vf', `${g},palettegen=stats_mode=diff`, path.join(OUT, 'palette.png')])
  ff([...cut, '-i', path.join(OUT, 'palette.png'), '-lavfi', `${g}[x];[x][1:v]paletteuse=dither=none:diff_mode=rectangle`,
    path.join(OUT, 'tour.gif')])
}

main().catch((e) => {
  console.error(e)
  process.exit(1)
})
