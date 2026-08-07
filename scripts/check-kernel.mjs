import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'

const component = await readFile(new URL('../src/lib/ThreeScene.svelte', import.meta.url), 'utf8')
const scaleMatch = component.match(/const KERNEL_SCALE = ([\d.]+)/)
assert(scaleMatch, 'KERNEL_SCALE must remain a numeric top-level constant')
assert.match(component, /float weight = 1\.0 - distanceSquared;/)
assert.match(component, /weight \*= weight;/, 'field shader must use the squared falloff')
assert.match(component, /gl_FragColor = vec4\(vColor \* weight, weight\);/)
assert.match(component, /blendSrc: THREE\.OneFactor,[\s\S]*blendDst: THREE\.OneFactor,/)
assert.match(component, /uThreshold: \{ value: THRESHOLD \}/)
assert.match(component, /field\.rgb \/ max\(field\.a, 1e-6\)/, 'composite must normalize color')

const scale = Number(scaleMatch[1])
const threshold = (1 - 1 / scale ** 2) ** 2
const weight = (distance, radius) => Math.max(0, 1 - (distance / radius) ** 2) ** 2

for (const displayRadius of [0.7, 1.4, 2, 2.6, 3.2]) {
  const kernelRadius = scale * displayRadius
  assert(Math.abs(weight(displayRadius, kernelRadius) - threshold) < 1e-12)
  assert(2 * weight(displayRadius, kernelRadius) >= threshold, 'touching blobs must fuse')
  assert(weight(kernelRadius, kernelRadius) * 2 < threshold, 'kernel-tangent blobs must not fuse')
}

console.log(`Kernel invariants pass at K=${scale}`)
