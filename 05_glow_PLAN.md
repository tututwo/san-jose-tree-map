# 05 · Glow Metaballs(发光果冻效果)· 实现规格

给实现者的完整规格。目标一句话:**保持现有 metaball 管线和数据不动,只改 composite shader 和配色,把白底硬边的 metaball 图变成深色背景上会发光的果冻效果**(参考效果:深蓝灰底,blob 有柔光光晕、球心发白发亮、颜色在交界处渐变)。

---

## 0. 现状(读完再动手)

工作目录:`/Users/gordontu/My_Journey/Map/trees-sj/code-approach/web/`(Svelte 5 + Vite + three.js,pnpm)。

**唯一要改的文件:`src/lib/ThreeScene.svelte`。** 不加依赖,不动数据文件,不动 `App.svelte`。

现有渲染管线(单帧渲染,只在交互时重画,无 rAF 循环——保持这个架构):

1. **field pass**:有树的格子以 instanced quad 画进一个 HalfFloat render target。fragment 里核函数 `weight = (1 - d²)²`,加法混合累积。所以 target 里 `field.a` = 能量场标量(可以 > 1),`field.rgb` = 按能量加权的预乘颜色。
2. **fabric pass**:无树格子(`n === 0`)画成实心小灰点,直接画到屏幕。
3. **composite pass**:全屏 quad 采样 field target,`smoothstep(uThreshold ± fwidth)` 切出实体,阈值以下 discard。**← 要改的就是这个 pass 的 fragment shader。**
4. **boundary pass**:市界线。

背景色在 `render()` 函数里:`renderer.setClearColor(0xffffff, 1)`。

### ⚠️ 守护脚本

`pnpm check` 会跑 `scripts/check-kernel.mjs`,它对 `ThreeScene.svelte` 做**字面字符串断言**。以下内容必须原样保留,否则 check 挂:

- `const KERNEL_SCALE = 1.5`(顶层数字常量形式)
- field shader 里的 `float weight = 1.0 - distanceSquared;` 和 `weight *= weight;` 和 `gl_FragColor = vec4(vColor * weight, weight);`
- field material 的 `blendSrc: THREE.OneFactor,` / `blendDst: THREE.OneFactor,`
- composite material 的 `uThreshold: { value: THRESHOLD }`
- composite shader 里必须出现表达式 `field.rgb / max(field.a, 1e-6)`

改完必跑 `pnpm check`。

---

## 1. 已锁定的设计决策(不要重新发明)

1. **不做动画**。树的位置是地图语义,不飘动;不加呼吸/脉冲;不开 rAF 循环。
2. **不动 field pass**。核函数、KERNEL_SCALE、THRESHOLD、混合模式全部保持——熔合形状(silhouette)改完后必须和现在完全一致,变的只是上色方式。
3. **不加后处理 bloom**。光晕直接从能量场算,不引入 EffectComposer/UnrealBloomPass。
4. **色板 PALETTE 不变**。浅色系放在深底上天然发光,不需要改数据或分档颜色。
5. 页面其余部分(header、instructions)保持浅色不动,只把地图面板变深色。

---

## 2. 改动一:composite fragment shader(核心改动)

现状(第 333–345 行附近):阈值以下 discard,阈值以上画归一化颜色。

改成三层:**halo(阈值以下的柔光)+ body(实体)+ core(实体内部按场强提亮发白)**。参考实现:

```glsl
uniform sampler2D uField;
uniform float uThreshold;
varying vec2 vUv;

void main() {
  vec4 field = texture2D(uField, vUv);
  vec3 color = field.rgb / max(field.a, 1e-6);

  // body:阈值切实体,原逻辑不变
  float edge = max(fwidth(field.a), 1e-4);
  float body = smoothstep(uThreshold - edge, uThreshold + edge, field.a);

  // halo:阈值以下的能量不再丢弃,映射成柔光
  float halo = pow(clamp(field.a / uThreshold, 0.0, 1.0), 3.0) * 0.45;

  // core:实体内部场强越高越往白色提
  float core = smoothstep(uThreshold, uThreshold * 4.0, field.a);
  vec3 bodyColor = mix(color, vec3(1.0), core * 0.65);

  float alpha = max(body, halo);
  if (alpha <= 0.003) discard;
  gl_FragColor = vec4(mix(color, bodyColor, body), alpha);
}
```

可调参数(先按上面默认值实现,再对着效果微调):

| 参数 | 默认 | 作用 |
| --- | --- | --- |
| halo 指数 `3.0` | 3.0 | 越大光晕越收紧贴边,越小越弥散 |
| halo 强度 `0.45` | 0.45 | 光晕最大不透明度 |
| core 上限 `uThreshold * 4.0` | 4× | 场强到几倍阈值时球心全白;调小则更容易发白 |
| core 混合 `0.65` | 0.65 | 球心往白色偏的最大比例,1.0 = 纯白 |

注意:`field.a` 在重叠密集区可以远超 1(加法混合无上限),所以 core 的 smoothstep 用阈值的倍数做上界是对的,不要 clamp field.a。

---

## 3. 改动二:深色背景与配色

参考底色:深蓝灰 `#415a66` 附近(可微调,以光晕清晰可见为准)。

1. **清屏色**:`render()` 里 `renderer.setClearColor(0xffffff, 1)` → 新常量 `BACKGROUND`(如 `'#415a66'`)。
2. **无树灰点**:顶层常量 `GREY = '#d1d1d1'` → 改成比背景略亮的低调色,如 `'#54707c'`。注意这个常量同时用于 ① 无树格子的小点 ② `color_cl === 'NA'` 的有树格子的 blob 颜色,两处共用一个值即可;若视觉上打架再拆成两个常量。
3. **市界线**:`boundaryMaterial` 的 `color: '#8c8c8c'` → 在深底上不够清楚,改成 `'#8ea3ae'` 左右。
4. **组件 `<style>` 里的面板样式**(只动地图面板,页面其他不动):
   - `.viewport` 的 `background: #fff` → 和 `BACKGROUND` 同色(避免 resize 瞬间白闪);`border` 颜色换成半透明浅色(如 `rgb(255 255 255 / 12%)`)。
   - `.viewport > .message`(loading/error 覆盖层)背景是白色,盖在面板上时可保持白色不透明,可不动。
   - tooltip 是浮在上层的白卡片,不动。

---

## 4. 验收标准

1. `cd web && pnpm check` 全绿(svelte-check + tsc + check-kernel)。
2. `cd web && pnpm dev` 目视检查:
   - 深色背景;孤立 blob 周围有柔和光晕,光晕颜色 = blob 自身颜色;
   - 树密集区(blob 大量重叠处)球心明显发白发亮,边缘仍是原色,呈果冻质感;
   - **熔合形状和改动前完全一致**(阈值没动,只是上色变了);
   - 无树灰点低调可见,不喧宾夺主;市界线可辨认;
   - pan/zoom/tooltip 全部照常工作,交互时重绘无残影、无白闪。
3. 无新依赖(`package.json` 不变),无动画循环。

## 5. 明确不要做

- 不让 blob 移动/动画;
- 不改 field pass 的任何 shader 代码和混合模式;
- 不加 three.js 后处理链;
- 不改 `grid.csv` / 色板 / 阈值 / KERNEL_SCALE;
- 不把整个页面改成深色主题(只改地图面板)。
