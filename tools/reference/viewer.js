// Coordinates stay in the unscaled image, including when a pane is clipped.
const $ = selector => document.querySelector(selector)
const clamp = (v, min, max) => Math.max(min, Math.min(max, v))
const pressed = (el, value) => el.setAttribute('aria-pressed', String(value))

function pane(id) {
  const node = $('#' + id)
  return {id, node, plane: node.querySelector('.plane'), image: node.querySelector('img'),
    zoom: 1, x: .5, y: .5}
}

export function viewer(editPin, notice) {
  const stage = $('#stage')
  const panes = [pane('real'), pane('game')]
  let mode = 'pair', linked = true, active = panes[0], marking = false, drag = null
  let split = 50, savedMode = mode

  function render(p) {
    const {image, node, plane} = p
    const w = node.clientWidth, h = node.clientHeight
    if (!image.naturalWidth || !w || !h) return
    const sx = w / image.naturalWidth, sy = h / image.naturalHeight
    // A landscape shot fills the pane. Keep tall imports visible in their entirety.
    let unit = Math.max(sx, sy) / Math.min(sx, sy) > 1.55 ? Math.min(sx, sy) : Math.max(sx, sy)
    if (mode === 'street') unit = Math.min(sx * 1.22, Math.max(sx, sy))
    const width = unit * image.naturalWidth * p.zoom, height = unit * image.naturalHeight * p.zoom
    Object.assign(plane.style, {width: width+'px', height: height+'px',
      left: (w/2 - p.x*width)+'px', top: (h/2 - p.y*height)+'px'})
  }
  function repaint() {
    panes.forEach(render)
    $('#scale').textContent = Math.round(active.zoom * 100) + '%'
  }
  function reset() {
    for (const p of panes) Object.assign(p, {zoom:1, x:.5, y:.5})
    repaint()
  }
  function load(p, url, alt) {
    p.image.alt = alt
    if (!url) p.image.removeAttribute('src')
    else if (p.image.getAttribute('src') !== url) p.image.src = url
    p.node.classList.toggle('empty', !url)
  }
  function mark(on) {
    marking = on
    pressed($('#pin'), on)
    for (const p of panes) p.node.classList.toggle('target', on)
    $('#pinHelp').hidden = !on
  }
  function showPins(list) {
    for (const p of panes) p.plane.querySelectorAll('.marker').forEach(n => n.remove())
    for (const [index, pin] of list) {
      const p = panes.find(p => p.id === pin.side)
      if (!p) continue
      const el = document.createElement('button')
      el.className = 'marker'
      el.textContent = index + 1
      el.title = pin.text
      el.style.left = pin.x*100+'%'
      el.style.top = pin.y*100+'%'
      el.onclick = () => editPin(pin, index)
      p.plane.append(el)
    }
  }
  function alignment() {
    $('#alignment').hidden = linked || mode === 'pair' || mode === 'street'
    if (!$('#alignment').hidden) active = panes.find(p => p.id === $('#layer').value)
    repaint()
  }
  function switchMode(next) {
    if (next === 'street' && mode !== next) savedMode = mode
    mode = next
    drag = null
    mark(false)
    stage.dataset.mode = mode
    document.querySelectorAll('#modes button').forEach(b => pressed(b, b.dataset.mode === mode))
    for (const id of ['modes','imageTools','photoBar']) $('#'+id).hidden = mode === 'street'
    for (const id of ['leaveStreet','streetLayer','streetTools','streetBar','together']) $('#'+id).hidden = mode !== 'street'
    if (mode !== 'street') $('#streetLayer').replaceChildren()
    $('#livePreview').hidden = mode !== 'street' || stage.classList.contains('together')
    $('#street span').textContent = mode === 'street' ? '照片对照' : '百度街景'
    alignment()
  }
  function splitAt(value) {
    split = clamp(value, 0, 100)
    stage.style.setProperty('--split', split+'%')
    $('#splitter').setAttribute('aria-valuenow', Math.round(split))
  }
  function shift(p, dx, dy) {
    p.x = clamp(p.x + dx, 0, 1)
    p.y = clamp(p.y + dy, 0, 1)
  }
  function applyToLayers(fn) {
    const layers = mode === 'street' ? [panes[1]] : linked ? panes : [active]
    for (const p of layers) fn(p)
    repaint()
  }
  function zoom(factor, event) {
    const rect = active.node.getBoundingClientRect()
    const fx = event ? (event.clientX - rect.left) / rect.width - .5 : 0
    const fy = event ? (event.clientY - rect.top) / rect.height - .5 : 0
    applyToLayers(p => {
      const old = p.zoom
      p.zoom = clamp(p.zoom*factor, .25, 8)
      const ratio = 1 - old/p.zoom
      shift(p, fx*p.node.clientWidth/(p.plane.offsetWidth||1)*ratio,
        fy*p.node.clientHeight/(p.plane.offsetHeight||1)*ratio)
    })
  }
  function choose(p) {
    if (mode === 'pair' || mode === 'street' || linked) active = p
    repaint()
  }
  for (const p of panes) {
    p.image.onload = repaint
    p.image.onerror = () => notice('图片加载失败，请检查本地文件或刷新页面')
    p.node.onpointerenter = () => { if (!drag) choose(p) }
    p.node.onwheel = e => {
      e.preventDefault()
      choose(p)
      zoom(Math.exp(-clamp(e.deltaY,-120,120)*.002), e)
    }
    p.node.onpointerdown = e => {
      if (e.button !== 0 || e.target.closest('button')) return
      choose(p)
      if (marking) {
        const layer = mode === 'blend' ? active : p
        const r = layer.plane.getBoundingClientRect()
        const x = (e.clientX-r.left)/r.width, y = (e.clientY-r.top)/r.height
        if (!layer.image.naturalWidth || !(x>=0 && y>=0 && x<=1 && y<=1)) return notice('请点在图片范围内')
        mark(false)
        editPin({side:layer.id, x, y, text:''}, -1)
        return
      }
      p.node.setPointerCapture(e.pointerId)
      drag = {id:e.pointerId, x:e.clientX, y:e.clientY}
    }
    p.node.onpointermove = e => {
      if (drag?.id !== e.pointerId) return
      const dx = drag.x-e.clientX, dy = drag.y-e.clientY
      drag.x = e.clientX
      drag.y = e.clientY
      applyToLayers(q => shift(q, dx/(q.plane.offsetWidth||1), dy/(q.plane.offsetHeight||1)))
    }
    p.node.onlostpointercapture = () => { drag = null }
    p.node.ondblclick = e => { if (!e.target.closest('button')) reset() }
  }
  const handle = $('#splitter')
  const moveHandle = e => {
    const r = stage.getBoundingClientRect()
    splitAt(100*(e.clientX-r.left)/r.width)
  }
  handle.onpointerdown = e => { handle.setPointerCapture(e.pointerId); moveHandle(e) }
  handle.onpointermove = e => { if (handle.hasPointerCapture(e.pointerId)) moveHandle(e) }
  handle.onkeydown = e => {
    if (e.key === 'ArrowLeft' || e.key === 'ArrowRight') {
      e.stopPropagation()
      e.preventDefault()
      splitAt(split + (e.key === 'ArrowLeft' ? -2 : 2))
    }
  }
  $('#opacity').oninput = e => stage.style.setProperty('--alpha', e.target.value/100)
  $('#layer').onchange = alignment
  $('#together').onclick = $('#livePreview').onclick = () => {
    const together = stage.classList.toggle('together')
    pressed($('#together'), together)
    $('#livePreview').hidden = together
    active = panes[1]
    repaint()
  }
  $('#linked').onclick = e => {
    linked = !linked
    pressed(e.currentTarget, linked)
    alignment()
    notice(linked ? '已联动缩放和平移' : '已解除联动，可分别对齐两张图片')
  }
  $('#grid').onclick = e => pressed(e.currentTarget, stage.classList.toggle('grid'))
  $('#pin').onclick = () => mark(!marking)
  $('#plus').onclick = () => zoom(1.25)
  $('#minus').onclick = () => zoom(.8)
  $('#scale').onclick = $('#reset').onclick = reset
  $('#expand').onclick = e => pressed(e.currentTarget, document.body.classList.toggle('expanded'))
  $('#modes').onclick = e => {
    const b = e.target.closest('button')
    if (b) switchMode(b.dataset.mode)
  }
  const observer = new ResizeObserver(repaint)
  observer.observe(stage)
  for (const p of panes) observer.observe(p.node)
  return {
    setImages(photo, game, keepAlignment) {
      mark(false)
      load(panes[0], photo?.url, photo?.name || '请导入实景照片')
      load(panes[1], game?.url, game?.name || '此机位尚无游戏截图')
      if (game) $('#livePreview img').src = game.url
      else $('#livePreview img').removeAttribute('src')
      if (!keepAlignment) reset()
    },
    showPins,
    get street() { return mode === 'street' },
    openStreet() { switchMode('street') },
    leaveStreet() { switchMode(savedMode) },
    escape() {
      if (marking) mark(false)
      else if (document.body.classList.contains('expanded')) $('#expand').click()
      else if (mode === 'street') switchMode(savedMode)
    }
  }
}
