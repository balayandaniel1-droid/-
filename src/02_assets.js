/* =====================================================================
   9. ТЕКСТУРЫ ОКРУЖЕНИЯ
   ===================================================================== */
const TEX = {};

function makeSoftTex() {
  return canvasTex(64, 64, (g, w, h) => {
    const gr = g.createRadialGradient(w / 2, h / 2, 0, w / 2, h / 2, w / 2);
    gr.addColorStop(0, 'rgba(255,255,255,1)');
    gr.addColorStop(0.35, 'rgba(255,255,255,0.55)');
    gr.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = gr;
    g.fillRect(0, 0, w, h);
  }, { srgb: false });
}
function makeBlobTex() {
  return canvasTex(64, 64, (g, w, h) => {
    const gr = g.createRadialGradient(w / 2, h / 2, 0, w / 2, h / 2, w / 2);
    gr.addColorStop(0, 'rgba(0,0,0,0.55)');
    gr.addColorStop(0.6, 'rgba(0,0,0,0.25)');
    gr.addColorStop(1, 'rgba(0,0,0,0)');
    g.fillStyle = gr;
    g.fillRect(0, 0, w, h);
  }, { srgb: false });
}
function makePoolTex() {
  return canvasTex(128, 128, (g, w, h) => {
    const gr = g.createRadialGradient(w / 2, h / 2, 0, w / 2, h / 2, w / 2);
    gr.addColorStop(0, 'rgba(255,255,255,0.95)');
    gr.addColorStop(0.3, 'rgba(255,255,255,0.45)');
    gr.addColorStop(0.7, 'rgba(255,255,255,0.1)');
    gr.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = gr;
    g.fillRect(0, 0, w, h);
  }, { srgb: false });
}

function makeFacade(kind, seed) {
  const R = seeded(seed);
  const S = 512, C = 128;
  const lit = [];
  for (let i = 0; i < 16; i++) lit.push(R());
  const map = canvasTex(S, S, (g) => {
    if (kind === 'brick') {
      g.fillStyle = '#9a5a44';
      g.fillRect(0, 0, S, S);
      for (let y = 0; y < S; y += 8) {
        const off = (y / 8) % 2 ? 11 : 0;
        for (let x = -22; x < S; x += 22) {
          const t = R();
          g.fillStyle = t < 0.33 ? '#8d4f3b' : t < 0.66 ? '#a4644c' : '#955741';
          g.fillRect(x + off + 1, y + 1, 20, 6);
        }
      }
      g.globalAlpha = 0.08;
      speckle(g, 0, 0, S, S, 2500, ['#000', '#fff'], 1, 2, R);
      g.globalAlpha = 1;
    } else if (kind === 'glass') {
      const gr = g.createLinearGradient(0, 0, 0, S);
      gr.addColorStop(0, '#2b4357');
      gr.addColorStop(1, '#1a2a38');
      g.fillStyle = gr;
      g.fillRect(0, 0, S, S);
    } else {
      g.fillStyle = '#d9d6cf';
      g.fillRect(0, 0, S, S);
      g.globalAlpha = 0.07;
      speckle(g, 0, 0, S, S, 3000, ['#000', '#fff', '#888'], 1, 3, R);
      g.globalAlpha = 1;
    }
    for (let cy = 0; cy < 4; cy++) {
      for (let cx = 0; cx < 4; cx++) {
        const x0 = cx * C, y0 = cy * C;
        if (kind === 'glass') {
          g.fillStyle = '#5b6874';
          g.fillRect(x0, y0, 4, C);
          g.fillRect(x0, y0 + C - 22, C, 22);
          g.fillStyle = '#3a4550';
          g.fillRect(x0, y0 + C - 22, C, 3);
          const rg = g.createLinearGradient(x0, y0, x0 + C, y0 + C - 22);
          rg.addColorStop(0, 'rgba(255,255,255,0.10)');
          rg.addColorStop(0.5, 'rgba(255,255,255,0.0)');
          rg.addColorStop(1, 'rgba(255,255,255,0.06)');
          g.fillStyle = rg;
          g.fillRect(x0 + 4, y0, C - 4, C - 22);
        } else {
          const mx = kind === 'brick' ? 0.26 : 0.14;
          const wx = x0 + C * mx, wy = y0 + C * 0.2, ww = C * (1 - mx * 2), wh = C * 0.58;
          if (kind === 'brick') {
            g.fillStyle = '#d8d2c6';
            g.fillRect(wx - 5, wy - 9, ww + 10, 8);
            g.fillRect(wx - 4, wy + wh, ww + 8, 6);
            g.fillStyle = '#ece8e0';
            g.fillRect(wx - 3, wy - 3, ww + 6, wh + 6);
          } else {
            g.fillStyle = '#b9b5ad';
            g.fillRect(x0, y0 + C - 10, C, 10);
            g.fillStyle = '#8f8b84';
            g.fillRect(wx - 3, wy - 3, ww + 6, wh + 6);
          }
          const gg = g.createLinearGradient(wx, wy, wx, wy + wh);
          gg.addColorStop(0, '#30465a');
          gg.addColorStop(1, '#16222e');
          g.fillStyle = gg;
          g.fillRect(wx, wy, ww, wh);
          g.fillStyle = 'rgba(255,255,255,0.09)';
          g.beginPath();
          g.moveTo(wx, wy + wh * 0.7);
          g.lineTo(wx + ww * 0.55, wy);
          g.lineTo(wx + ww * 0.8, wy);
          g.lineTo(wx, wy + wh);
          g.fill();
          g.fillStyle = kind === 'brick' ? '#ece8e0' : '#8f8b84';
          g.fillRect(wx + ww / 2 - 2, wy, 4, wh);
          if (lit[cy * 4 + cx] > 0.72) {
            g.fillStyle = 'rgba(230,225,215,0.75)';
            for (let k = 0; k < 6; k++) g.fillRect(wx, wy + k * 7, ww, 4);
          }
        }
      }
    }
  });
  map.wrapS = map.wrapT = THREE.RepeatWrapping;
  const rough = canvasTex(S, S, (g) => {
    g.fillStyle = kind === 'glass' ? '#1c1c1c' : '#e2e2e2';
    g.fillRect(0, 0, S, S);
    for (let cy = 0; cy < 4; cy++) {
      for (let cx = 0; cx < 4; cx++) {
        const x0 = cx * C, y0 = cy * C;
        if (kind === 'glass') {
          g.fillStyle = '#909090';
          g.fillRect(x0, y0, 4, C);
          g.fillRect(x0, y0 + C - 22, C, 22);
        } else {
          const mx = kind === 'brick' ? 0.26 : 0.14;
          g.fillStyle = '#181818';
          g.fillRect(x0 + C * mx, y0 + C * 0.2, C * (1 - mx * 2), C * 0.58);
        }
      }
    }
  }, { srgb: false });
  rough.wrapS = rough.wrapT = THREE.RepeatWrapping;
  const emis = canvasTex(S, S, (g) => {
    g.fillStyle = '#000';
    g.fillRect(0, 0, S, S);
    for (let cy = 0; cy < 4; cy++) {
      for (let cx = 0; cx < 4; cx++) {
        const l = lit[cy * 4 + cx];
        if (l > 0.42) continue;
        const x0 = cx * C, y0 = cy * C;
        const warm = l < 0.33;
        const col = warm ? (l < 0.15 ? '#ffd08a' : '#ffbf6b') : '#bcd4ff';
        if (kind === 'glass') {
          g.fillStyle = col;
          g.globalAlpha = 0.55;
          g.fillRect(x0 + 6, y0 + 4, C - 10, C - 30);
          g.globalAlpha = 1;
        } else {
          const mx = kind === 'brick' ? 0.26 : 0.14;
          const wx = x0 + C * mx, wy = y0 + C * 0.2, ww = C * (1 - mx * 2), wh = C * 0.58;
          const gr = g.createLinearGradient(wx, wy, wx, wy + wh);
          gr.addColorStop(0, col);
          gr.addColorStop(1, warm ? '#7a4a1e' : '#3a4a70');
          g.fillStyle = gr;
          g.fillRect(wx, wy, ww, wh);
          g.fillStyle = '#000';
          g.fillRect(wx + ww / 2 - 2, wy, 4, wh);
        }
      }
    }
  });
  emis.wrapS = emis.wrapT = THREE.RepeatWrapping;
  return { map, rough, emis };
}

function makeTextTex(lines, opt) {
  const w = opt.w || 512, h = opt.h || 128;
  return canvasTex(w, h, (g) => {
    g.fillStyle = opt.bg || 'rgba(0,0,0,0)';
    g.fillRect(0, 0, w, h);
    if (opt.border) {
      g.strokeStyle = opt.border;
      g.lineWidth = 10;
      g.strokeRect(5, 5, w - 10, h - 10);
    }
    g.textAlign = 'center';
    g.textBaseline = 'middle';
    g.lineJoin = 'round';
    lines.forEach((ln) => {
      g.font = ln.font;
      if (ln.stroke) {
        g.strokeStyle = ln.stroke;
        const px = /(\d+)px/.exec(ln.font);
        g.lineWidth = Math.max(5, (px ? Number(px[1]) : 40) * 0.17);
        g.strokeText(ln.text, w / 2, ln.y * h);
      }
      g.fillStyle = ln.color || '#fff';
      g.fillText(ln.text, w / 2, ln.y * h);
    });
  });
}

function initTextures() {
  TEX.soft = makeSoftTex();
  TEX.blob = makeBlobTex();
  TEX.pool = makePoolTex();
  TEX.facade = {
    office: makeFacade('office', 11),
    brick: makeFacade('brick', 23),
    glass: makeFacade('glass', 37)
  };
}

/* =====================================================================
   10. ГОРОД: здания (текстурные фасады), реквизит
   ===================================================================== */
const PLANE1 = new THREE.PlaneGeometry(1, 1);
PLANE1.userData.shared = true;

class CityBuilder {
  constructor(seed) {
    this.walls = { office: [], brick: [], glass: [] };
    this.mb = new MB();
    this.R = seeded(seed || 1);
  }
  building(x, z, w, d, h, kind, tint) {
    const cell = 12.8;
    const R = this.R;
    const c = new THREE.Color(tint === undefined ? 0xffffff : tint);
    const faces = [
      { nx: 0, nz: 1, len: w, cx: x, cz: z + d / 2 },
      { nx: 0, nz: -1, len: w, cx: x, cz: z - d / 2 },
      { nx: 1, nz: 0, len: d, cx: x + w / 2, cz: z },
      { nx: -1, nz: 0, len: d, cx: x - w / 2, cz: z }
    ];
    const vOff = 0;
    for (const f of faces) {
      const m = new THREE.Matrix4().compose(
        new V3(f.cx, h / 2, f.cz),
        new THREE.Quaternion().setFromAxisAngle(new V3(0, 1, 0), Math.atan2(f.nx, f.nz)),
        new V3(f.len, h, 1)
      );
      const uOff = Math.floor(R() * 4) * 0.25;
      this.walls[kind].push({ geo: PLANE1, m, c, uvs: [f.len / cell, h / cell, uOff, vOff] });
    }
    // крыша, парапет, техника на крыше
    const mb = this.mb;
    const roofC = 0x55585e;
    mb.box('concrete', roofC, w - 0.1, 0.3, d - 0.1, x, h - 0.1, z);
    const pc = kind === 'brick' ? 0x7d4a3a : kind === 'glass' ? 0x3b4651 : 0xb8b4ad;
    mb.box('concrete', pc, w + 0.3, 0.9, 0.35, x, h + 0.45, z + d / 2);
    mb.box('concrete', pc, w + 0.3, 0.9, 0.35, x, h + 0.45, z - d / 2);
    mb.box('concrete', pc, 0.35, 0.9, d + 0.3, x + w / 2, h + 0.45, z);
    mb.box('concrete', pc, 0.35, 0.9, d + 0.3, x - w / 2, h + 0.45, z);
    const n = Math.max(1, Math.floor((w * d) / 120));
    for (let i = 0; i < n; i++) {
      const ux = x + (R() - 0.5) * (w - 4), uz = z + (R() - 0.5) * (d - 4);
      if (R() < 0.6) {
        mb.rb('metal', 0x9aa0a6, 2.2, 1.4, 1.6, 0.08, ux, h + 0.7, uz);
        mb.cyl('metal', 0x4a4f55, 0.45, 0.12, ux, h + 1.46, uz);
      } else {
        mb.cyl('matte', 0x6b5a48, 1.1, 2.2, ux, h + 2.0, uz, 0, 0, 0, 14);
        mb.add('matte', G.cone(14), 0x5a4b3c, ux, h + 3.4, uz, 0, 0, 0, 2.3, 0.6, 2.3);
        for (let k = 0; k < 4; k++) mb.box('metal', 0x3b3f44, 0.12, 1.0, 0.12, ux + (k < 2 ? -0.8 : 0.8), h + 0.5, uz + (k % 2 ? -0.8 : 0.8));
      }
    }
    // цокольный этаж темнее
    mb.box('concrete', kind === 'brick' ? 0x5c3a2f : 0x6d6a66, w + 0.06, 1.1, d + 0.06, x, 0.55, z);
  }
  build(preset) {
    const g = new THREE.Group();
    for (const kind of ['office', 'brick', 'glass']) {
      const parts = this.walls[kind];
      if (!parts.length) continue;
      const f = TEX.facade[kind];
      const mat = new THREE.MeshStandardMaterial({
        map: f.map,
        roughnessMap: f.rough,
        emissiveMap: f.emis,
        emissive: 0xffffff,
        emissiveIntensity: preset.windows * (kind === 'glass' ? 0.7 : 1),
        vertexColors: true,
        roughness: 1,
        metalness: kind === 'glass' ? 0.4 : 0.05,
        envMapIntensity: kind === 'glass' ? 1.3 : 1.0
      });
      mat.userData.owned = true;
      const mesh = new THREE.Mesh(mergeParts(parts, true), mat);
      mesh.castShadow = true;
      mesh.receiveShadow = true;
      g.add(mesh);
    }
    const rest = this.mb.build({ receive: true });
    rest.children.forEach((m) => { m.receiveShadow = true; });
    g.add(rest);
    return g;
  }
}

// Подготовленные «листвы» для деревьев: икосаэдры со случайными неровностями
function leafGeo(seed) {
  return cached('leaf' + seed, () => {
    // гладкая «облачная» крона: сфера с плавным шумом, без граней
    const R = seeded(seed * 97 + 5);
    const g = new THREE.SphereGeometry(0.5, 18, 12);
    const p = g.attributes.position;
    const v = new V3();
    const lobes = [];
    for (let i = 0; i < 6; i++) lobes.push(new V3(R() - 0.5, R() - 0.5, R() - 0.5).normalize());
    for (let i = 0; i < p.count; i++) {
      v.fromBufferAttribute(p, i);
      const n = v.clone().normalize();
      let k = 0.86;
      for (const l of lobes) k += Math.max(0, n.dot(l)) ** 3 * 0.16;
      k += Math.sin(n.x * 9 + seed) * Math.sin(n.y * 7) * Math.sin(n.z * 8) * 0.04;
      v.multiplyScalar(k);
      p.setXYZ(i, v.x, v.y, v.z);
    }
    g.computeVertexNormals();
    return g;
  });
}

function propTree(mb, x, z, s, R) {
  s = s || 1;
  const r = R || Math.random;
  mb.push().tr(x, 0, z).sc(s);
  mb.cyl('wood', 0x4b3627, 0.16, 3.0, 0, 1.5, 0, 0, 0, 0, 8);
  mb.cyl('wood', 0x4b3627, 0.07, 1.2, 0.35, 2.6, 0, 0, 0, -0.7, 6);
  const greens = [0x30502a, 0x3a5f2c, 0x456c33, 0x2a4723, 0x4f7438, 0x37562a];
  mb.add('foliage', leafGeo(5), 0x2c4824, 0, 4.4, 0, 0, r() * 3, 0, 2.6, 2.2, 2.6);
  const n = 10;
  for (let i = 0; i < n; i++) {
    const a = (i / n) * Math.PI * 2 + r() * 0.6;
    const up = r();
    const rr = 0.7 + r() * 0.9 * (1 - up * 0.5);
    const sz = 1.3 + r() * 0.7;
    const y = 3.4 + up * 2.4;
    const c = new THREE.Color(greens[Math.floor(r() * greens.length)]).multiplyScalar(0.8 + up * 0.35);
    mb.add('foliage', leafGeo(1 + (i % 4)), c, Math.cos(a) * rr, y, Math.sin(a) * rr, r() * 3, r() * 3, 0, sz, sz * 0.85, sz);
  }
  mb.pop();
}

function propCar(mb, x, z, ry, color) {
  mb.push().tr(x, 0, z).ry(ry);
  mb.rb('plastic', color, 1.86, 0.62, 4.3, 0.24, 0, 0.66, 0, 0, 0, 0, 3);
  mb.rb('plastic', color, 1.62, 0.56, 2.25, 0.22, 0, 1.14, -0.25, 0, 0, 0, 3);
  mb.rb('glass', 0x0e141c, 1.66, 0.4, 2.3, 0.16, 0, 1.17, -0.25);
  mb.rb('matte', 0x1b1d20, 1.9, 0.22, 0.3, 0.08, 0, 0.5, 2.12);
  mb.rb('matte', 0x1b1d20, 1.9, 0.22, 0.3, 0.08, 0, 0.5, -2.12);
  [[0.84, 1.38], [-0.84, 1.38], [0.84, -1.38], [-0.84, -1.38]].forEach((w) => {
    mb.cyl('matte', 0x141414, 0.37, 0.28, w[0], 0.37, w[1], 0, 0, Math.PI / 2, 18);
    mb.cyl('metal', 0xa8adb3, 0.2, 0.3, w[0], 0.37, w[1], 0, 0, Math.PI / 2, 12);
  });
  mb.box('glow', 0xfff3d1, 0.36, 0.12, 0.05, 0.62, 0.78, 2.16);
  mb.box('glow', 0xfff3d1, 0.36, 0.12, 0.05, -0.62, 0.78, 2.16);
  mb.box('glow', 0xc81818, 0.4, 0.1, 0.05, 0.62, 0.8, -2.16);
  mb.box('glow', 0xc81818, 0.4, 0.1, 0.05, -0.62, 0.8, -2.16);
  mb.pop();
}

function propLamp(mb, x, z, ry, lit) {
  mb.push().tr(x, 0, z).ry(ry);
  mb.cyl('metal', 0x2b2e33, 0.22, 0.5, 0, 0.25, 0, 0, 0, 0, 10);
  mb.cyl('metal', 0x2b2e33, 0.08, 6.2, 0, 3.3, 0, 0, 0, 0, 8);
  mb.box('metal', 0x2b2e33, 0.1, 0.1, 1.6, 0, 6.35, 0.75);
  mb.rb('metal', 0x2b2e33, 0.42, 0.16, 0.7, 0.05, 0, 6.3, 1.55);
  mb.box(lit ? 'glow' : 'plastic', lit ? 0xfff0c8 : 0xdedcd4, 0.32, 0.03, 0.56, 0, 6.21, 1.55);
  mb.pop();
}

function propBench(mb, x, z, ry) {
  mb.push().tr(x, 0, z).ry(ry);
  for (let i = 0; i < 3; i++) mb.box('wood', 0x7a5236, 1.9, 0.06, 0.13, 0, 0.5, -0.17 + i * 0.17);
  for (let i = 0; i < 2; i++) mb.box('wood', 0x7a5236, 1.9, 0.12, 0.05, 0, 0.72 + i * 0.17, -0.3, -0.15);
  mb.box('metal', 0x26282c, 0.07, 0.5, 0.5, -0.8, 0.25, -0.05);
  mb.box('metal', 0x26282c, 0.07, 0.5, 0.5, 0.8, 0.25, -0.05);
  mb.pop();
}

function propBin(mb, x, z) {
  mb.cyl('plastic', 0x2f4d3a, 0.28, 0.95, x, 0.475, z, 0, 0, 0, 12);
  mb.cyl('metal', 0x26282c, 0.3, 0.06, x, 0.96, z, 0, 0, 0, 12);
}

function propCone(mb, x, z) {
  mb.box('plastic', 0xd2541c, 0.42, 0.05, 0.42, x, 0.025, z);
  mb.add('plastic', G.cylT(0.04, 0.17, 12), 0xe8621f, x, 0.38, z, 0, 0, 0, 1, 0.66, 1);
  mb.add('plastic', G.cylT(0.11, 0.125, 12), 0xf2f2ee, x, 0.36, z, 0, 0, 0, 1, 0.1, 1);
}

function propJersey(mb, x, z, ry, color) {
  mb.push().tr(x, 0, z).ry(ry);
  mb.rb('concrete', color || 0xb9b6af, 0.6, 0.35, 2.0, 0.05, 0, 0.175, 0);
  mb.rb('concrete', color || 0xb9b6af, 0.32, 0.55, 2.0, 0.05, 0, 0.62, 0);
  mb.box('plastic', 0xd43c2a, 0.34, 0.1, 1.96, 0, 0.78, 0);
  mb.pop();
}

function propDumpster(mb, x, z, ry, color) {
  mb.push().tr(x, 0, z).ry(ry);
  mb.rb('metal', color || 0x2f5d3a, 1.8, 1.2, 1.1, 0.06, 0, 0.75, 0);
  mb.rb('plastic', 0x1d1f22, 1.85, 0.08, 1.15, 0.03, 0, 1.38, -0.02, -0.08);
  [[-0.75, -0.42], [0.75, -0.42], [-0.75, 0.42], [0.75, 0.42]].forEach((w) => mb.cyl('matte', 0x111111, 0.08, 0.08, w[0], 0.08, w[1], 0, 0, Math.PI / 2, 8));
  mb.pop();
}

function containerGeo() {
  return cached('container', () => {
    const g = new THREE.BoxGeometry(2.44, 2.6, 6.06, 1, 1, 30);
    const p = g.attributes.position;
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i), z = p.getZ(i);
      if (Math.abs(Math.abs(x) - 1.22) < 1e-3 && Math.abs(Math.abs(z) - 3.03) > 1e-3) {
        const k = Math.round((z + 3.03) / (6.06 / 30));
        if (k % 2) p.setX(i, x + Math.sign(x) * 0.06);
      }
    }
    g.computeVertexNormals();
    return g;
  });
}
function propContainer(mb, x, y, z, ry, color) {
  mb.push().tr(x, y, z).ry(ry);
  mb.add('metal', containerGeo(), color, 0, 1.3, 0);
  mb.box('metal', 0x2a2c2f, 2.5, 0.12, 0.12, 0, 2.6, 3.0);
  mb.box('metal', 0x2a2c2f, 2.5, 0.12, 0.12, 0, 0.06, 3.0);
  for (let i = -1; i <= 1; i += 2) mb.box('metal', 0x2a2c2f, 0.06, 2.4, 0.06, i * 0.35, 1.3, 3.06);
  mb.pop();
}

function propCrane(mb, x, z, ry, color) {
  mb.push().tr(x, 0, z).ry(ry);
  const c = color || 0xd99a1e;
  for (const lx of [-4, 4]) {
    for (const lz of [-5, 5]) {
      mb.box('metal', c, 0.7, 22, 0.7, lx, 11, lz);
    }
    mb.box('metal', c, 0.5, 0.5, 10, lx, 10, 0);
    mb.box('metal', c, 0.5, 0.5, 10, lx, 21, 0);
    for (let h = 2; h < 21; h += 4) mb.box('metal', c, 0.25, 0.25, 11, lx, h, 0, Math.atan2(4, 10) * (h % 8 ? 1 : -1), 0, 0);
  }
  mb.box('metal', c, 9, 0.7, 0.7, 0, 22, -5);
  mb.box('metal', c, 9, 0.7, 0.7, 0, 22, 5);
  mb.box('metal', c, 1.4, 1.4, 46, 0, 23, 6);
  mb.rb('metal', 0x2d3238, 2.6, 2.2, 2.6, 0.1, 0, 21.2, 9);
  mb.box('glass', 0x0f1820, 2.64, 0.8, 1.6, 0, 21.4, 9.2);
  mb.box('metal', 0x2a2c2f, 0.08, 9, 0.08, 0, 18, 18);
  mb.rb('metal', 0x2a2c2f, 2.6, 0.5, 6.2, 0.05, 0, 13.4, 18);
  mb.box('glow', 0xff2d2d, 0.3, 0.3, 0.3, 0, 24, 29);
  mb.pop();
}

function propTank(mb, x, z, r, h, color) {
  mb.cyl('metal', color || 0xb9bcc0, r, h, x, h / 2, z, 0, 0, 0, 28);
  mb.add('metal', G.hemi(28), color || 0xb9bcc0, x, h, z, 0, 0, 0, r * 2, r * 0.7, r * 2);
  for (let i = 1; i < 4; i++) mb.cyl('metal', 0x7d8186, r + 0.04, 0.12, x, (h * i) / 4, z, 0, 0, 0, 28);
  mb.box('metal', 0x3b3f44, 0.1, h, 0.1, x + r + 0.15, h / 2, z);
}

function propPipe(mb, x1, z1, x2, z2, y, r, color) {
  const dx = x2 - x1, dz = z2 - z1;
  const len = Math.hypot(dx, dz);
  mb.seg('metal', color || 0x8b6f4e, [x1, y, z1], [x2, y, z2], r, 12);
  const n = Math.floor(len / 8);
  for (let i = 0; i <= n; i++) {
    const t = n ? i / n : 0.5;
    const px = x1 + dx * t, pz = z1 + dz * t;
    mb.box('metal', 0x3b3f44, 0.18, y, 0.18, px, y / 2, pz);
  }
}

function propFloodlight(mb, x, z, ry, lit) {
  mb.push().tr(x, 0, z).ry(ry);
  mb.box('metal', 0x3a3d42, 0.35, 11, 0.35, 0, 5.5, 0);
  mb.box('metal', 0x3a3d42, 2.4, 0.2, 0.3, 0, 11, 0.2);
  for (let i = -1; i <= 1; i++) {
    mb.rb('metal', 0x24262a, 0.6, 0.5, 0.35, 0.05, i * 0.75, 11.3, 0.4, -0.5);
    mb.box(lit ? 'glow' : 'plastic', lit ? 0xf4f6ff : 0xcfd3d8, 0.5, 0.4, 0.04, i * 0.75, 11.26, 0.6, -0.5);
  }
  mb.pop();
}

function propFence(mb, x1, z1, x2, z2, h) {
  const dx = x2 - x1, dz = z2 - z1;
  const len = Math.hypot(dx, dz);
  const n = Math.max(1, Math.round(len / 3));
  const ry = Math.atan2(dx, dz);
  for (let i = 0; i <= n; i++) {
    const t = i / n;
    mb.cyl('metal', 0x4c5056, 0.05, h, x1 + dx * t, h / 2, z1 + dz * t, 0, 0, 0, 6);
  }
  for (const y of [0.3, h * 0.55, h - 0.05]) mb.seg('metal', 0x4c5056, [x1, y, z1], [x2, y, z2], 0.03, 6);
}

function propPallet(mb, x, z, ry, n) {
  mb.push().tr(x, 0, z).ry(ry);
  mb.box('wood', 0x8a6a45, 1.2, 0.14, 1.0, 0, 0.07, 0);
  for (let i = 0; i < (n || 2); i++) mb.rb('wood', i % 2 ? 0x9b7a4f : 0x8c6b44, 0.55, 0.45, 0.9, 0.03, -0.29 + (i % 2) * 0.58, 0.37 + Math.floor(i / 2) * 0.46, 0);
  mb.pop();
}

function lampPools(points, color, size) {
  const parts = points.map((p) => ({ geo: PLANE1, m: new THREE.Matrix4().compose(new V3(p[0], 0.06, p[1]), new THREE.Quaternion().setFromAxisAngle(new V3(1, 0, 0), -Math.PI / 2), new V3(size, size, 1)), c: new THREE.Color(color) }));
  const mat = new THREE.MeshBasicMaterial({ map: TEX.pool, vertexColors: true, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, toneMapped: false });
  mat.userData.owned = true;
  const mesh = new THREE.Mesh(mergeParts(parts, true), mat);
  mesh.renderOrder = 2;
  return mesh;
}

function blobShadow(size) {
  const mat = new THREE.MeshBasicMaterial({ map: TEX.blob, transparent: true, depthWrite: false });
  mat.userData.owned = true;
  const m = new THREE.Mesh(PLANE1, mat);
  m.rotation.x = -Math.PI / 2;
  m.scale.set(size, size, 1);
  m.position.y = 0.04;
  m.renderOrder = 1;
  return m;
}
