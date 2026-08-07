<script lang="ts">
  import { csvParse } from 'd3-dsv'
  import * as THREE from 'three'
  import { MapControls } from 'three/examples/jsm/controls/MapControls.js'
  import type { Attachment } from 'svelte/attachments'
  import gridUrl from '../../grid.csv?url'
  import limitsUrl from '../../limits_xy.csv?url'

  const PALETTE: Record<string, string> = {
    '(0,10]': '#faf7c0',
    '(10,20]': '#8dcd6f',
    '(20,30]': '#37ad71',
    '(30,40]': '#157c8d',
    '(40,Inf]': '#152f5e',
  }
  const RADII: Record<string, number> = {
    '(-1,0]': 0.7,
    '(0,3]': 1.4,
    '(3,8]': 2,
    '(8,15]': 2.6,
    '(15,Inf]': 3.2,
  }
  const BACKGROUND = '#061a25'
  const GREY = '#173541'
  const WIDTH = 1400
  const MARGIN = 16
  const CELL_SIZE = 150
  const KERNEL_SCALE = 1.5
  const THRESHOLD = (1 - 1 / KERNEL_SCALE ** 2) ** 2
  const STAGGER = 1
  const FLIGHT = 2.2
  const INTRO_TOTAL = STAGGER + FLIGHT
  const FADE_DURATION = 0.6
  const BOUNDARY_OPACITY = 0.75
  const START_SCALE = 4
  const START_ROTATION = 0.9
  const START_JITTER = 12
  const NEIGH_CELLS = 1
  const DELAY_JITTER = 0.08
  const KERNEL_START = 3
  const ZOOM_START = 3.5

  type Rgb = [number, number, number]

  interface GridCsvRow {
    x: string
    y: string
    n: string
    diam: string
    size_cl: string
    color_cl: string
  }

  interface LimitsCsvRow {
    geom: string
    part: string
    hole: string
    x: string
    y: string
  }

  interface GridCell {
    x: number
    y: number
    n: number
    diam: number | null
    radius: number
    color: Rgb
    mapX: number
    mapY: number
  }

  interface MapData {
    cells: GridCell[]
    cellsByCenter: Map<string, GridCell>
    rings: Array<Array<[number, number]>>
    height: number
    metersPerPixel: number
    minX: number
    minY: number
  }

  interface Tooltip {
    cell: GridCell
    left: number
    top: number
    shiftX: string
    shiftY: string
  }

  let tooltip = $state.raw<Tooltip | null>(null)
  let sceneError = $state<string | null>(null)
  let inspectPointer: (event: PointerEvent) => void = () => {}

  const mapPromise = loadMapData()

  function parseHex(hex: string): Rgb {
    const value = Number.parseInt(hex.slice(1), 16)
    return [((value >> 16) & 255) / 255, ((value >> 8) & 255) / 255, (value & 255) / 255]
  }

  function asNumber(value: string, field: string): number {
    const parsed = Number(value)
    if (!Number.isFinite(parsed)) throw new Error(`Invalid ${field} value: ${value}`)
    return parsed
  }

  async function fetchText(url: string): Promise<string> {
    const response = await fetch(url)
    if (!response.ok) throw new Error(`Could not load ${url} (${response.status})`)
    return response.text()
  }

  async function loadMapData(): Promise<MapData> {
    const [gridText, limitsText] = await Promise.all([fetchText(gridUrl), fetchText(limitsUrl)])
    const rows = csvParse<keyof GridCsvRow>(gridText)
    if (rows.length === 0) throw new Error('grid.csv is empty')

    const parsed = rows.map((row) => {
      const x = asNumber(row.x, 'grid x')
      const y = asNumber(row.y, 'grid y')
      const n = asNumber(row.n, 'tree count')
      const radius = RADII[row.size_cl]
      if (radius === undefined) throw new Error(`Unknown size class: ${row.size_cl}`)

      const diam = row.diam === 'NA' ? null : asNumber(row.diam, 'diameter')
      const colorHex = row.color_cl === 'NA' ? GREY : (PALETTE[row.color_cl] ?? GREY)
      return { x, y, n, diam, radius, color: parseHex(colorHex) }
    })

    let minX = Infinity
    let maxX = -Infinity
    let minY = Infinity
    let maxY = -Infinity
    for (const cell of parsed) {
      minX = Math.min(minX, cell.x)
      maxX = Math.max(maxX, cell.x)
      minY = Math.min(minY, cell.y)
      maxY = Math.max(maxY, cell.y)
    }

    const pixelsPerMeter = (WIDTH - MARGIN * 2) / (maxX - minX)
    const height = MARGIN * 2 + pixelsPerMeter * (maxY - minY)
    const cells = parsed.map<GridCell>((cell) => ({
      ...cell,
      mapX: MARGIN + (cell.x - minX) * pixelsPerMeter,
      mapY: MARGIN + (cell.y - minY) * pixelsPerMeter,
    }))
    const cellsByCenter = new Map(cells.map((cell) => [`${cell.x},${cell.y}`, cell]))

    const ringGroups: Record<string, Array<[number, number]>> = {}
    for (const row of csvParse<keyof LimitsCsvRow>(limitsText)) {
      const x = asNumber(row.x, 'boundary x')
      const y = asNumber(row.y, 'boundary y')
      const key = `${row.geom}/${row.part}/${row.hole}`
      const ring = ringGroups[key] ?? []
      ring.push([
        MARGIN + (x - minX) * pixelsPerMeter,
        MARGIN + (y - minY) * pixelsPerMeter,
      ])
      ringGroups[key] = ring
    }

    return {
      cells,
      cellsByCenter,
      rings: Object.values(ringGroups),
      height,
      metersPerPixel: 1 / pixelsPerMeter,
      minX,
      minY,
    }
  }

  function hash01(x: number, y: number, channel: number): number {
    const value = Math.sin(x * 127.1 + y * 311.7 + channel * 74.7) * 43758.5453
    return value - Math.floor(value)
  }

  function makeCircleGeometry(
    cells: GridCell[],
    kernel: boolean,
    mapHeight: number,
  ): THREE.InstancedBufferGeometry {
    const geometry = new THREE.InstancedBufferGeometry()
    geometry.setIndex([0, 1, 2, 0, 2, 3])
    geometry.setAttribute(
      'position',
      new THREE.Float32BufferAttribute([-1, -1, 0, 1, -1, 0, 1, 1, 0, -1, 1, 0], 3),
    )

    const centers = new Float32Array(cells.length * 2)
    const radii = new Float32Array(cells.length)
    const colors = new Float32Array(cells.length * 3)
    const starts = new Float32Array(cells.length * 2)
    const delays = new Float32Array(cells.length)
    const mapCenterX = WIDTH / 2
    const mapCenterY = mapHeight / 2
    const rotationCos = Math.cos(START_ROTATION)
    const rotationSin = Math.sin(START_ROTATION)
    for (let index = 0; index < cells.length; index += 1) {
      const cell = cells[index]
      centers[index * 2] = cell.mapX
      centers[index * 2 + 1] = cell.mapY
      radii[index] = cell.radius
      colors.set(cell.color, index * 3)

      if (kernel) {
        const dx = cell.mapX - mapCenterX
        const dy = cell.mapY - mapCenterY
        const jitterRadius = START_JITTER * hash01(cell.x, cell.y, 4)
        const jitterAngle = hash01(cell.x, cell.y, 5) * Math.PI * 2
        starts[index * 2] =
          mapCenterX +
          (dx * rotationCos - dy * rotationSin) * START_SCALE +
          Math.cos(jitterAngle) * jitterRadius
        starts[index * 2 + 1] =
          mapCenterY +
          (dx * rotationSin + dy * rotationCos) * START_SCALE +
          Math.sin(jitterAngle) * jitterRadius

        const blockX = Math.floor(cell.x / (CELL_SIZE * NEIGH_CELLS))
        const blockY = Math.floor(cell.y / (CELL_SIZE * NEIGH_CELLS))
        delays[index] =
          hash01(blockX, blockY, 6) * (STAGGER - DELAY_JITTER) +
          hash01(cell.x, cell.y, 7) * DELAY_JITTER
      } else {
        starts[index * 2] = cell.mapX
        starts[index * 2 + 1] = cell.mapY
      }
    }

    geometry.setAttribute('aCenter', new THREE.InstancedBufferAttribute(centers, 2))
    geometry.setAttribute('aRadius', new THREE.InstancedBufferAttribute(radii, 1))
    geometry.setAttribute('aColor', new THREE.InstancedBufferAttribute(colors, 3))
    geometry.setAttribute('aStart', new THREE.InstancedBufferAttribute(starts, 2))
    geometry.setAttribute('aDelay', new THREE.InstancedBufferAttribute(delays, 1))
    geometry.instanceCount = cells.length
    return geometry
  }

  const circleVertexShader = `
    attribute vec2 aCenter;
    attribute float aRadius;
    attribute vec3 aColor;
    attribute vec2 aStart;
    attribute float aDelay;
    uniform float uElapsed;
    uniform float uKernel;
    varying vec2 vKernel;
    varying vec3 vColor;

    const float FLIGHT = ${FLIGHT.toFixed(4)};
    const float SWIRL_AMP = 60.0;
    const float TAU = 6.2831853;

    vec2 swirl(vec2 p, float time) {
      float k1 = TAU / 440.0;
      float k2 = TAU / 140.0;
      float u = sin(p.x * k1 + 0.4 * time) * cos(p.y * k1 * 1.3 + 1.7);
      float v = sin(p.y * k1 * 0.9 + 2.3 + 0.3 * time) * cos(p.x * k1 * 1.1 + 4.1);
      u += 0.5 * sin(p.y * k2 + 0.6 * time) * cos(p.x * k2 * 1.2);
      v += 0.5 * sin(p.x * k2 * 0.8 + 1.1) * cos(p.y * k2 + 0.5 * time);
      return vec2(u, v);
    }

    void main() {
      vKernel = position.xy;
      vColor = aColor;
      float t = clamp((uElapsed - aDelay) / FLIGHT, 0.0, 1.0);
      float eased = 1.0 - pow(1.0 - t, 3.0);
      vec2 center = mix(aStart, aCenter, eased);
      float envelope = sin(3.14159265 * t);
      center += SWIRL_AMP * envelope * swirl(center, uElapsed);
      vec3 mapPosition = vec3(center + position.xy * (aRadius * uKernel), 0.0);
      gl_Position = projectionMatrix * modelViewMatrix * vec4(mapPosition, 1.0);
    }
  `

  function setupScene(map: MapData): Attachment<HTMLCanvasElement> {
    return (canvas) => {
      sceneError = null

      let renderer: THREE.WebGLRenderer
      try {
        renderer = new THREE.WebGLRenderer({
          canvas,
          antialias: true,
          powerPreference: 'high-performance',
        })
      } catch (error) {
        sceneError = errorMessage(error)
        return
      }

      if (!renderer.extensions.has('EXT_color_buffer_float')) {
        sceneError = 'This map requires floating-point WebGL render targets.'
        renderer.dispose()
        return
      }

      renderer.autoClear = false
      renderer.outputColorSpace = THREE.SRGBColorSpace

      const camera = new THREE.OrthographicCamera(
        -WIDTH / 2,
        WIDTH / 2,
        map.height / 2,
        -map.height / 2,
        0.1,
        100,
      )
      camera.position.set(WIDTH / 2, map.height / 2, 10)

      const controls = new MapControls(camera, canvas)
      controls.target.set(WIDTH / 2, map.height / 2, 0)
      controls.enableRotate = false
      controls.enableDamping = false
      controls.screenSpacePanning = true
      controls.zoomToCursor = true
      controls.minZoom = 1
      controls.maxZoom = 24
      controls.touches.TWO = THREE.TOUCH.DOLLY_PAN
      controls.listenToKeyEvents(canvas)
      controls.update()

      const populated = map.cells.filter((cell) => cell.n > 0)
      const empty = map.cells.filter((cell) => cell.n === 0)

      const fieldGeometry = makeCircleGeometry(populated, true, map.height)
      const fieldMaterial = new THREE.ShaderMaterial({
        uniforms: {
          uElapsed: { value: 0 },
          uKernel: { value: KERNEL_START },
        },
        vertexShader: circleVertexShader,
        fragmentShader: `
          varying vec2 vKernel;
          varying vec3 vColor;

          void main() {
            float distanceSquared = dot(vKernel, vKernel);
            if (distanceSquared > 1.0) discard;
            float weight = 1.0 - distanceSquared;
            weight *= weight;
            gl_FragColor = vec4(vColor * weight, weight);
          }
        `,
        blending: THREE.CustomBlending,
        blendEquation: THREE.AddEquation,
        blendSrc: THREE.OneFactor,
        blendDst: THREE.OneFactor,
        blendSrcAlpha: THREE.OneFactor,
        blendDstAlpha: THREE.OneFactor,
        transparent: true,
        depthTest: false,
        depthWrite: false,
        toneMapped: false,
      })
      const fieldMesh = new THREE.Mesh(fieldGeometry, fieldMaterial)
      fieldMesh.frustumCulled = false
      const fieldScene = new THREE.Scene()
      fieldScene.add(fieldMesh)

      const fabricGeometry = makeCircleGeometry(empty, false, map.height)
      const fabricMaterial = new THREE.ShaderMaterial({
        uniforms: {
          uElapsed: { value: INTRO_TOTAL },
          uKernel: { value: 1 },
          uOpacity: { value: 0 },
        },
        vertexShader: circleVertexShader,
        fragmentShader: `
          uniform float uOpacity;
          varying vec2 vKernel;
          varying vec3 vColor;

          void main() {
            float distanceSquared = dot(vKernel, vKernel);
            float edge = max(fwidth(distanceSquared), 1e-4);
            float alpha = 1.0 - smoothstep(1.0 - edge, 1.0 + edge, distanceSquared);
            if (alpha <= 0.0) discard;
            gl_FragColor = vec4(vColor, alpha * uOpacity);
          }
        `,
        transparent: true,
        depthTest: false,
        depthWrite: false,
        toneMapped: false,
      })
      const fabricMesh = new THREE.Mesh(fabricGeometry, fabricMaterial)
      fabricMesh.frustumCulled = false
      const fabricScene = new THREE.Scene()
      fabricScene.add(fabricMesh)

      const fieldTarget = new THREE.WebGLRenderTarget(1, 1, {
        type: THREE.HalfFloatType,
        minFilter: THREE.LinearFilter,
        magFilter: THREE.LinearFilter,
        depthBuffer: false,
        stencilBuffer: false,
      })
      fieldTarget.texture.colorSpace = THREE.NoColorSpace
      fieldTarget.texture.generateMipmaps = false

      const compositeGeometry = new THREE.PlaneGeometry(2, 2)
      const compositeMaterial = new THREE.ShaderMaterial({
        uniforms: {
          uField: { value: fieldTarget.texture },
          uThreshold: { value: THRESHOLD },
        },
        vertexShader: `
          varying vec2 vUv;

          void main() {
            vUv = uv;
            gl_Position = vec4(position.xy, 0.0, 1.0);
          }
        `,
        fragmentShader: `
          uniform sampler2D uField;
          uniform float uThreshold;
          varying vec2 vUv;

          void main() {
            vec4 field = texture2D(uField, vUv);
            vec3 color = field.rgb / max(field.a, 1e-6);
            float edge = max(fwidth(field.a), 1e-4);
            float body = smoothstep(uThreshold - edge, uThreshold + edge, field.a);
            float halo = pow(clamp(field.a / uThreshold, 0.0, 1.0), 3.0) * 0.45;
            float core = smoothstep(uThreshold, uThreshold * 4.0, field.a);
            vec3 bodyColor = mix(color, vec3(0.95, 1.0, 0.72), core * 0.65);
            float alpha = max(body, halo);
            if (alpha <= 0.003) discard;
            gl_FragColor = vec4(mix(color, bodyColor, body), alpha);
          }
        `,
        transparent: true,
        depthTest: false,
        depthWrite: false,
        toneMapped: false,
      })
      const compositeScene = new THREE.Scene()
      compositeScene.add(new THREE.Mesh(compositeGeometry, compositeMaterial))
      const screenCamera = new THREE.Camera()

      const boundaryMaterial = new THREE.LineBasicMaterial({
        color: '#35525b',
        transparent: true,
        opacity: 0,
        depthTest: false,
        depthWrite: false,
      })
      const boundaryGeometries: THREE.BufferGeometry[] = []
      const boundaryScene = new THREE.Scene()
      for (const ring of map.rings) {
        const points = ring.map(([x, y]) => new THREE.Vector3(x, y, 0))
        const first = points[0]
        const last = points.at(-1)
        if (first && last && first.equals(last)) points.pop()

        const geometry = new THREE.BufferGeometry().setFromPoints(points)
        boundaryGeometries.push(geometry)
        boundaryScene.add(new THREE.LineLoop(geometry, boundaryMaterial))
      }

      const render = () => {
        renderer.setRenderTarget(fieldTarget)
        renderer.setClearColor(0x000000, 0)
        renderer.clear()
        renderer.render(fieldScene, camera)

        renderer.setRenderTarget(null)
        renderer.setClearColor(BACKGROUND, 1)
        renderer.clear()
        renderer.render(fabricScene, camera)
        renderer.render(compositeScene, screenCamera)
        renderer.render(boundaryScene, camera)
      }

      const drawingBufferSize = new THREE.Vector2()
      const resize = () => {
        const width = canvas.clientWidth
        const height = canvas.clientHeight
        if (width === 0 || height === 0) return

        renderer.setPixelRatio(
          Math.min(
            window.devicePixelRatio,
            2,
            renderer.capabilities.maxTextureSize / Math.max(width, height),
          ),
        )
        renderer.setSize(width, height, false)
        renderer.getDrawingBufferSize(drawingBufferSize)
        if (
          fieldTarget.width !== drawingBufferSize.x ||
          fieldTarget.height !== drawingBufferSize.y
        ) {
          fieldTarget.setSize(drawingBufferSize.x, drawingBufferSize.y)
        }
        render()
      }

      const onControlsChange = () => {
        if (tooltip) tooltip = null
        render()
      }
      controls.addEventListener('change', onControlsChange)

      let introDone = false
      let introRaf = 0

      const pointer = new THREE.Vector3()
      const inspect = (event: PointerEvent) => {
        if (!introDone) {
          tooltip = null
          return
        }

        const rect = canvas.getBoundingClientRect()
        pointer.set(
          ((event.clientX - rect.left) / rect.width) * 2 - 1,
          -((event.clientY - rect.top) / rect.height) * 2 + 1,
          0,
        )
        pointer.unproject(camera)

        const utmX = map.minX + (pointer.x - MARGIN) * map.metersPerPixel
        const utmY = map.minY + (pointer.y - MARGIN) * map.metersPerPixel
        const centerX = Math.floor(utmX / CELL_SIZE) * CELL_SIZE + CELL_SIZE / 2
        const centerY = Math.floor(utmY / CELL_SIZE) * CELL_SIZE + CELL_SIZE / 2
        const cell = map.cellsByCenter.get(`${centerX},${centerY}`)
        const localX = event.clientX - rect.left
        const localY = event.clientY - rect.top
        const placeLeft = localX > rect.width - 300
        const placeAbove = localY > rect.height - 120

        tooltip = cell
          ? {
              cell,
              left: localX + (placeLeft ? -12 : 12),
              top: localY + (placeAbove ? -12 : 12),
              shiftX: placeLeft ? '-100%' : '0',
              shiftY: placeAbove ? '-100%' : '0',
            }
          : null
      }
      inspectPointer = inspect

      const skipIntro = () => finishIntro()
      const skipEvents = ['pointerdown', 'wheel', 'keydown'] as const
      const removeSkipListeners = () => {
        for (const event of skipEvents) canvas.removeEventListener(event, skipIntro)
      }
      const setIntroState = (elapsed: number) => {
        fieldMaterial.uniforms.uElapsed.value = elapsed
        const fade = THREE.MathUtils.clamp(
          (elapsed - (INTRO_TOTAL - FADE_DURATION)) / FADE_DURATION,
          0,
          1,
        )
        fabricMaterial.uniforms.uOpacity.value = fade
        boundaryMaterial.opacity = fade * BOUNDARY_OPACITY

        const progress = THREE.MathUtils.clamp(elapsed / INTRO_TOTAL, 0, 1)
        const settle = THREE.MathUtils.smoothstep(progress, 0.35, 1)
        const kernel = KERNEL_START + (KERNEL_SCALE - KERNEL_START) * settle
        fieldMaterial.uniforms.uKernel.value = kernel
        compositeMaterial.uniforms.uThreshold.value = (1 - 1 / kernel ** 2) ** 2
        camera.zoom =
          ZOOM_START + (1 - ZOOM_START) * THREE.MathUtils.smoothstep(progress, 0, 1)
        camera.updateProjectionMatrix()
      }
      function finishIntro() {
        if (introDone) return
        introDone = true
        cancelAnimationFrame(introRaf)
        removeSkipListeners()
        setIntroState(INTRO_TOTAL)
        controls.enabled = true
        controls.update()
        render()
      }

      if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
        finishIntro()
      } else {
        for (const event of skipEvents) canvas.addEventListener(event, skipIntro)
        controls.enabled = false
        setIntroState(0)
      }

      const resizeObserver = new ResizeObserver(resize)
      resizeObserver.observe(canvas)
      resize()

      if (!introDone) {
        const introStart = performance.now()
        const tick = (now: number) => {
          const elapsed = (now - introStart) / 1000
          setIntroState(elapsed)
          render()
          if (elapsed >= INTRO_TOTAL) finishIntro()
          else introRaf = requestAnimationFrame(tick)
        }
        introRaf = requestAnimationFrame(tick)
      }

      return () => {
        if (inspectPointer === inspect) inspectPointer = () => {}
        cancelAnimationFrame(introRaf)
        removeSkipListeners()
        resizeObserver.disconnect()
        controls.removeEventListener('change', onControlsChange)
        controls.stopListenToKeyEvents()
        controls.dispose()
        fieldGeometry.dispose()
        fieldMaterial.dispose()
        fabricGeometry.dispose()
        fabricMaterial.dispose()
        compositeGeometry.dispose()
        compositeMaterial.dispose()
        boundaryGeometries.forEach((geometry) => geometry.dispose())
        boundaryMaterial.dispose()
        fieldTarget.dispose()
        renderer.dispose()
      }
    }
  }

  function errorMessage(error: unknown): string {
    return error instanceof Error ? error.message : 'The map could not be initialized.'
  }
</script>

<section class="map" aria-label="San Jose street tree metaball map">
  {#await mapPromise}
    <div class="message" role="status">Loading tree and boundary data…</div>
  {:then map}
    <div
      class="viewport"
      style:--map-background={BACKGROUND}
      style:--map-ratio={`${WIDTH} / ${map.height}`}
    >
      <canvas
        {@attach setupScene(map)}
        aria-describedby={tooltip ? 'map-instructions map-tooltip' : 'map-instructions'}
        aria-label="Interactive metaball map of San Jose street trees"
        tabindex="0"
        onpointermove={(event) => inspectPointer(event)}
        onpointerleave={() => (tooltip = null)}
      >
        Your browser does not support the canvas element.
      </canvas>

      {#if tooltip}
        <div
          id="map-tooltip"
          class="tooltip"
          role="tooltip"
          style:left={`${tooltip.left}px`}
          style:top={`${tooltip.top}px`}
          style:translate={`${tooltip.shiftX} ${tooltip.shiftY}`}
        >
          <strong>{tooltip.cell.n.toLocaleString()} {tooltip.cell.n === 1 ? 'tree' : 'trees'}</strong>
          <span class="tooltip-label">Median canopy diameter</span>
          <span class="tooltip-value">
            {tooltip.cell.diam === null ? 'No data' : `${tooltip.cell.diam.toLocaleString()} ft`}
          </span>
        </div>
      {/if}

      {#if sceneError}
        <div class="message error" role="alert">{sceneError}</div>
      {/if}
    </div>

    <p id="map-instructions" class="instructions">
      Drag or use the arrow keys to pan. Scroll or pinch to zoom.
    </p>
  {:catch error}
    <div class="message error" role="alert">{errorMessage(error)}</div>
  {/await}
</section>

<style>
  .map {
    width: 100%;
  }

  .viewport {
    position: relative;
    width: 100%;
    overflow: hidden;
    aspect-ratio: var(--map-ratio);
    border: 1px solid rgb(141 205 111 / 24%);
    border-radius: 0.75rem;
    background: var(--map-background);
    box-shadow: 0 1rem 3rem rgb(20 38 32 / 8%);
  }

  canvas {
    display: block;
    width: 100%;
    height: 100%;
    cursor: grab;
    outline: none;
  }

  canvas:active {
    cursor: grabbing;
  }

  canvas:focus-visible {
    box-shadow: inset 0 0 0 3px #a8dc73;
  }

  .tooltip {
    position: absolute;
    z-index: 2;
    display: grid;
    gap: 0.12rem;
    min-width: 13.25rem;
    max-width: 17rem;
    padding: 0.8rem 0.95rem;
    border: 1px solid rgb(141 205 111 / 38%);
    border-radius: 0.75rem;
    color: #f3f7ed;
    background: rgb(5 24 33 / 96%);
    box-shadow:
      0 0.9rem 2.25rem rgb(0 8 12 / 42%),
      0 0 1.25rem rgb(141 205 111 / 10%);
    pointer-events: none;
    line-height: 1.3;
  }

  .tooltip strong {
    margin-bottom: 0.12rem;
    font-size: 0.94rem;
    font-weight: 650;
  }

  .tooltip-label {
    color: #9ca9a8;
    font-size: 0.72rem;
  }

  .tooltip-value {
    color: #b8df78;
    font-size: 0.88rem;
    font-weight: 600;
  }

  .message {
    display: grid;
    min-height: 24rem;
    place-items: center;
    padding: 2rem;
    border: 1px solid #d7d9d2;
    border-radius: 0.75rem;
    color: #59615c;
    background: #fff;
  }

  .viewport > .message {
    position: absolute;
    z-index: 3;
    inset: 0;
    min-height: 0;
    border: 0;
    border-radius: 0;
  }

  .error {
    color: #7d2929;
    background: #fff7f7;
  }

  .instructions {
    margin: 0.55rem 0 0;
    color: #69716c;
    font-size: 0.8rem;
  }

  @media (max-width: 640px) {
    .viewport,
    .message {
      border-radius: 0.55rem;
    }

    .tooltip {
      right: 0.5rem;
      left: 0.5rem !important;
      top: 0.5rem !important;
      max-width: none;
      translate: 0 0 !important;
    }
  }
</style>
