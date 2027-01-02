import {viewer} from './viewer.js'

const $ = s => document.querySelector(s)
const paths = {
  help:'M22 12a10 10 0 1 1-20 0 10 10 0 1 1 20 0M9 9a3 3 0 1 1 4.5 2.6Q12 12.5 12 14m0 3v.2',
  download:'M12 3v12m-5-5 5 5 5-5M4 15v4q0 2 2 2h12q2 0 2-2v-4',
  upload:'M12 16V3m-5 5 5-5 5 5M4 15v4q0 2 2 2h12q2 0 2-2v-4',
  down:'m6 9 6 6 6-6', right:'m9 6 6 6-6 6', left:'m15 6-6 6 6 6',
  external:'M14 4h6v6m0-6-10 10m0-9H5q-1 0-1 1v13q0 1 1 1h13q1 0 1-1v-5',
  location:'M20 10q0 5-8 12Q4 15 4 10a8 8 0 1 1 16 0M15 10a3 3 0 1 1-6 0 3 3 0 1 1 6 0',
  panorama:'M2 6Q12 10 22 6v12Q12 14 2 18zM2 16l5-5 4 4 3-2 5 3M15 10h.1',
  pair:'M3 4h7v16H3zM14 4h7v16h-7z', wipe:'M8 5H3v14h5M16 5h5v14h-5M12 2v20M8 10l-2 2 2 2m8-4 2 2-2 2',
  layers:'m12 3 10 5-10 5L2 8zM2 12l10 5 10-5M2 16l10 5 10-5',
  pin:'M8 3h8m-7 0v7l-4 4v1h14v-1l-4-4V3M12 15v7',
  grid:'M3 3h18v18H3zM9 3v18m6-18v18M3 9h18M3 15h18',
  link:'M10 13a5 5 0 0 0 7.5.5l3-3a5 5 0 0 0-7-7l-1.8 1.8M14 11a5 5 0 0 0-7.5-.5l-3 3a5 5 0 0 0 7 7l1.8-1.8',
  minus:'M5 12h14', plus:'M5 12h14M12 5v14', close:'M6 6l12 12M6 18 18 6',
  reset:'M3 4v6h6M3 10a9 9 0 1 1 1.6 7',
  expand:'M4 9V4h5m6 0h5v5m0 6v5h-5m-6 0H4v-5',
  photos:'M3 4h18v16H3zM3 17l6-6 4 4 3-3 5 5M16 8h.1',
  camera:'M2 8q0-2 2-2h3l2-3h6l2 3h3q2 0 2 2v10q0 2-2 2H4q-2 0-2-2zM16 13a4 4 0 1 1-8 0 4 4 0 1 1 8 0',
  cube:'m12 2 9 5v10l-9 5-9-5V7zM3 7l9 5 9-5m-9 5v10',
  arrows:'M9 7l-5 5 5 5m6-10 5 5-5 5',
  checklist:'m3 6 2 2 3-4m3 2h10M3 13l2 2 3-4m3 2h10M3 20l2 2 3-4m3 2h10',
  note:'M20 13v6q0 2-2 2H5q-2 0-2-2V6q0-2 2-2h7M19 2l3 3-10 10-4 1 1-4z',
  film:'M2 5h20v14H2zM6 5v14M18 5v14M2 10h4m12 0h4M2 14h4m12 0h4',
  sun:'M16 12a4 4 0 1 1-8 0 4 4 0 1 1 8 0M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1.5 1.5m11 11L19 19M5 19l1.5-1.5m11-11L19 5',
  dusk:'M2 17h20M5 21h14M6 17a6 6 0 1 1 12 0M12 8V3m-3 3 3-3 3 3M3 10l2 2m14 0 2-2',
  rain:'M6 15a5 5 0 0 1 0-10 7 7 0 0 1 13 3 4 4 0 0 1 0 7M9 14l-2 5m7-4-2 6m7-3-1 3',
}
const icon = name => `<svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="${paths[name]}"/></svg>`
document.querySelectorAll('[data-icon]').forEach(i => { i.outerHTML = icon(i.dataset.icon) })
document.querySelectorAll('button[title]').forEach(b => b.setAttribute('aria-label', b.title))

const license = 'https://creativecommons.org/licenses/by-sa/4.0/'
const esc = s => String(s).replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;')
const external = (label,url) => `<a target="_blank" rel="noopener noreferrer" href="${esc(url)}">${esc(label)} ↗</a>`
const fmt = n => String(n).padStart(2, '0')
const vec = xyz => xyz.map(v => +v.toFixed(2)).join(', ')
const dir = v => ['北','东北','东','东南','南','西南','西','西北'][Math.round(v/45)%8]
const still = id => '/stills/'+id+'.jpg'
const dialog = $('#dialog')
const display = viewer(editPin, notice)
let data, shot, photo, game, timer
const records = new Map()
const changes = new Map()

function notice(text) {
  clearTimeout(timer)
  $('#toast').textContent = text
  $('#toast').hidden = false
  timer = setTimeout(() => $('#toast').hidden = true, 3200)
}
function modal(title, body) {
  $('#dialogTitle').textContent = title
  $('#content').innerHTML = body
  dialog.showModal()
}
$('#close').onclick = () => dialog.close()
dialog.onclick = e => { if (e.target === dialog && !dialog.matches(':hover')) dialog.close() }

async function post(path, body, headers={}) {
  const resp = await fetch('/api/'+path, {method:'POST', body, headers:{'X-Reference-Desk':'1', ...headers}})
  if (resp.status === 409 && path.startsWith('remove/')) throw new Error('照片仍有关联标注，请刷新后检查')
  if (!resp.ok) throw new Error(resp.status === 409 ? '另一窗口修改了记录，请先导出备份，再刷新页面' : '本地写入失败，请检查启动窗口和磁盘空间')
  return resp.json()
}
function status() {
  const el = $('#saved')
  const failed = [...changes.values()].find(s => s.error)
  el.textContent = failed ? '保存失败 · 重试' : changes.size ? '正在保存…' : '已保存至本机'
  el.className = failed ? 'failed' : changes.size ? 'saving' : ''
  el.title = failed ? failed.error : '记录保存在本机的实景参考台资料库'
}
// Serialize writes per camera. A slow response must never overwrite newer typing.
async function flush(key) {
  const state = changes.get(key)
  if (!state || state.writing) return
  state.writing = true
  state.error = ''
  status()
  try {
    const record = records.get(key)
    do {
      state.dirty = false
      const answer = await post('record/'+key, JSON.stringify(record))
      record.revision = answer.revision
    } while (state.dirty)
    changes.delete(key)
  } catch (error) {
    state.error = error.message
    state.writing = false
    notice(state.error)
  }
  status()
}
function changed(key=shot.key, delay=0) {
  const state = changes.get(key) || {}
  state.dirty = true
  changes.set(key, state)
  clearTimeout(state.timer)
  state.timer = setTimeout(() => flush(key), delay)
  const r = records.get(key)
  $('#shots [data-key="'+key+'"]').classList.toggle('pending', !!(r.note || r.pins.length || r.done.length))
  status()
}
$('#saved').onclick = () => { for (const key of changes.keys()) flush(key) }
window.addEventListener('beforeunload', e => {
  if (changes.size) {
    for (const key of changes.keys()) flush(key)
    e.preventDefault()
    e.returnValue = ''
  }
})
document.addEventListener('visibilitychange', () => {
  if (document.hidden) for (const key of changes.keys()) flush(key)
})
function photosFor(s) {
  return [...s.photos.map(id => {
    const [name,date,author,file] = data.photos[id]
    const cc0 = data.cc0.includes(id)
    return {id,name,date,author,licenseName:cc0?'CC0 1.0':'CC BY-SA 4.0',
      licenseURL:cc0?'https://creativecommons.org/publicdomain/zero/1.0/':license,source:'https://commons.wikimedia.org/wiki/File:'+encodeURI(file),url:'/photos/'+id+'.jpg'}
  }), ...data.imports.filter(p => p.site === s.site).map(p => ({...p, url:'/api/photo/'+p.id}))]
}
function record() { return records.get(shot.key) }
function selectShot(s) {
  shot = s
  if (location.hash !== '#'+s.key) history.replaceState(null,'','#'+s.key)
  document.title = `${s.name} · ${s.title} | 实景参考台`
  $('#sites').value = s.site
  $('#landmark').textContent = s.name
  $('#address').textContent = '石家庄市 · '+s.subtitle
  $('#map').href = data.map
  $('#number').textContent = fmt(s.number)
  $('#shot').textContent = s.title
  $('#height').textContent = +s.world.eye[1].toFixed(2)+' m'
  $('#bearing').textContent = dir(s.bearing)+' '+Math.round(s.bearing)%360+'°'
  $('#fov').textContent = s.camera.fov+'°'
  $('#note').value = record().note
  $('#todo').hidden = !s.checks.length
  $('#checks').replaceChildren(...s.checks.map(text => {
    const label = document.createElement('label')
    label.innerHTML = `<input type="checkbox"><span>${esc(text)}</span>`
    const box = label.firstChild
    box.checked = record().done.includes(text)
    box.onchange = () => {
      const r = record()
      r.done = box.checked ? [...r.done,text] : r.done.filter(t => t !== text)
      count()
      changed()
    }
    return label
  }))
  count()
  for (const b of $('#shots').children) {
    b.setAttribute('aria-pressed', b.dataset.key === s.key)
    if (b.dataset.key === s.key) {
      const list = $('#shots')
      list.scrollLeft += b.getBoundingClientRect().left - list.getBoundingClientRect().left - (list.clientWidth-b.offsetWidth)/2
    }
  }
  streetOptions()
  $('#street').disabled = !s.street
  if (!s.street) display.leaveStreet()
  refreshImages()
  if (display.street) showStreet()
}
function count() {
  $('#count').textContent = shot.checks.filter(t => record().done.includes(t)).length+' / '+shot.checks.length
}
function refreshImages(keepAlignment = false) {
  const r = record()
  const photos = photosFor(shot)
  photo = photos.find(p => p.id === r.photo) || photos.find(p => p.id === shot.photo) || photos[0]
  game = Object.hasOwn(shot.stills, r.game) ? r.game : Object.keys(shot.stills)[0]
  display.setImages(photo, game ? {url:still(game),name:shot.title+' · '+shot.stills[game]} : null, keepAlignment)
  $('#photos').replaceChildren(...photos.map(p => {
    const b = document.createElement('button')
    b.title = p.name + (p.date ? ' · '+p.date : '')
    b.setAttribute('aria-pressed', p === photo)
    b.innerHTML = `<img src="${p.url}" alt="${esc(p.name)}">`
    b.onclick = () => { r.photo = p.id; refreshImages(); changed() }
    return b
  }))
  const chosen = $('#photos [aria-pressed=true]')
  if (chosen) $('#photos').scrollLeft = chosen.offsetLeft - $('#photos').firstChild.offsetLeft - $('#photos').clientWidth/2 + 24
  $('#credit').hidden = !photo
  $('#credit').textContent = photo?.date ? photo.date.replaceAll('-','.')+' · '+photo.author+' ↗' : photo?.name || ''
  $('#hours').replaceChildren(...Object.entries(shot.stills).map(([id,title]) => {
    const b = document.createElement('button')
    b.setAttribute('aria-pressed', game === id)
    b.innerHTML = icon(({日景:'sun',黄昏:'dusk',雨夜:'rain'})[title] || 'sun') + esc(title)
    b.onclick = () => { r.game = id; refreshImages(true); changed() }
    return b
  }))
  renderPins()
}
function renderPins() {
  const pins = record().pins
  display.showPins(pins.map((p,i) => [i,p]).filter(([,p]) => p.asset === (p.side === 'real' ? photo?.id : game)))
  $('#pins').replaceChildren(...pins.map((pin,index) => {
    const b = document.createElement('button')
    const target = pin.side === 'real' ? photosFor(shot).find(p=>p.id===pin.asset)?.name : shot.stills[pin.asset]
    b.title = (target || '原图已移除')+' · '+pin.text
    b.innerHTML = `<b>${fmt(index+1)}</b><span>${pin.side === 'real' ? '实景' : '游戏'} · ${esc(pin.text)}</span>`
    b.onclick = () => {
      if (display.street) display.leaveStreet()
      const field = pin.side === 'real' ? 'photo' : 'game'
      if (target) record()[field] = pin.asset
      refreshImages()
      editPin(pin,index)
    }
    return b
  }))
}
function editPin(pin,index) {
  const adding = index < 0
  if (adding) pin.asset = pin.side === 'real' ? photo.id : game
  const side = pin.side === 'real' ? '实景' : '游戏'
  modal((adding ? '添加' : '编辑')+side+'标注',
    `<p>图中位置　横向 ${(pin.x*100).toFixed(1)}%　纵向 ${(pin.y*100).toFixed(1)}%</p>
    <form><input type="text" maxlength="200" aria-label="标注内容" required placeholder="这里有哪些细节需要调整？">
    <div class="bar">${adding?'':'<button type="button" class="danger" id="removePin">删除标注</button>'}<span class="spacer"></span><button class="primary">保存标注</button></div></form>`)
  const input = $('#content input')
  input.value = pin.text
  input.focus()
  $('#content form').onsubmit = e => {
    e.preventDefault()
    if (!input.value.trim()) return
    pin.text = input.value.trim()
    if (adding) record().pins.push(pin)
    dialog.close()
    renderPins()
    changed()
  }
  if (!adding) $('#removePin').onclick = () => {
    record().pins.splice(index,1)
    dialog.close()
    renderPins()
    changed()
  }
}
// Only public desktop panorama share links. Never read or proxy the map frame.
function panoramaLink(value) {
  try {
    const url = new URL(value)
    const hash = new URLSearchParams(url.hash.slice(1))
    if (url.origin === 'https://map.baidu.com' && !url.username && !url.password &&
        /^\/@[-.\d,zth]+$/.test(url.pathname) && /^[a-z0-9]+$/i.test(hash.get('panoid') || '')) {
      url.search = ''
      return url.href
    }
  } catch {}
}
function streetOptions() {
  const list = $('#streets')
  list.replaceChildren()
  for (const [key,item] of Object.entries(data.street)) list.add(new Option(item[0],key))
  if (panoramaLink(record().custom)) list.add(new Option('我的街景机位','custom'))
  list.add(new Option('设置街景链接…','edit'))
  list.value = [...list.options].some(o => o.value === record().street && o.value !== 'edit')
    ? record().street : shot.street || Object.keys(data.street)[0]
}
function editStreet() {
  streetOptions()
  const r = record()
  modal('设置本机位的街景链接', `<p>在独立打开的百度地图中选好位置和角度，再复制浏览器地址栏中的完整全景网址。</p>
    <form><input type="text" maxlength="4096" aria-label="百度地图全景网址" placeholder="https://map.baidu.com/@…#panoid=…">
    <div class="bar"><button type="button" id="defaultStreet" class="quiet">恢复默认</button><span class="spacer"></span><button class="primary">保存并打开</button></div></form>`)
  const field = $('#content input')
  field.value = r.custom || ''
  field.oninput = () => field.setCustomValidity('')
  field.focus()
  const finish = () => { dialog.close(); streetOptions(); changed(); showStreet() }
  $('#defaultStreet').onclick = () => { delete r.custom; delete r.street; finish() }
  $('#content form').onsubmit = e => {
    e.preventDefault()
    const url = panoramaLink(field.value.trim())
    if (!url) {
      field.setCustomValidity('请粘贴百度地图网页版地址栏中含有 panoid 的完整 HTTPS 街景链接')
      return field.reportValidity()
    }
    r.custom = url
    r.street = 'custom'
    finish()
  }
}
function streetUrl(id) {
  const [,xy,pid,heading,pitch] = data.street[id]
  const rotation = heading>180 ? 360-heading : -heading
  const params = new URLSearchParams({panoid:pid,panotype:'street',heading,pitch,l:21,tn:'B_NORMAL_MAP',sc:0,newmap:1,shareurl:1,pid})
  return `https://map.baidu.com/@${xy},21z,87t,${rotation}h#${params}`
}
// Baidu's desktop controls need a wide layout even in a narrow split pane.
function fitStreet() {
  const layer = $('#streetLayer')
  const frame = layer.querySelector('iframe')
  if (!frame || !layer.clientWidth) return
  const zoom = Math.min(1, layer.clientWidth/960)
  Object.assign(frame.style, {width:100/zoom+'%', height:100/zoom+'%',
    transformOrigin:'0 0', transform:'scale('+zoom+')'})
}
new ResizeObserver(fitStreet).observe($('#streetLayer'))
function showStreet() {
  const id = $('#streets').value
  const url = id === 'custom' ? panoramaLink(record().custom) : streetUrl(id)
  display.openStreet()
  const frame = document.createElement('iframe')
  frame.title = '百度街景 · '+$('#streets').selectedOptions[0].text
  frame.referrerPolicy = 'no-referrer'
  frame.setAttribute('sandbox','allow-scripts allow-same-origin allow-forms allow-popups')
  frame.src = url
  $('#streetLayer').replaceChildren('正在打开百度地图全景…',frame)
  fitStreet()
  $('#pop').href = $('#streetLink').href = url
}
$('#street').onclick = () => display.street ? display.leaveStreet() : showStreet()
$('#streets').onchange = e => {
  if (e.target.value === 'edit') return editStreet()
  record().street = e.target.value
  changed()
  showStreet()
}
$('#reload').onclick = showStreet
$('#leaveStreet').onclick = () => display.leaveStreet()
$('#note').oninput = e => { record().note = e.target.value; changed(shot.key, 240) }

$('#credit').onclick = () => {
  const p = photo
  modal(p.name, `<img alt="${esc(p.name)}" src="${p.url}">` +
    (p.author ? `<p>${p.date}　摄影 ${p.author}</p>
     <p>${external('Wikimedia Commons 原图',p.source)}　${external(p.licenseName,p.licenseURL)}</p>
     <p>实拍角度、焦距和拍摄日期与游戏可能不同。照片用于核对外观，尺寸请查看机位参数中的建筑资料。</p>` :
    `<p>导入的本机照片 · ${esc(shot.name)}</p>
      <div class="bar"><button class="danger" id="removePhoto">移除照片</button><span class="spacer"></span><a download="${esc(p.name)}" href="${p.url}">保存原图</a></div>`))
  if (p.author) return
  $('#removePhoto').onclick = async () => {
    if ([...records.values()].some(r => r.pins.some(pin => pin.asset === p.id))) {
      $('#removePhoto').textContent = '请先删除此照片上的标注'
      return
    }
    const btn = $('#removePhoto')
    if (!btn.dataset.confirm) {
      btn.dataset.confirm = 'true'
      btn.textContent = '确认从资料库移除？'
      return
    }
    btn.disabled = true
    try {
      await post('remove/'+p.id, '{}')
      data.imports = data.imports.filter(i=>i.id!==p.id)
      for (const [key,r] of records) {
        if (r.photo === p.id) { delete r.photo; changed(key) }
      }
      dialog.close()
      refreshImages()
    } catch (error) { btn.textContent = error.message; btn.disabled = false }
  }
}
async function importPhotos(files) {
  const target = shot
  let imported = 0, failed = 0
  for (const file of files) {
    if (!['image/png','image/jpeg','image/webp'].includes(file.type) || file.size>20*1024*1024) {
      failed++
      continue
    }
    const src = URL.createObjectURL(file)
    try {
      const image = new Image()
      image.src = src
      await image.decode()
      const meta = await post('import/'+target.site, file, {'X-Photo-Name':encodeURIComponent(file.name)})
      data.imports.push(meta)
      records.get(target.key).photo = meta.id
      imported++
    } catch (error) { failed++; console.warn(error) }
    finally { URL.revokeObjectURL(src) }
  }
  if (imported) {
    changed(target.key)
    if (target.site === shot.site) {
      if (display.street) display.leaveStreet()
      refreshImages()
    }
  }
  notice(`${target.name}已导入 ${imported} 张照片` + (failed ? `，${failed} 张失败。请使用 20 MB 以内的 JPG、PNG 或 WebP，并检查本地服务` : ''))
}
$('#import').onclick = () => $('#upload').click()
$('#upload').onchange = e => { importPhotos([...e.target.files]); e.target.value = '' }
window.ondragover = e => {
  e.preventDefault()
  if (!dialog.open && e.dataTransfer.types.includes('Files')) $('#drop').hidden = false
}
window.ondragleave = e => { if (!e.relatedTarget) $('#drop').hidden = true }
window.ondrop = e => {
  e.preventDefault()
  $('#drop').hidden = true
  if (!dialog.open && e.dataTransfer.files.length) importPhotos([...e.dataTransfer.files])
}
window.onpaste = e => {
  if (!dialog.open && e.clipboardData.files.length) {
    e.preventDefault()
    importPhotos([...e.clipboardData.files])
  }
}
function source(title,url) {
  return /^https?:\/\//.test(url) ? external(title,url) : esc(url)
}
$('#params').onclick = () => {
  const s = shot, ref = s.reference
  modal('机位参数 · '+s.title, `<p>${esc(s.key)}　游戏快捷键 <code>${s.number}</code></p>
    <h3>相机坐标（米）</h3>
    <p>局部眼位　<code>${vec(s.camera.eye)}</code><br>局部目标　<code>${vec(s.camera.target)}</code></p>
    <p>世界眼位　<code>${vec(s.world.eye)}</code><br>世界目标　<code>${vec(s.world.target)}</code></p>
    <p>正北为 0°，顺时针 ${s.bearing.toFixed(1)}°，垂直视角 ${s.camera.fov}°。</p>
    ${ref ? `<h3>现实尺寸依据</h3><p>最高点 ${ref.height_m} m　首层占地约 ${ref.footprint_m2.toLocaleString()} m²
      ${ref.span_m ? `<br>东西约 ${ref.span_m[0]} m　南北约 ${ref.span_m[1]} m` : ''}</p>
      <p>${source('高度资料',ref.height_source)}　${source('平面轮廓',ref.footprint_source)}</p>` : ''}
    <div class="bar"><span class="spacer"></span><button class="primary" id="copy">复制机位 JSON</button></div>`)
  $('#copy').onclick = async e => {
    const button = e.currentTarget
    const text = JSON.stringify(s.camera,null,2)
    try {
      await navigator.clipboard.writeText(text)
      button.textContent = '已复制局部机位'
    } catch {
      const field = document.createElement('textarea')
      field.value = text
      $('#content').append(field)
      field.select()
    }
  }
}
$('#help').onclick = () => modal('使用实景参考台', `
  <p>按 <code>1 – 8</code> 选常用机位，<code>9</code> 循环查看四塔和街景，<code>W</code> 查看湾里庙，<code>← →</code> 遍历全部机位。照片拍摄时间和视角各异，点击照片下方的日期可核对原始出处。</p>
  <h3>对齐实景与游戏</h3>
  <p>拖动平移，滚轮缩放。关闭联动后可单独调一张图，滑动和叠加模式可选择要调整的图层。双击或按 <code>0</code> 复位。</p>
  <p><code>P</code> 标注　<code>G</code> 参考线　<code>F</code> 展开　<code>Esc</code> 退出</p>
  <h3>在线街景与本机照片</h3>
  <p>点击「百度街景」联网打开地图分享页，可沿街查看。街景位置与游戏机位近似。加载受限时可独立打开，或点击地标旁的地址进入地图，选择全景。</p>
  <p>可拖入或粘贴 JPG、PNG、WebP，每张不超过 20 MB。同地标的机位共享导入照片，点击文件名可移除。</p>
  <h3>保存与导出</h3>
  <p>笔记和标注按机位自动保存至本机。导出的 Markdown 包含全部机位、核对项、图源和标注坐标。导入照片的原件保存在本地资料库中。</p>`)

function report() {
  const lines = ['# 像素中国 · '+data.city+' · 实景核对记录','',
    '机位单位为米，朝向以正北为 0° 顺时针计算。图片位置百分比以左上角为原点。','']
  for (const s of data.shots) {
    const r = records.get(s.key), photos = photosFor(s)
    const pic = photos.find(p=>p.id===(r.photo||s.photo)) || photos[0]
    const gameID = Object.hasOwn(s.stills,r.game) ? r.game : Object.keys(s.stills)[0]
    lines.push(`## ${fmt(s.number)}　${s.name} · ${s.title}`,'',
      `- 机位 \`${s.key}\`，眼位 [${vec(s.world.eye)}]，目标 [${vec(s.world.target)}]，朝向 ${s.bearing.toFixed(1)}°，垂直视角 ${s.camera.fov}°`)
    if (gameID) lines.push(`- 游戏截图 \`views/${gameID}.png\`（${s.stills[gameID]}）`)
    const street = Object.hasOwn(data.street,r.street) ? r.street : s.street
    if (r.street === 'custom' && panoramaLink(r.custom)) lines.push(`- [我的街景机位](<${panoramaLink(r.custom)}>)`)
    else if (street) lines.push(`- [百度街景预设 · ${data.street[street][0]}](${streetUrl(street)})`)
    const used = new Set([pic?.id,...r.pins.map(pin=>pin.asset)])
    for (const p of photos.filter(p=>used.has(p.id))) {
      lines.push(p.source ? `- [${p.name}](${p.source}) · ${p.author} · ${p.date} · [${p.licenseName}](${p.licenseURL})` : '- 本机照片 '+esc(p.name))
    }
    if (s.reference) {
      const ref = s.reference
      lines.push(`- 现实参考　最高点 ${ref.height_m} m，首层占地约 ${ref.footprint_m2} m²`,
        `- 高度依据　${ref.height_source}`,`- 平面依据　${ref.footprint_source}`)
    }
    lines.push('',...s.checks.map(t => `- [${r.done.includes(t)?'x':' '}] ${t}`),'')
    if (r.note) lines.push(esc(r.note),'')
    r.pins.forEach((p,i) => {
      const name = p.side === 'real' ? photos.find(pic=>pic.id===p.asset)?.name : '游戏 · '+s.stills[p.asset]
      lines.push(`${i+1}. ${esc(name || p.asset)}（${(p.x*100).toFixed(1)}%, ${(p.y*100).toFixed(1)}%）　${esc(p.text)}`)
    })
    lines.push('')
  }
  return lines.join('\n')
}
$('#export').onclick = () => {
  const a = document.createElement('a')
  a.href = URL.createObjectURL(new Blob([report()], {type:'text/markdown;charset=utf-8'}))
  a.download = '实景核对记录-'+new Date().toLocaleDateString('sv-SE')+'.md'
  a.click()
  setTimeout(() => URL.revokeObjectURL(a.href), 5000)
}
function move(delta) {
  const list = data.shots
  selectShot(list[(list.indexOf(shot)+delta+list.length)%list.length])
}
$('#prev').onclick = () => move(-1)
$('#next').onclick = () => move(1)
$('#sites').onchange = e => selectShot(data.shots.find(s => s.site === e.target.value))
window.addEventListener('keydown', e => {
  if (!shot || dialog.open || e.ctrlKey || e.metaKey || e.altKey || e.isComposing) return
  if (e.target.matches('input,textarea,select,[contenteditable]')) return
  const key = e.key.toLowerCase()
  if (key === 'escape') { display.escape(); return }
  if (key === 'w' && data.shots.some(s => s.tour === '0')) {
    const tour = data.shots.filter(s => s.tour === '0')
    selectShot(tour[(tour.indexOf(shot)+1)%tour.length])
  }
  else if (key === '9' && data.shots.some(s => s.exterior)) {
    const tour = data.shots.filter(s => s.exterior)
    selectShot(tour[(tour.indexOf(shot)+1)%tour.length])
  }
  else if (/^[1-9]$/.test(key) && data.shots[+key-1]) selectShot(data.shots[+key-1])
  else if (key === 'arrowleft' || key === 'arrowright') move(key === 'arrowleft' ? -1 : 1)
  else {
    const button = ({p:'pin',g:'grid',f:'expand','0':'reset','-':'minus','=':'plus','+':'plus'})[key]
    if (!button || (display.street && button !== 'expand')) return
    $('#'+button).click()
  }
  e.preventDefault()
})

async function init() {
  const response = await fetch('/api/catalog')
  if (!response.ok) throw new Error('本机资料库读取失败')
  data = await response.json()
  const sites = new Map()
  for (const s of data.shots) {
    sites.set(s.site,s.name)
    const r = data.records[s.key] || {revision:0, note:'', done:[], pins:[]}
    records.set(s.key,r)
    const b = document.createElement('button')
    b.dataset.key = s.key
    b.title = `${s.name} · ${s.title}（${s.number}）`
    const first = Object.keys(s.stills)[0]
    b.innerHTML = (first ? `<img alt="" src="${still(first)}">` : '<div class="no-thumb"></div>') +
      `<b>${fmt(s.number)}</b><span>${esc(s.title)}</span>`
    b.classList.toggle('pending', !!(r.note || r.pins.length || r.done.length))
    b.onclick = () => selectShot(s)
    $('#shots').append(b)
  }
  for (const [key,name] of sites) $('#sites').add(new Option(name,key))
  $('#total').textContent = data.shots.length
  $('#keyHint').textContent = data.shots.some(s => s.exterior) ? '1 – 8 机位 · 9 万象城 · W 湾里庙' : '按数字键 1 – '+Math.min(9,data.shots.length)+' 切换'
  $('main').hidden = false
  selectShot(data.shots.find(s=>'#'+s.key===location.hash) || data.shots[0])
  status()
}
init().catch(error => {
  console.error(error)
  $('#error').textContent = '读取实景参考台失败，请检查启动窗口后刷新。'+error.message
  $('#error').hidden = false
})
