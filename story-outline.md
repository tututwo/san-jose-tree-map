# 大纲 · 一座城市把同一棵树种了十万遍

**载体**:three.js 滚动叙事地图。
**连续性设计**:全篇只有**一个场景、一份数据**——345,603 个 instanced point(268,480 实心 = 树,77,123 空心 = 空穴),150 m 格网(EPSG:32610,格心吸附,同 grid.csv)。每一幕不换数据、不换镜头系统,只换 **uniform**(着色规则)和相机位。观众逐渐意识到:**地图从头到尾没变,变的只是问题。**这句就是 three.js 版的主题句。

**数字标注图例**
- `[数据✓]` 我们自己从 sj.gpkg / trees.geojson 算出,仓库脚本可复现
- `[核✓]` 外部事实,经对抗核查存活(注明文件+页码)
- `[⚠未核]` 调研返回但**未过对抗核查**,发表前必须补验
- `[✋手查]` 机器查不了,要人工打开/打电话

---

## 第 0 幕 · 棋盘

**论点**:先让观众看见这座森林本身——以及它是谁的。

- 345,603 个在册穴位;268,480 棵在册树(其中 4,153 条 CONDITION 以 "Dead" 开头,图注必须写)`[数据✓]`
- 77,123 个空穴 `[数据✓]`
- **83.82% 归私人维护**(OWNEDBY: Private 225,053 / San Jose 34,535 / NA 8,889;若剔 NA 则 86.7%,用哪个口径都行但要写明)`[数据✓]`;法律依据 SJMC 13.28.400,"自 1951 年"这个年份出自市府网页而非法条本身 `[核✓,年份为 probable]`
- 县属飞地在市界内抠出的洞(21 个洞,limits 层)`[数据✓]`——"灰不是没有树,是不归这套清册管"

**three.js 时刻**:26 万个点从黑场浮现(instanced points,一次 draw call);相机自高空缓降。空穴此刻还不可见——留到第六幕。

---

## 第 1 幕 · 这座城市及格了

**论点**:按行业标尺,San Jose 是优等生。先真诚地夸,夸得越实,第二幕摔得越狠。

- 最大种 *Pistacia chinensis* 8.8%,最大属 Platanus 9.78% —— **10-20-30 规则双双通过** `[数据✓]`
- 全球 108 城均值:最常见分类单元约 20% 种 / 26% 属(Kendal, Dobbs & Lohr 2014, UFUG 13(3))——SJ 比世界均值好一倍 `[核✓]`
- WaPo 2025-07-29 已发布 SJ 城市级数字:267,101 street trees,Plane 10% / Pistachio 9% / Crape myrtle 8%(我在文章交互里亲自选中 San Jose 核对过)`[浏览器✓]`
- Kenney, van Wassenaer & Satel 2011 (AUF 37(3)) Appendix 1 四级标准:全市无种超 10% = "Good";**"Optimal" 要求邻里层级无种超 10%** —— SJ 是 Good 不是 Optimal `[✋手查:发表前人工复核那页表]`
- 市府自己的话,CFMP (2022) p.42 逐字:*"…may be at a level of diversity that would be resilient… but does not necessarily correlate to impacts experienced on a street or community scale."* `[核✓]`

**three.js 时刻**:26 万个点脱离地理位置,飞成一根根按属排序的条形(同一批 instance 变换插值)——统计视图与空间视图是同一批点的两种排布。条形图显示"及格",然后点飞回地面。

---

## 第 2 幕 · 它在街区尺度凝结成块 ★转折

**论点**:全市的及格是平均出来的幻觉。病不在市域尺度传播,它一棵传一棵。

- n≥15 的格子 7,596 个(已剔 sp2 缺失/Unknown;n≥15 是公开的最小样本阈值,必须印在图注)`[数据✓]`
- **750 格 ≥70% 同一个种;227 格 ≥90%;95 格 100%** `[数据✓]`
- 最大一块:**64 棵 Platanus acerifolia,100%,树干直径变异系数 0.13** ——同种,而且同龄,一次种下 `[数据✓]`
- ≥70% 格子的主导种:Platanus 198 格、Pistacia 142、Zelkova 68、Liquidambar 44 `[数据✓]`
- 同龄化梯度(去混种伪相关后,只在主导种内部算 CV):集中度 <30% → ≥70% 档,中位 CV 0.304 → 0.279,单调下降;极端格子 0.13–0.34 `[数据✓,方法注:全树种混算的 0.704→0.393 有混种混尺寸的伪相关,不可用]`
- 属级 ≥70% 的格子占 10.9%(n≥15)——与 WaPo 街段口径(Portland ~10% / Denver ~12% / SF ~23%)只能做量级参照,单元不同不可直接比 `[数据✓ / 浏览器✓]`
- 市府知道并且**选择了**它:CFMP p.52 Tier 3 逐字——*"…the extent to which monoculture street plantings would be allowed… continuity and aesthetics are important considerations…"* 单一街道是设计取舍,不是事故 `[核✓]`
- ⚠️ 措辞纪律:**别引 Santamour 当"被违反的权威"**——他原文反对街区尺度指控(p.60 "Twenty to fifty trees… do not constitute a 'dangerous' monoculture")`[核✓]`。标尺用 Kenney。

**three.js 时刻**(全篇核心特效):相机下降,fragment shader 里每格颜色随镜头高度从"全市平均色"插值到"本格主导种色"——**聚合谬误本身做成连续的视觉过程**:高空一片健康的杂色,落地凝成一块块单色斑。悬停任一格,弹出该格种植构成微条形。

---

## 第 3 幕 · 为什么:五个人、一张不公开的菜单、一间苗圃

**论点**:WaPo 说这是市场循环。San Jose 更狠:是写进法条的行政默认值。

- **SJMC 13.28.300(B)(3)** 逐字:*"Type and species of street tree **to be purchased by permittee, at permittee's expense**, to be planted"* ——居民掏钱,市府点菜 `[核✓,Municode 浏览器读取;原文链接 ✋手查存档]`
- 写这个字段的:**1 名树艺师 + 4 名助理**(Grand Jury 报告《A Canopy in Decline》2026-05-19)`[⚠未核;页码 ✋手查]`
- 菜单五十年不公开:2013 Tree Policy Manual 把选种踢给 SelecTree;2022 CFMP 附录 B 只有几何表(冠幅/株距/土方,八行,零树种名);官网 FAQ:想换树种请 email arborist@sanjoseca.gov `[核✓]`
- 审计逼出清单的时间线:2013 TPM 点名三种超标 → Audit 22-08(2023-01 上 Council)→ 2025-05-12 DOT 局长 Ristow 备忘 *"One open audit item remains…"* → 2025-08 / 2025-11 两份 PDF 终于公开 = **十二年** `[核✓;两份 PDF 的发布程序与确切日期 ✋手查]`
- 《Not Recommended for Planting》(2025-08) 亲口承认:*Pistacia chinensis* — "**over-planted**, limb failures are common";*Lagerstroemia* — "**over-planted**, small canopy";*Platanus × acerifolia* — "pest concern" `[核✓]`
- **该名单六属核心占现存立木 40.31%(108,220 棵);加 Acer/Pinus/Betula/Salix/Sequoia 到 46.81%;再加棕榈和 P. cerasifera 到 53.57%** `[数据✓,注明是作者加总,非市府公布数]`
- 免费种树计划点名禁六类(crape myrtle/liquidambar/Chinese pistache/maple/palm/magnolia)= 87,035 棵 = 32.42% `[数据✓ + 计划页面文字 核✓(Wayback 三快照)]`;注意 **Platanus 不在这份面向居民的禁令里**(窄版说法,宽版"从没被禁"已被 2025-08 名单推翻,禁用)`[核✓]`
- 循环的自认,CFMP p.130 逐字:*"Both OCF and City staff recognize the need to increase the variety of species available in the nursery… Further exploration into commercial nursery contracts for specific species is recommended."* `[核✓,两个 lens 独立确认]`;OCF 苗圃 250+ 种、contract-grow 提前期 1–2 年(CFMP pp.204-206)`[核✓]`
- 2003 Downtown Streetscape Master Plan 的三道棘轮(p.68-69):只有"本地已证明成功"的树才准入 / 空档按既有树种补 / 死树同种替换 `[核✓逐字;仅限 Greater Downtown;写 "published by the Redevelopment Agency",别写 adopted;RDA 已于 2012 依 AB X1 26 解散——当思想化石用]`
- **单一化是新的,不是化石**:全市树干中位 10 英寸;≥24" 只有 9.4%,≥30" 只有 3.6%——1960 年代 Hamann 大扩张(17→137 mi²,1,389 次并入)种的树几乎没剩 `[数据✓;Hamann 数字 ⚠未核]`
- 换血已经发生:1,300 条真 INSTALLDATE(2020-26)里,现存前五大种只被种了 **3 棵**;新菜单是 Zelkova/Acer × freemanii/Quercus shumardii/Ginkgo/Ulmus propinqua `[数据✓;渠道注:该样本 86.9% Private、散布 942 格,代表许可渠道而非全部种植;小径级样本(TRUNKDIAM=1)里紫薇仍占 12.9%,但紫薇常年细干,尺寸≠树龄,不能用来反驳]`

**SHRF 线(题眼,单独标注)**——全部 `[⚠未核,发表前必须专门补一轮对抗核查]`:
- Saratoga Horticultural Research Foundation:苗圃商办的非营利,距 SJ 市中心 8 英里
- 全市第一大种 'Keith Davey' 中国黄连木源自 **Los Altos 一座私家花园的一棵树**,1963 年专利,专利权归 SHRF
- Liquidambar 'Palo Alto' 1954 年由 SHRF 引种
- 2026 年 7 月,30 英里外一家批发苗圃仍在卖 SHRF 五六十年代目录;其菜单 320 属 1,424 品项,悬铃木只有 4 个、黄连木 3 个;全加州 2024 年只有 102 家卖落叶遮荫树
- 台词候选:"San Jose 最常见的行道树,是隔壁镇一座花园里那棵树的克隆。"

**three.js 时刻**:点按 Pistacia 图层,**23,718 个点各自向 Los Altos 那一个坐标发出一条发光曲线**(GPU line instancing)——一棵树 → 两万三千个克隆,谱系可视化。这是"只有 shader 做得出"的第一名。(若 SHRF 线核查失败,此特效降级为"同格同种连线"。)

---

## 第 4 幕 · 账单:虫已经进城了

**论点**:这不是假设风险。收账的已经到了,而且专吃我们种得最多的。

- 2023-11 市界内确认两株被侵染的 London plane(北加州首例);2024-08-23 县农业局宣布,FAQ 原话 *"eradication is probably not possible"*;2026-03-11 CAL FIRE 把 ISHB Zone of Infestation 扩至 Santa Clara County(835,227 acres)`[核✓,CAL FIRE 2026-03 文件]`
- 寄主占比(逐种匹配,种级):致死层 **10.85%**(UC ANR 口径)/ **16.6%**(UC IPM 口径,含 Liquidambar);枝枯层 14.79%;合计 **25.63%** `[数据✓,与 CAL FIRE/UFEI 独立计算 16%/23.8% 收敛 核✓]`
- Platanus 是全数据集唯一"属≈种"的干净情况:9.78% 里 9.653% 落致死层 `[数据✓]`
- **节制条款(必须同框)**:实测阔叶树死亡率 PSHB 5.6% / KSHB 7.8%,背景值 2%——**寄主≠侵染≠死亡,这是暴露图不是死亡预测** `[核✓,CAL FIRE 自引]`
- Quercus 陷阱:属级涂色会把 7 个百分点错归致死层(Q. ilex 1.855%、Q. virginiana 1.059% 不在名单;Q. lobata 0.753% 才是致死层)——**着色必须按具名病虫×寄主种集合,不按属** `[数据✓]`
- 实现陷阱:数据集拼写 `Gleditisia` 3,838 棵 vs 正确拼法 15 棵;buergeranum 561/正确拼法 0——匹配层必须先做学名规范化 `[数据✓]`
- 数据自带的已观测胁迫(NOTES 子串计数):anthracnose 4,930、dieback 10,609、fire blight 2,247、borer 660——炭疽与 sycamore leaf scale 为 Platanus 专属 `[数据✓]`
- 禁令:不画震中(没有任何来源给过市内方位)、不引用无日期的病例数、DED 只能当"这个经典案例在 SJ 不适用"讲(*U. americana* 仅 286 棵 = 0.107%,现存榆树几乎全是抗病世代)`[核✓ + 数据✓]`

**three.js 时刻**:病虫图层做成 **stencil 切换**——ISHB / 火疫病(Maleae 族,注意 Prunus 不是寄主)/ EAB(未来时,Fraxinus 4.45%)各是同一片点阵上的一张不同滤色片。致死层点做低频呼吸式发光(uniform 时钟)。**不做扩散动画**——没有流行病学模型,动画就是撒谎。

---

## 第 5 幕 · 谁付账

**论点**:风险的分布和责任的分布是同一张图——这是 WaPo 完全没有的一层。

- 83.82% 私人维护 `[数据✓]`;市府 ISHB 页自认:响应 *"needs to be consistent and widespread to be effective"*——碎片化产权做不到 `[核✓]`
- 救助不对称:市府付**中度**侵染的治疗费,**重度**侵染的移除费归业主 `[核✓]`
- 最坏情形 69,000 棵、$19.7M 移除费落在居民头上 `[⚠未核]`
- 人行道修复均价 $3,000 归业主;困难减免 FY2024-25 批准率不足一半;撤销私人责任制要市府每年 $20-24M(现森林预算 $3.89M),维持现状则居民年付约 $42.41M `[⚠未核,全部出自 Grand Jury lens]`
- 树冠公平:负担最重的 census tract 均值 12.04% vs 最轻 16.87% `[⚠未核]`
- Grand Jury 把 SJ 单独归入最严一类:"Property Owners are Fully Responsible" `[⚠未核 + ✋手查报告页码]`

**three.js 时刻**:同一片点阵按 OWNEDBY 重新着色——83.82% 的点转成一种"账单色"。然后叠上第 4 幕的致死层 stencil:**两层同时亮的点 = 高风险 ∩ 私人自付**。点任意一个点:树种、直径、归属、若感染谁付钱。

---

## 第 6 幕 · 时间机(向前开)

**论点**:第一版企划想做"看城市从 1980 年绿起来"的时间机,被数据杀了(INSTALLDATE 0.5%)。但时间机能造——**朝前开**。

- 77,123 个空穴此刻才显形(空心点亮起)——其中 **61,042 个宽度 ≥4 ft 可直接种** `[数据✓]`;空穴的量测字段完整度与活树持平(SPACEWIDTH 98.8%)——普查员把坑量了 `[数据✓]`
- 新菜单已经翻转:2025-11《Tree Species List》83 taxa、72 个可做街道树 `[核✓]`;OCF 现货 0 株四大老种 `[⚠未核]`
- 但构成的惯性:2020(CFMP Table 8)→ 2026(本数据),三大树种各只降约 1 个百分点——**两个快照并列必须标年份** `[核✓]`
- 当前种植速度约 2,000 棵/年(CFMP 目标 2,000,实际 1,500–2,500;树冠目标实需 4,547/年)`[核✓]`
- 算术:**填满空穴 = 39 年;再替换 108,220 棵"别再种"的 = 再加 54 年** `[数据✓,基于核✓的速率]`
- 历史对照:三个立过又没达成的种树目标——1989 年"一百万棵"、2005 年"填一半空穴"、2007 年 Green Vision"十万棵"(实种约 1.5–2 万)`[⚠未核]`
- Kicker:72 个可选 taxa 里 **16 个是 Quercus(22%)**,替换一个该属已占约 7.6% 的森林,而 Quercus 被四种病虫按四种相反方式切分——**下一轮单一化的规格书已经写好了** `[数据✓ + 核✓]`

**three.js 时刻**(全篇收尾):一根年份滑杆,从 2026 拖到 2120。空心点以 2,000 棵/年的速度按新菜单配色实心化;右上角年份计数器越跑越久。观众自己拖,自己感受"39 年"和"93 年"是什么长度。**这是诚实版时间机:过去的数据没有,未来的算术有。**最后一帧定格在滑杆尽头,浮出一行:*字段里没有过去,只有没种的树。*

---

## 全局禁用清单(核查已判死,别回潮)

1. ❌ DED 当开场(SJ 美国榆 0.107%,现存榆树是抗病世代)——只能当"不适用"讲
2. ❌ 任何扩散/死亡动画;本作是**暴露图**
3. ❌ "圣何塞没有批准清单"(有,只是五十年不公开)
4. ❌ "Platanus 从没被任何名单禁"(2025-08 名单列了;窄版:不在免费计划点名禁令里)
5. ❌ "Liquidambar 2003 年起被禁"(RDA 导则非法规,机构 2012 已解散)
6. ❌ 2003 Downtown 计划写 "adopted"(写 published)
7. ❌ Res. 80369 / Council File 配对(22-041 vs 22-133 未解决,✋手查会议纪要)
8. ❌ MS-21.10 vs 21.20 编号(CFMP 自相矛盾,✋手查 General Plan)
9. ❌ CFMP 2020 快照数字与本数据 2026 快照混排(必须标年份)
10. ❌ 冠幅面积写成 "leaf area" 或 "Importance Value"(写 crown-projection-weighted)
11. ❌ n≈15 的格子用 Shannon(样本量机械封顶);用原始占比 + 公开 n≥15 阈值
12. ❌ Santamour 当被违反的权威(他反对街区尺度指控);标尺引 Kenney 2011
13. ❌ "没人做过街区级图"(WaPo 已做三城;SJ 的街区级渲染空缺才是我们的位置)
14. ❌ "one in every five trees" 归给任何研究方(市府说法,分母未公布)

## 发表前手查清单

1. Municode 13.28.300/.310/.400 与 13.32.020(J)(3) 原文存档(自动抓取 403)
2. Kenney 2011 Appendix 1 那页四级表
3. Grand Jury《A Canopy in Decline》页码 + 市府是否已依 Penal Code §933(c) 回复;报告里全部美元数字
4. 两份 2025 PDF(Not Recommended / Tree Species List)的发布日期与批准程序(showpublisheddocument URL 时间戳可反推)
5. 免费计划所指 "list of approved species" 是否就是 2025-11 清单(DOT 408-794-1901 / arborist@sanjoseca.gov)——若至今仍是另一份不公开文件,本身就是一条结论
6. Audit 22-08 rec #06 是否已在 2026-06 目标日结案
7. **SHRF 整条线**(Keith Davey 专利、Los Altos 花园、'Palo Alto' 1954、30 英里苗圃目录、102 家)——建议单独跑一轮对抗核查
8. CDFA *Ceratocystis platani* pest rating PDF(2025-08,机器不可读)
9. 市府 ISHB 交互地图当前病例数(用时加日期戳)
