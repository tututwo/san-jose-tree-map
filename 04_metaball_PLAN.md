# 04_metaball.html · 实现规格

> **已实现,以下三处与本文不符,以代码为准:**
>
> 1. **加了 zoom/pan**(d3.zoom,scaleExtent [1,24])。半径随缩放同比放大 → 熔合关系与缩放无关,放大只是把同一张图变大。§9 里"不做 zoom/pan"作废。
> 2. **软边改用** `fwidth`:`smoothstep(uT - e, uT + e, f.a)`,`e = max(fwidth(f.a), 1e-4)`。原来写死的 ±15% 实测只有 0.3px 宽,根本没起到抗锯齿作用。中点仍是 uT,所以 §2 的 T 推导不受影响。
> 3. **多了** `04_kernel_check.html`:场核自检页,断言四档孤立点的轮廓半径 == 03 的显示半径(实测误差 < 0.05px)、相切熔合、核相切不熔合。改 K / 核函数 / 混合模式后必跑。

给实现者的完整规格。目标一句话:**把 03_map.html 的 d3 点阵图改用 three.js 重画,视觉上重叠的树点熔合成 2D metaball 血块;不重叠的点保持原样的圆点。** 纯前端单文件,无构建步骤。

---

## 0. 文件现状(全部已存在,不要动)

工作目录:`/Users/gordontu/My_Journey/Map/trees-sj/code-approach/`


| 文件              | 说明                                                                                                                                                                                     |
| --------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `grid.csv`      | 20,798 行,一行 = 一个 150 m 格。列:`x,y`(EPSG:32610 米制格心坐标)、`n`(格内树数,0 = 无树底布点)、`diam`(中位胸径,英尺,可为 `NA`)、`size_cl`(n 的分档字符串,如 `"(-1,0]"`、`"(15,Inf]"`)、`color_cl`(diam 分档,如 `"(0,10]"`,可为 `NA`) |
| `limits_xy.csv` | 市界多边形顶点表。列:`geom,part,hole,x,y`;按 `(geom,part,hole)` 分组,每组一个闭合环。hole=1 的环是飞地的洞,照画不特殊处理                                                                                                 |
| `03_map.html`   | 现有 d3 版,**尺度、配色、tooltip 文案的对照基准**,像素级可比                                                                                                                                                |


CSV 里的缺失值是**字面量字符串** `"NA"`(readr 写出的),解析时须转成 `null`,不能靠 `d3.autoType` 自动处理。

新建文件:`04_metaball.html`,与上述文件同目录。`03_map.html` 保持原样。

浏览方式:目录下已有 `python3 -m http.server 8731`(见 `.claude/launch.json`)。**必须走 http,**`file://` **下 fetch CSV 会被 CORS 挡。**

依赖:CDN 引入,无打包。

- d3@7(只用来 `d3.csv` 解析 + `d3.scaleLinear`,与 03 保持一致)
- three(importmap 方式,jsdelivr,r170+ 均可)



## 1. 已锁定的设计决策(不要重新发明)

1. **2D 平面熔合**,俯视地图不变形、无 3D、无相机交互、无动画、无 zoom/pan。整个场景**只渲染一次**(数据加载完渲一帧),不开 requestAnimationFrame 循环。
2. **进场范围**:`n > 0` 的 11,560 个点进 metaball 场;`n == 0` 的 9,238 个灰色底布点**不进场**,画成普通静态小点(保持点阵底织物质感)。
3. **熔合尺度约束(核心)**:孤立点渲出来必须恰好等于它在 03 里的显示半径;熔合只发生在视觉上真正靠近/重叠处。做法见 §4 的 K/T 公式。
4. **颜色**:场强加权混合(RGB×w 累加,阈值 pass 里除回 w),不同色档熔合处颜色连续过渡。
5. **调色板与半径表是置顶常量**,用户以后要手动换色板,别把颜色散进代码里。
6. tooltip 保留,行为对齐 03。
7. 市界线(含飞地洞)画在最上层,底布点最下层,血块居中。



## 2. 常量区(文件顶部,全部集中)

```js
// —— 用户会改的 ——
const PAL = {                       // 顺序色带:中位胸径(英尺)
  "(0,10]":  "#f9f9f2", "(10,20]": "#dae0b7", "(20,30]": "#9acfb2",
  "(30,40]": "##4eabb1", "(40,Inf]": "#3E9596" };
const GREY   = "#d1d1d1";           // n>0 但 diam 未测(106 格)的血块颜色
const FABRIC = "#d1d1d1";           // 0 树底布点
const K = 1.5;                      // 光环系数:核半径 = K × 显示半径。唯一手感旋钮,1.3(紧)–1.8(黏)
// —— 与 03 锁定一致,别动 ——
const RADII = { "(-1,0]": .7, "(0,3]": 1.4, "(3,8]": 2.0, "(8,15]": 2.6, "(15,Inf]": 3.2 }; // 逻辑 px
const W = 1400, M = 16;             // 画布逻辑宽、边距
const CELL = 150;                   // 米
```

阈值 **T 由 K 派生,不是独立旋钮**(这就是决策 3 的数学形式):

```js
const T = Math.pow(1 - 1/(K*K), 2);   // 单点场在 d = r_display 处的值,K=1.5 → T≈0.309
```

推导:核函数 f(d) = (1 − d²/R²)²,R = K·r。要求等值线 f = T 恰好落在 d = r 上 → T = (1 − 1/K²)²。对所有档位同时成立(R 与 r 同比例),所以一个 K 管全部。

## 3. 坐标与画布

**全程用逻辑像素坐标**,不在 shader 里碰 UTM。加载 grid.csv 后,scale 公式必须逐字复制 03:

```js
const x = d3.scaleLinear(d3.extent(grid, d => d.x), [M, W - M]);
const H = M * 2 + (x(1) - x(0)) * (d3.max(grid, d => d.y) - d3.min(grid, d => d.y));
const y = d3.scaleLinear(d3.extent(grid, d => d.y), [H - M, M]);
```

- 每个点预计算 `px = x(d.x), py = y(d.y)`,three 里的 position 直接用 `(px, py, 0)`。
- 相机:`new THREE.OrthographicCamera(0, W, 0, H, -1, 1)`(left, right, **top=0, bottom=H**,让 y 向下,和像素坐标同向,免得整图上下颠倒)。
- renderer:`{ antialias: true, alpha: true }`,`setSize(W, H)`,`setPixelRatio(Math.min(devicePixelRatio, 2))`。CSS 白底。



## 4. 渲染架构:两趟

```
Pass 1  n>0 的点 → THREE.Points(自定义 ShaderMaterial, 加法累积)
        → WebGLRenderTarget "field"(RGBA = [Σ rgb·w, Σ w], HalfFloatType)
Pass 2  全屏 quad 采样 field → w<T 丢弃;否则 color = rgb/w,边缘 smoothstep 抗锯齿
主场景一次 render:底布 Points → quad(贴 field 纹理)→ 市界 Line,painter 顺序
```



### Pass 1 · 场累积

几何:`BufferGeometry`,attributes:`position`(px 坐标)、`aRadius`(**核半径** = K × RADII[size_cl],逻辑 px)、`aColor`(vec3,PAL[color_cl] 或 GREY)。

```glsl
// vertex
attribute float aRadius;
attribute vec3  aColor;
varying vec3 vColor;
uniform float uDPR;
void main() {
  vColor = aColor;
  gl_Position  = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
  gl_PointSize = 2.0 * aRadius * uDPR;      // 精灵直径 = 2R 物理 px
}
// fragment
varying vec3 vColor;
void main() {
  vec2 p = gl_PointCoord * 2.0 - 1.0;
  float d2 = dot(p, p);
  if (d2 > 1.0) discard;
  float w = 1.0 - d2;  w *= w;              // f = (1 - d²/R²)²
  gl_FragColor = vec4(vColor * w, w);       // 预乘累积:RGB×w 和 w 一起加
}
```

**混合模式陷阱(最容易翻车的一处)**:不要用 `THREE.AdditiveBlending` —— 它是 `src=SrcAlpha, dst=One`,会把 rgb 再乘一次 α,得到 w² 破坏归一化。必须纯 ONE/ONE:

```js
blending: THREE.CustomBlending,
blendEquation: THREE.AddEquation,
blendSrc: THREE.OneFactor,      blendDst: THREE.OneFactor,
blendSrcAlpha: THREE.OneFactor, blendDstAlpha: THREE.OneFactor,
depthTest: false, depthWrite: false, transparent: true
```

RenderTarget:尺寸 = 画布**物理**像素(W×DPR, H×DPR),`{ type: THREE.HalfFloatType, depthBuffer: false }`。渲染前 `renderer.setClearColor(0x000000, 0)` 清成全零。

### Pass 2 · 阈值切割

全屏 quad(`PlaneGeometry(2,2)` + 恒等投影,或 three 常见的 fullscreen triangle 写法均可),材质 `transparent: true, depthTest: false`:

```glsl
uniform sampler2D uField;
uniform float uT;
varying vec2 vUv;
void main() {
  vec4 f = texture2D(uField, vUv);
  float a = smoothstep(uT * 0.85, uT * 1.15, f.a);   // 1–2px 软边抗锯齿
  if (a <= 0.0) discard;
  gl_FragColor = vec4(f.rgb / max(f.a, 1e-6), a);    // 除回 w = 加权平均色
}
```



### 主场景图层(renderOrder)

1. **底布点**:n==0 的格,`THREE.Points` + `PointsMaterial({ size: 1.4, sizeAttenuation: false, color: FABRIC })`(1.4 = 直径,对应 03 的 r=.7)。
2. **metaball quad**(贴 field 纹理)。
3. **市界线**:limits_xy.csv 按 `(geom,part,hole)` 分组,每组一个 `THREE.LineLoop`,`LineBasicMaterial({ color: 0x8c8c8c })`,顶点同样过 x()/y() 换算。飞地的洞就是普通的环,画出来即可。



## 5. 数据解析细节

- `d3.csv(url, d3.autoType)` 之后再手动清洗:`diam === "NA" ? null : d.diam`;`color_cl === "NA" ? null : d.color_cl`(autoType 不会转 `"NA"`)。
- 血块颜色:`PAL[color_cl] ?? GREY`。
- 分层:`n > 0` → 场;`n === 0` → 底布。



## 6. Tooltip

Feel free to use three.js with Svelte to achieve this

```js
const cells = new Map(grid.map(d => [`${d.x},${d.y}`, d]));   // UTM 格心为 key
canvas.addEventListener("pointermove", e => {
  const r = canvas.getBoundingClientRect();
  const ux = x.invert(e.clientX - r.left);       // 逻辑px → UTM
  const uy = y.invert(e.clientY - r.top);
  const key = `${Math.floor(ux/CELL)*CELL + CELL/2},${Math.floor(uy/CELL)*CELL + CELL/2}`;
  const d = cells.get(key);
  // d 存在 → 显示 `${d.n} 棵 · 中位胸径 ${d.diam ?? "—"} ft`,跟随鼠标 +12px
  // d 不存在(市界外)→ 隐藏
});
```

血块内部照样报出鼠标脚下那一格的数——tooltip 走数据查表,与渲染无关。

## 7. 页面骨架

照抄 03:`<h1>` 标题(改为 "San Jose 行道树 · 150 m 格网 · metaball")、一行说明 `<p>`、canvas、tip div。样式极简 system-ui,白底。

## 8. 验收清单(逐条自查)

- [ ] http 服务下打开,console 零报错
- [ ] 孤立点(城市边缘)与 03 同位置的点**同色同大小**——并排开两个 tab 对比
- [ ] 密集区(Willow Glen、Rose Garden 一带)连片熔成有机血块,血块内不同档颜色平滑过渡,无硬边、无网格状 w² 斑点(有斑点 = 混合模式错了,回看 §4 陷阱)
- [ ] 灰色底布点阵完整可见,没被血块层遮没
- [ ] 市界线及飞地的洞清晰;界外无任何血块
- [ ] tooltip:同一鼠标位置的读数与 03 完全一致;界外隐藏
- [ ] 改顶部 `K`(1.3 / 1.8)刷新,熔合程度肉眼可辨地变紧/变黏;孤立点大小不变
- [ ] 换 `PAL` 里任意色值,只改一处即生效
- [ ] retina 屏上血块边缘平滑(smoothstep 生效),非 retina 不糊



## 9. 明确不做

zoom/pan、动画、resize 自适应(固定 1400 逻辑px)、图例(印刷版已有)、SSR/构建工具、对 03 的任何改动。