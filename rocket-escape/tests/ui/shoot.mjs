// Draws the interface trees written by `RE_SHOTS=<dir> lune run tests/client` as pictures.
//   node tests/ui/shoot.mjs <dir with .json> <dir with icons> <out dir> <font .woff2> [filter]
// The layout below repeats Roblox's rules (UDim2, UIPadding, UIListLayout, UIGridLayout, UIScale, AutomaticSize).
// `RE_HTML=<file>` also saves all the screens as one static page of editable layers (used for the Figma file).
// It also reports texts that do not fit into their boxes.
import fs from 'node:fs'
import path from 'node:path'
import { createRequire } from 'node:module'
const { chromium } = createRequire(import.meta.url)('playwright')
const [, , dir, icons, out, font, filter] = process.argv

const files = fs.readdirSync(dir).filter((f) => f.endsWith('.json') && (!filter || new RegExp(filter).test(f)))
fs.mkdirSync(out, { recursive: true })
const saved = {}
const cache = {}
const picture = (name) => {
  if (!(name in cache)) {
    const p = path.join(icons, name + '.png')
    cache[name] = fs.existsSync(p) ? 'data:image/png;base64,' + fs.readFileSync(p).toString('base64') : null
  }
  return cache[name]
}

function draw({ scene, pics }) {
  const canvas = document.createElement('canvas').getContext('2d')
  const WEIGHT = { Thin: 100, ExtraLight: 200, Light: 300, Regular: 400, Medium: 500, SemiBold: 600, Bold: 700, ExtraBold: 800, Heavy: 900 }
  const problems = []
  const css = (c, a = 1) => (c ? `rgba(${c[0]},${c[1]},${c[2]},${a})` : 'transparent')
  const of = (n, cls) => (n.children || []).find((c) => c.class === cls)
  const isGui = (n) => /^(Frame|TextLabel|TextButton|ViewportFrame|ScrollingFrame|ImageLabel|ImageButton)$/.test(n.class)
  const plain = (t) => (t || '').replace(/<[^>]+>/g, '')
  const fontOf = (p, size) => `${WEIGHT[p.FontFace] || 400} ${size}px Nunito`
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
    return { rows, width: Math.max(...rows.map((r) => canvas.measureText(r).width)) }
  }
  function place(n, pw, ph) {
    // Size and position inside a parent whose free area is pw x ph.
    const p = n.props
    const s = p.Size || [0, 0, 0, 0]
    n.w = s[0] * pw + s[1]
    n.h = s[2] * ph + s[3]
    n.pad = of(n, 'UIPadding')?.props || {}
    const u = (v, full) => (v ? v[0] * full + v[1] : 0)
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
    const u = (v, full) => (v ? v[0] * full + v[1] : 0)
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
      if (across && n.class !== 'ScrollingFrame' && total > w + 3 && n.props.AutomaticSize === undefined) problems.push(`row is wider than its frame: ${n.props.Name} ${Math.round(total)} > ${Math.round(w)}`)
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
  }
  function paint(n, parent, trail) {
    const p = n.props, el = document.createElement('div'), s = el.style
    const here = trail + '/' + p.Name
    el.setAttribute('aria-label', p.Name)
    s.cssText = `position:absolute;left:${n.x}px;top:${n.y}px;width:${n.w}px;height:${n.h}px;z-index:${p.ZIndex ?? 1};box-sizing:border-box;isolation:isolate`
    if (p.BackgroundColor3 && (p.BackgroundTransparency ?? 0) < 1) s.background = css(p.BackgroundColor3, 1 - (p.BackgroundTransparency ?? 0))
    const corner = of(n, 'UICorner')?.props.CornerRadius
    if (corner) s.borderRadius = Math.min(corner[0] * Math.min(n.w, n.h) + corner[1], Math.min(n.w, n.h) / 2) + 'px'
    const strokes = (n.children || []).filter((c) => c.class === 'UIStroke')
    for (const k of strokes) if (p.Text === undefined || p.Text === '' || k.props.ApplyStrokeMode === 'Border') s.boxShadow = `0 0 0 ${k.props.Enabled === false ? 0 : k.props.Thickness ?? 1}px ${css(k.props.Color || [0, 0, 0], 1 - (k.props.Transparency ?? 0))}`
    if (p.ClipsDescendants || n.class === 'ScrollingFrame') s.overflow = 'hidden'
    const scale = of(n, 'UIScale')?.props.Scale ?? 1
    const a = p.AnchorPoint || [0, 0]
    if (scale !== 1 || p.Rotation) { s.transformOrigin = `${a[0] * 100}% ${a[1] * 100}%`; s.transform = `scale(${scale}) rotate(${p.Rotation || 0}deg)` }
    if (n.class === 'ViewportFrame' && n.model) {
      const img = document.createElement('div')
      const src = pics[n.model]
      // The camera's field of view is vertical, so the picture is as high as the frame.
      img.style.cssText = `position:absolute;left:${(n.w - n.h) / 2}px;top:0;width:${n.h}px;height:${n.h}px;opacity:${1 - (p.ImageTransparency ?? 0)};background-size:100% 100%`
      if (!src) { img.style.background = 'magenta'; problems.push('no picture of ' + n.model) }
      else if (n.silhouette) { img.style.background = 'rgb(150,160,185)'; img.style.webkitMaskImage = `url(${src})`; img.style.webkitMaskSize = '100% 100%' }
      else img.classList.add('m-' + n.model)
      img.setAttribute('aria-label', 'Model ' + n.model)
      s.overflow = 'hidden'
      el.append(img)
    }
    if (p.Text) {
      const pad = [n.pad.PaddingLeft?.[1] || 0, n.pad.PaddingRight?.[1] || 0]
      let size = p.TextSize ?? 14
      const w = n.w - pad[0] - pad[1]
      let text = lines(p, w, size)
      if (p.TextScaled) { while (size < 100 && text.rows.length * size * 1.2 < n.h && text.width < w) text = lines(p, w, ++size); size-- }
      const row = size * 1.2, box = document.createElement('div')
      const stroke = strokes.find((k) => k.props.ApplyStrokeMode !== 'Border')
      const high = text.rows.length * row
      if (text.width > w + 1 && p.AutomaticSize === undefined && p.TextTruncate !== 'AtEnd') problems.push(`text is too long (${Math.round(text.width)} > ${Math.round(w)}): "${plain(p.Text)}" ${here}`)
      if (text.width > w + 1 && p.TextTruncate === 'AtEnd') problems.push(`text is cut (${Math.round(text.width)} > ${Math.round(w)}): "${plain(p.Text)}"`)
      if (high > n.h + 4) problems.push(`text is too high (${Math.round(high)} > ${Math.round(n.h)}): "${plain(p.Text)}" ${here}`)
      const x = p.TextXAlignment || 'Center', y = p.TextYAlignment || 'Center'
      box.style.cssText = `position:absolute;left:${pad[0]}px;width:${w}px;top:${y === 'Top' ? 0 : y === 'Bottom' ? n.h - high : (n.h - high) / 2}px;font:${fontOf(p, size)};line-height:${row}px;color:${css(p.TextColor3 || [0, 0, 0], 1 - (p.TextTransparency ?? 0))};text-align:${x.toLowerCase()};white-space:${p.TextWrapped ? 'pre-wrap' : 'pre'};${p.TextTruncate === 'AtEnd' ? 'overflow:hidden;text-overflow:ellipsis;' : ''}`
      if (stroke) { box.style.webkitTextStroke = `${(stroke.props.Thickness ?? 1) * 2}px ${css(stroke.props.Color, 1 - (stroke.props.Transparency ?? 0))}`; box.style.paintOrder = 'stroke fill' }
      if (!p.TextWrapped && x !== 'Left' && text.width > w) box.style.marginLeft = `${x === 'Center' ? (w - text.width) / 2 : w - text.width}px`, box.style.width = text.width + 'px'
      if (p.RichText) box.innerHTML = p.Text.replace(/<font color="(#\w+)">/g, '<span style="color:$1">').replace(/<\/font>/g, '</span>')
      else box.textContent = p.Text
      el.append(box)
    }
    for (const k of n.children || []) if (isGui(k) && k.props.Visible !== false) paint(k, el, here)
    parent.append(el)
  }
  const root = document.getElementById('root')
  for (const screen of scene.screens.sort((a, b) => (a.props.DisplayOrder || 0) - (b.props.DisplayOrder || 0))) {
    if (screen.props.Enabled === false) continue
    const layer = document.createElement('div')
    layer.style.cssText = 'position:absolute;inset:0'
    root.append(layer)
    for (const k of screen.children || []) if (isGui(k) && k.props.Visible !== false) { place(k, scene.width, scene.height); paint(k, layer, screen.props.Name) }
  }
  return [...new Set(problems)]
}

const sheet = (pics) => Object.entries(pics).map(([n, src]) => `.m-${n}{background-image:url(${src})}`).join('')
const names = (node, set) => { if (node.model) set.add(node.model); for (const c of node.children || []) names(c, set); return set }
const browser = await chromium.launch()
const face = `@font-face{font-family:Nunito;src:url(data:font/woff2;base64,${fs.readFileSync(font).toString('base64')});font-weight:200 1000}` +
  (fs.existsSync(font.replace('latin', 'cyrillic')) ? `@font-face{font-family:Nunito;src:url(data:font/woff2;base64,${fs.readFileSync(font.replace('latin', 'cyrillic')).toString('base64')});font-weight:200 1000;unicode-range:U+0301,U+0400-045F,U+0490-0491,U+04B0-04B1,U+2116}` : '')
const work = [...files]
await Promise.all([0, 1, 2, 3].map(async () => {
  const page = await browser.newPage()
  for (let file; (file = work.shift()); ) {
    const scene = JSON.parse(fs.readFileSync(path.join(dir, file)))
    await page.setViewportSize({ width: scene.width, height: scene.height })
    const pics = {}
    for (const s of scene.screens) for (const n of names(s, new Set())) pics[n] = picture(n)
    const back = path.join(icons, '_' + scene.back + '.png')
    const image = fs.existsSync(back) ? `url(data:image/png;base64,${fs.readFileSync(back).toString('base64')})` : 'linear-gradient(#4b8fff,#b9e4ff)'
    await page.setContent(`<style>${face}${sheet(pics)}body{margin:0}#root{position:absolute;inset:0;overflow:hidden;background:${image};background-size:cover}</style><div id=root></div>`)
    await page.evaluate(() => Promise.all([400, 600, 700, 800, 900].flatMap((w) => [document.fonts.load(`${w} 20px Nunito`, 'Ab'), document.fonts.load(`${w} 20px Nunito`, 'Яй')])))
    const problems = await page.evaluate(draw, { scene, pics })
    await page.screenshot({ path: path.join(out, file.replace('.json', '.png')) })
    if (process.env.RE_HTML) saved[file] = { name: file.replace('.json', ''), back: scene.back, width: scene.width, height: scene.height, pics, html: await page.evaluate(() => document.getElementById('root').innerHTML) }
    for (const p of problems) console.log(file.replace('.json', '') + ': ' + p)
  }
}))
await browser.close()
if (process.env.RE_HTML) {
  const list = files.map((f) => saved[f]), all = Object.assign({}, ...list.map((s) => s.pics)), backs = [...new Set(list.map((s) => s.back))]
  const css = face + sheet(all) + backs.map((b) => { const p = path.join(icons, `_${b}.png`); return `.b-${b}{background:${fs.existsSync(p) ? `url(data:image/png;base64,${fs.readFileSync(p).toString('base64')})` : 'linear-gradient(#4b8fff,#b9e4ff)'};background-size:cover}` }).join('')
  fs.writeFileSync(process.env.RE_HTML, `<!DOCTYPE html><meta charset=utf-8><title>Rocket Escape</title><style>${css}body{margin:0}.screen{position:relative;overflow:hidden;margin-bottom:80px}</style>` +
    list.map((s) => `<div class="screen b-${s.back}" aria-label="${s.name}" style="width:${s.width}px;height:${s.height}px">${s.html}</div>`).join(''))
}
