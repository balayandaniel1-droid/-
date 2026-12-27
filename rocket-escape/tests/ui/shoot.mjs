// Draws the interface trees written by `RE_SHOTS=<dir> lune run tests/client` as pictures.
//   node tests/ui/shoot.mjs <dir with .json> <dir with icons> <out dir> <dir with fonts> [filter]
// Fonts: montserrat-{latin,cyrillic}-wght-{normal,italic}.woff2 (@fontsource-variable/montserrat; Roblox calls it GothamSSm)
// and michroma-latin-400-normal.woff2 (@fontsource/michroma).
// The layout below repeats Roblox's rules (UDim2, UIPadding, UIListLayout, UIGridLayout, UIScale, AutomaticSize, UIGradient,
// size of the letters, safe area of a phone). Roblox's own buttons are drawn too.
// It reports texts that do not fit, buttons that lie on each other, under the buttons of Roblox or outside the screen.
import fs from 'node:fs'
import path from 'node:path'
import { createRequire } from 'node:module'
const { chromium } = createRequire(import.meta.url)('playwright')
const [, , dir, icons, out, fonts, filter] = process.argv

const files = fs.readdirSync(dir).filter((f) => f.endsWith('.json') && (!filter || new RegExp(filter).test(f)))
fs.mkdirSync(out, { recursive: true })
const cache = {}
const picture = (name) => {
  if (!(name in cache)) {
    const p = path.join(icons, name + '.png')
    cache[name] = fs.existsSync(p) ? 'data:image/png;base64,' + fs.readFileSync(p).toString('base64') : null
  }
  return cache[name]
}

function draw({ scene, pics }) {
  const SVG = 'http://www.w3.org/2000/svg'
  const canvas = document.createElement('canvas').getContext('2d')
  const WEIGHT = { Thin: 100, ExtraLight: 200, Light: 300, Regular: 400, Medium: 500, SemiBold: 600, Bold: 700, ExtraBold: 800, Heavy: 900 }
  // TextSize of Roblox is the height of a line: ascent + descent of the font.
  const FAMILY = { GothamSSm: ['Montserrat', 0.968, 0.251], Michroma: ['Michroma', 1.156, 0.266] }
  const problems = []
  const css = (c, a = 1) => (c ? `rgba(${c.map(Math.round)},${a})` : 'transparent')
  const of = (n, cls) => (n.children || []).find((c) => c.class === cls)
  const isGui = (n) => /^(Frame|TextLabel|TextButton|ViewportFrame|ScrollingFrame|ImageLabel|ImageButton)$/.test(n.class)
  const plain = (t) => (t || '').replace(/<[^>]+>/g, '')
  const family = (p) => FAMILY[/(\w+)\.json/.exec(p.FontFace?.family || '')?.[1]] || FAMILY.GothamSSm
  const em = (p, size) => size / (family(p)[1] + family(p)[2])
  const fontOf = (p, size) => `${p.FontFace?.style === 'Italic' ? 'italic' : 'normal'} ${WEIGHT[p.FontFace?.weight] || 400} ${em(p, size)}px ${family(p)[0]}`
  const lines = (p, width, size) => {
    canvas.font = fontOf(p, size)
    const rows = []
    for (const part of plain(p.Text).split('\n')) {
      let row = ''
      for (const word of part.split(' ')) {
        const next = row ? row + ' ' + word : word
        if (p.TextWrapped && row && canvas.measureText(next).width > width) { rows.push(row); row = word } else row = next
      }
      rows.push(row)
    }
    const widths = rows.map((r) => canvas.measureText(r).width)
    return { rows, widths, width: Math.max(...widths) }
  }
  const u = (v, full) => (v ? v[0] * full + v[1] : 0)
  function place(n, pw, ph) {
    // Size and position inside a parent whose free area is pw x ph.
    const p = n.props
    const s = p.Size || [0, 0, 0, 0]
    n.w = s[0] * (p.SizeConstraint === 'RelativeYY' ? ph : pw) + s[1]
    n.h = s[2] * (p.SizeConstraint === 'RelativeXX' ? pw : ph) + s[3]
    n.pad = of(n, 'UIPadding')?.props || {}
    const auto = p.AutomaticSize || 'None'
    const padX = () => u(n.pad.PaddingLeft, n.w) + u(n.pad.PaddingRight, n.w)
    const padY = () => u(n.pad.PaddingTop, n.h) + u(n.pad.PaddingBottom, n.h)
    if (/X/.test(auto) && p.Text) n.w = Math.max(n.w, Math.ceil(lines(p, 1e9, p.TextSize || 14).width) + padX())
    inner(n)
    if (/X/.test(auto) && !p.Text) { n.w = Math.max(n.w, n.cw + padX()); inner(n) }
    if (/Y/.test(auto)) { n.h = Math.max(n.h, n.ch + padY()); inner(n) }
    const pos = p.Position || [0, 0, 0, 0], a = p.AnchorPoint || [0, 0]
    n.x = pos[0] * pw + pos[1] - a[0] * n.w
    n.y = pos[2] * ph + pos[3] - a[1] * n.h
  }
  function inner(n) {
    const l = u(n.pad.PaddingLeft, n.w), t = u(n.pad.PaddingTop, n.h)
    const w = n.w - l - u(n.pad.PaddingRight, n.w), h = n.h - t - u(n.pad.PaddingBottom, n.h)
    const kids = (n.children || []).filter((c) => isGui(c) && c.props.Visible !== false)
    const list = of(n, 'UIListLayout'), grid = of(n, 'UIGridLayout')
    if (!grid) for (const k of kids) { place(k, w, h); k.x += l; k.y += t }
    const sorted = kids.map((k, i) => [k, i]).sort((a, b) => (a[0].props.LayoutOrder || 0) - (b[0].props.LayoutOrder || 0) || a[1] - b[1]).map((x) => x[0])
    const shift = (mode, free) => (/Center/.test(mode) ? free / 2 : /Right|Bottom/.test(mode) ? free : 0)
    if (list) {
      const p = list.props, across = p.FillDirection === 'Horizontal', gap = (p.Padding || [0, 0])[1]
      const total = sorted.reduce((sum, k) => sum + (across ? k.w : k.h), 0) + gap * Math.max(0, sorted.length - 1)
      let at = across ? shift(p.HorizontalAlignment, w - total) : shift(p.VerticalAlignment, h - total)
      for (const k of sorted) {
        if (across) { k.x = l + at; k.y = t + shift(p.VerticalAlignment, h - k.h); at += k.w + gap }
        else { k.y = t + at; k.x = l + shift(p.HorizontalAlignment, w - k.w); at += k.h + gap }
      }
      if (across && n.class !== 'ScrollingFrame' && total > w + 2 && !/X/.test(n.props.AutomaticSize || '')) n.over = `${Math.round(total)} > ${Math.round(w)}`
    } else if (grid) {
      const c = grid.props.CellSize, g = grid.props.CellPadding || [0, 5, 0, 5]
      const cw = c[0] * w + c[1], ch = c[2] * h + c[3]
      const per = Math.max(1, Math.floor((w + g[1] + 0.01) / (cw + g[1])))
      sorted.forEach((k, i) => {
        const save = k.props.Size
        k.props.Size = [0, cw, 0, ch]; place(k, w, h); k.props.Size = save
        k.x = l + (i % per) * (cw + g[1]); k.y = t + Math.floor(i / per) * (ch + g[3])
      })
    }
    n.cw = Math.max(0, ...kids.map((k) => k.x - l + k.w))
    n.ch = Math.max(0, ...kids.map((k) => k.y - t + k.h))
    if (list) {
      // A centred list grows to its full length, not from its middle.
      const across = list.props.FillDirection === 'Horizontal', gap = (list.props.Padding || [0, 0])[1] * Math.max(0, kids.length - 1)
      n.cw = across ? kids.reduce((sum, k) => sum + k.w, gap) : Math.max(0, ...kids.map((k) => k.w))
      n.ch = across ? Math.max(0, ...kids.map((k) => k.h)) : kids.reduce((sum, k) => sum + k.h, gap)
    }
  }
  // Colour or gradient of a frame.
  function surface(n) {
    const p = n.props, alpha = 1 - (p.BackgroundTransparency ?? 0), g = of(n, 'UIGradient')?.props
    if (!p.BackgroundColor3 || alpha <= 0) return ''
    if (!g) return css(p.BackgroundColor3, alpha)
    const colors = g.Color || [[0, [255, 255, 255]], [1, [255, 255, 255]]], fades = g.Transparency || [[0, 0], [1, 0]]
    const at = (keys, t, mix) => {
      let i = 0
      while (i < keys.length - 2 && keys[i + 1][0] <= t) i++
      const [a, b] = [keys[i], keys[i + 1]], k = Math.min(Math.max((t - a[0]) / Math.max(b[0] - a[0], 1e-6), 0), 1)
      return mix(a[1], b[1], k)
    }
    const times = [...new Set([...colors, ...fades].map((k) => k[0]))].sort((a, b) => a - b)
    const turn = g.Type === 'Conical', size = turn ? (g.Scale ?? 1) * 360 : 100
    const stops = times.map((t) => {
      const c = at(colors, t, (a, b, k) => a.map((v, i) => v + (b[i] - v) * k)).map((v, i) => (v * p.BackgroundColor3[i]) / 255)
      return `${css(c, alpha * (1 - at(fades, t, (a, b, k) => a + (b - a) * k)))} ${t * size}${turn ? 'deg' : '%'}`
    })
    const repeat = g.TileMode === 'Repeat' ? 'repeating-' : ''
    return turn ? `${repeat}conic-gradient(from ${g.Rotation || 0}deg,${stops})` : `${repeat}linear-gradient(${(g.Rotation || 0) + 90}deg,${stops})`
  }
  const buttons = [], labels = []
  function paint(n, parent, trail, clip) {
    const p = n.props, el = document.createElement('div'), s = el.style
    const here = trail + '/' + p.Name
    s.cssText = `position:absolute;left:${n.x}px;top:${n.y}px;width:${n.w}px;height:${n.h}px;z-index:${p.ZIndex ?? 1};box-sizing:border-box;isolation:isolate`
    const back = surface(n)
    if (back) s.background = back
    const corner = of(n, 'UICorner')?.props.CornerRadius
    if (corner) s.borderRadius = Math.min(corner[0] * Math.min(n.w, n.h) + corner[1], Math.min(n.w, n.h) / 2) + 'px'
    const strokes = (n.children || []).filter((c) => c.class === 'UIStroke' && c.props.Enabled !== false)
    s.boxShadow = strokes.filter((k) => !/^Text/.test(n.class) || k.props.ApplyStrokeMode === 'Border')
      .map((k) => `0 0 0 ${k.props.Thickness ?? 1}px ${css(k.props.Color || [0, 0, 0], 1 - (k.props.Transparency ?? 0))}`).join(',')
    const clips = p.ClipsDescendants || n.class === 'ScrollingFrame'
    if (clips) s.overflow = 'hidden'
    const scale = of(n, 'UIScale')?.props.Scale ?? 1
    const a = p.AnchorPoint || [0, 0]
    if (scale !== 1 || p.Rotation) { s.transformOrigin = p.Rotation ? '50% 50%' : `${a[0] * 100}% ${a[1] * 100}%`; s.transform = `scale(${scale}) rotate(${p.Rotation || 0}deg)` }
    if (n.over) problems.push(`row is wider than its frame: ${here} ${n.over}`)
    if (n.class === 'ViewportFrame' && n.model) {
      const img = document.createElement('div')
      // The camera's field of view is vertical, so the picture is as high as the frame.
      const src = pics[n.model], tint = p.ImageColor3 ? Math.max(...p.ImageColor3) / 255 : 1
      img.style.cssText = `position:absolute;left:${(n.w - n.h) / 2}px;top:0;width:${n.h}px;height:${n.h}px;opacity:${1 - (p.ImageTransparency ?? 0)};background-size:100% 100%;filter:brightness(${tint})`
      if (!src) { img.style.background = 'magenta'; problems.push('no picture of ' + n.model) }
      else if (n.look === 'silhouette') { img.style.background = '#0b0b12'; img.style.webkitMaskImage = `url(${src})`; img.style.webkitMaskSize = '100% 100%' }
      else img.classList.add('m-' + n.model)
      s.overflow = 'hidden'
      el.append(img)
    }
    if (/Button$/.test(n.class)) buttons.push({ el, here, clip })
    parent.append(el)
    if (p.Text) write(n, el, here, strokes, clip)
    for (const k of n.children || []) if (isGui(k) && k.props.Visible !== false) paint(k, el, here, clips ? el : clip)
  }
  // Text with an outline, line by line.
  function write(n, el, here, strokes, clip) {
    const p = n.props, left = u(n.pad.PaddingLeft, n.w), w = n.w - left - u(n.pad.PaddingRight, n.w)
    let size = p.TextSize ?? 14, text = lines(p, w, size)
    if (p.TextScaled) { while (size < 100 && text.rows.length * size < n.h && text.width < w) text = lines(p, w, ++size); size-- }
    const row = size * (p.LineHeight ?? 1), high = text.rows.length * row, studs = p.Name === 'Studs'
    if (!studs) {
      if (text.width > w + 1 && !/X/.test(p.AutomaticSize || '')) problems.push(`text is ${p.TextTruncate === 'AtEnd' ? 'cut' : 'too long'} (${Math.round(text.width)} > ${Math.round(w)}): "${plain(p.Text)}" ${here}`)
      if (high > n.h + 3) problems.push(`text is too high (${Math.round(high)} > ${Math.round(n.h)}): "${plain(p.Text)}" ${here}`)
    }
    const svg = document.createElementNS(SVG, 'svg')
    svg.style.cssText = 'position:absolute;inset:0;width:100%;height:100%;overflow:visible;pointer-events:none'
    if (p.TextTruncate === 'AtEnd' && text.width > w + 1) {
      while (text.rows[0].length > 1 && canvas.measureText(text.rows[0] + '…').width > w) text.rows[0] = text.rows[0].slice(0, -1)
      text.rows = [text.rows[0] + '…']
      text.widths = [w]
    }
    const y0 = p.TextYAlignment === 'Top' ? 0 : p.TextYAlignment === 'Bottom' ? n.h - high : (n.h - high) / 2
    const align = p.TextXAlignment || 'Center'
    const outline = strokes.find((k) => k.props.ApplyStrokeMode !== 'Border')?.props
    text.rows.forEach((content, i) => {
      const t = document.createElementNS(SVG, 'text')
      const x = left + (align === 'Left' ? 0 : align === 'Right' ? w - text.widths[i] : (w - text.widths[i]) / 2)
      t.setAttribute('x', x)
      t.setAttribute('y', y0 + i * row + (row - size) / 2 + em(p, size) * family(p)[1])
      t.style.cssText = `font:${fontOf(p, size)};white-space:pre;fill:${css(p.TextColor3 || [0, 0, 0], 1 - (p.TextTransparency ?? 0))}`
      if (outline) t.style.cssText += `;stroke:${css(outline.Color || [0, 0, 0], 1 - (outline.Transparency ?? 0))};stroke-width:${(outline.Thickness ?? 1) * 2}px;stroke-linejoin:round;paint-order:stroke fill`
      if (p.RichText && text.rows.length === 1) {
        for (const part of p.Text.split(/(<font color="#\w+">.*?<\/font>)/)) {
          const found = /<font color="(#\w+)">(.*?)<\/font>/.exec(part), span = document.createElementNS(SVG, 'tspan')
          span.textContent = found ? found[2] : part
          if (found) span.style.fill = found[1]
          t.append(span)
        }
      } else t.textContent = content
      svg.append(t)
      if (!studs && content.trim()) labels.push({ el: t, owner: el, here, clip, text: plain(content) })
    })
    el.append(svg)
  }

  const root = document.getElementById('root')
  const safe = scene.safe || [0, 0, 0, 0] // left, top, right, bottom
  const layers = scene.screens.filter((s) => s.props.Enabled !== false).sort((a, b) => (a.props.DisplayOrder || 0) - (b.props.DisplayOrder || 0)).map((screen) => {
    const inset = screen.props.ScreenInsets === 'None' ? [0, 0, 0, 0] : safe
    const kids = (screen.children || []).filter((k) => isGui(k) && k.props.Visible !== false)
    for (const k of kids) place(k, scene.width - inset[0] - inset[2], scene.height - inset[1] - inset[3])
    return { screen, inset, kids }
  })
  // The hand of the tutorial is moved by the game to the place of a button: here to the place of that button in the picture.
  const find = (test) => {
    const walk = (n, x, y, scale, parent) => {
      const own = of(n, 'UIScale')?.props.Scale ?? 1, a = n.props.AnchorPoint || [0, 0], full = scale * own
      const at = { n, parent, scale: full, outer: scale, x: x + scale * (n.x + a[0] * n.w * (1 - own)), y: y + scale * (n.y + a[1] * n.h * (1 - own)) }
      if (test(n)) return at
      for (const k of n.children || []) if (isGui(k) && k.props.Visible !== false) { const found = walk(k, at.x, at.y, full, at); if (found) return found }
      return null
    }
    for (const { inset, kids } of layers) for (const k of kids) { const found = walk(k, inset[0], inset[1], 1, null); if (found) return found }
    return null
  }
  const pointer = find((n) => n.props.Name === 'Pointer'), target = find((n) => n.point)
  if (pointer && !target) problems.push('the hand has no button')
  if (pointer && target) {
    const { n, parent, outer } = pointer, p = n.props
    p.Position = [0, (target.x - parent.x) / outer - 6, 0, (target.y - parent.y) / outer - 6]
    p.Size = [0, (target.n.w * target.scale) / outer + 12, 0, (target.n.h * target.scale) / outer + 12]
    place(n, parent.n.w, parent.n.h)
  }
  for (const { screen, inset, kids } of layers) {
    const layer = document.createElement('div')
    layer.style.cssText = `position:absolute;left:${inset[0]}px;top:${inset[1]}px;right:${inset[2]}px;bottom:${inset[3]}px`
    root.append(layer)
    for (const k of kids) paint(k, layer, screen.props.Name, null)
  }

  // ------------------------------------------------ what a finger would meet
  const box = (el) => { const r = el.getBoundingClientRect(); return [r.left, r.top, r.right, r.bottom] }
  const cut = (a, b) => [Math.max(a[0], b[0]), Math.max(a[1], b[1]), Math.min(a[2], b[2]), Math.min(a[3], b[3])]
  const area = (r) => Math.max(0, r[2] - r[0]) * Math.max(0, r[3] - r[1])
  const seen = (item) => { const r = box(item.el); return item.clip ? cut(r, box(item.clip)) : r }
  // Only what lies on top: windows cover the menu.
  const top = (item, r) => {
    const points = [[0.5, 0.5], [0.15, 0.5], [0.85, 0.5]].map(([x, y]) => [r[0] + (r[2] - r[0]) * x, r[1] + (r[3] - r[1]) * y])
    return points.some(([x, y]) => { const hit = document.elementFromPoint(x, y); return hit && (item.el.contains(hit) || (item.owner && item.owner.contains(hit))) })
  }
  const screenBox = [0, 0, scene.width, scene.height], small = scene.height < 500
  const live = buttons.map((b) => ({ ...b, r: seen(b) })).filter((b) => area(b.r) > 20 && !/Shade|Cover|Results$|Confirm$|Hatch$|Rebirth$/.test(b.here) && top(b, b.r))
  const zones = { 'the buttons of Roblox': scene.topbar && [0, 0, scene.topbar[0], scene.topbar[1]], 'the jump button': scene.jump && [scene.width - 95, scene.height - 90, scene.width - 25, scene.height - 20] }
  for (const b of live) {
    if (area(cut(b.r, screenBox)) < area(b.r) * 0.98) problems.push(`button leaves the screen: ${b.here}`)
    for (const [name, zone] of Object.entries(zones)) if (zone && area(cut(b.r, zone)) > 4) problems.push(`button lies under ${name}: ${b.here}`)
    const full = box(b.el)
    if (small && Math.min(full[2] - full[0], full[3] - full[1]) < 19) problems.push(`button is too small for a finger: ${b.here} ${Math.round(full[2] - full[0])}x${Math.round(full[3] - full[1])}`)
  }
  live.forEach((a, i) => live.slice(i + 1).forEach((b) => {
    if (!a.el.contains(b.el) && !b.el.contains(a.el) && area(cut(a.r, b.r)) > 12) problems.push(`buttons lie on each other: ${a.here} and ${b.here}`)
  }))
  const words = labels.map((l) => ({ ...l, r: seen(l) })).filter((l) => area(l.r) > 30 && top(l, l.r))
  words.forEach((a, i) => words.slice(i + 1).forEach((b) => {
    // The box of the letters is higher than the letters themselves.
    const slim = (r) => [r[0], r[1] + (r[3] - r[1]) * 0.22, r[2], r[3] - (r[3] - r[1]) * 0.22]
    if (a.owner !== b.owner && area(cut(slim(a.r), slim(b.r))) > 10) problems.push(`texts lie on each other: "${a.text}" and "${b.text}" ${a.here}`)
  }))
  for (const l of words) for (const b of live) {
    if (!b.el.contains(l.owner) && !l.owner.contains(b.el) && area(cut(l.r, b.r)) > area(l.r) * 0.12) problems.push(`text lies on a button: "${l.text}" ${l.here} and ${b.here}`)
  }

  // Roblox's own interface, only to see that nothing is under it.
  const own = (style, text) => { const d = document.createElement('div'); d.style.cssText = `position:absolute;z-index:0;${style}`; d.textContent = text || ''; root.append(d) }
  if (scene.topbar) {
    const x = scene.topbar[0] - 162
    own(`left:${x + 6}px;top:12px;width:44px;height:44px;border-radius:22px;background:rgba(18,18,21,.92)`)
    own(`left:${x + 21}px;top:27px;width:14px;height:14px;background:#fff;transform:rotate(15deg)`)
    own(`left:${x + 62}px;top:12px;width:100px;height:44px;border-radius:22px;background:rgba(18,18,21,.92)`)
  }
  if (scene.jump) own(`right:25px;bottom:20px;width:70px;height:70px;border-radius:35px;background:rgba(255,255,255,.28);border:3px solid rgba(255,255,255,.45);box-sizing:border-box`)
  return [...new Set(problems)]
}

const sheet = (pics) => Object.entries(pics).map(([n, src]) => `.m-${n}{background-image:url(${src})}`).join('')
const names = (node, set) => { if (node.model) set.add(node.model); for (const c of node.children || []) names(c, set); return set }
const CYRILLIC = 'U+0301,U+0400-045F,U+0490-0491,U+04B0-04B1,U+2116'
const load = (family, file, extra) => `@font-face{font-family:${family};src:url(data:font/woff2;base64,${fs.readFileSync(path.join(fonts, file)).toString('base64')});${extra}}`
const face = ['normal', 'italic'].flatMap((style) => [
  load('Montserrat', `montserrat-latin-wght-${style}.woff2`, `font-weight:100 900;font-style:${style}`),
  load('Montserrat', `montserrat-cyrillic-wght-${style}.woff2`, `font-weight:100 900;font-style:${style};unicode-range:${CYRILLIC}`),
]).join('') + load('Michroma', 'michroma-latin-400-normal.woff2', '')
const browser = await chromium.launch()
const work = [...files], ratio = Number(process.env.RE_RATIO || 1)
let count = 0
await Promise.all([0, 1, 2, 3].map(async () => {
  const context = await browser.newContext({ deviceScaleFactor: ratio })
  const page = await context.newPage()
  for (let file; (file = work.shift()); ) {
    const scene = JSON.parse(fs.readFileSync(path.join(dir, file)))
    await page.setViewportSize({ width: scene.width, height: scene.height })
    const pics = {}
    for (const s of scene.screens) for (const n of names(s, new Set())) pics[n] = picture(n)
    const back = path.join(icons, '_' + scene.back + '.png')
    const image = fs.existsSync(back) ? `url(data:image/png;base64,${fs.readFileSync(back).toString('base64')})` : 'linear-gradient(#4b8fff,#b9e4ff)'
    await page.setContent(`<style>${face}${sheet(pics)}body{margin:0;background:#000}#back{position:absolute;inset:-30px;background:${image};background-size:cover;background-position:center;filter:blur(${(scene.blur || 0) * 0.55}px)}#root{position:absolute;inset:0;overflow:hidden}</style><div id=back></div><div id=root></div>`)
    await page.evaluate(() => Promise.all(['normal', 'italic'].flatMap((s) => [700, 800, 900].flatMap((w) => ['Ab', 'Яй'].map((t) => document.fonts.load(`${s} ${w} 20px Montserrat`, t)))).concat(document.fonts.load('20px Michroma', 'L'))))
    const problems = await page.evaluate(draw, { scene, pics })
    await page.screenshot({ path: path.join(out, file.replace('.json', '.png')) })
    count += 1
    for (const p of problems) console.log(file.replace('.json', '') + ': ' + p)
  }
}))
await browser.close()
console.log(`${count} pictures`)
