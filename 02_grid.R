#!/usr/bin/env Rscript
# 第 2 步 · 栅格掩膜一石三鸟:定底布 / 当裁剪器 / 抠出飞地的洞
library(terra); library(dplyr)
local({ a <- grep("^--file=", commandArgs(), value = TRUE)   # Rscript 跑时切到脚本目录;source() 跑时不动
        if (length(a)) setwd(dirname(sub("^--file=", "", a))) })

CELL <- 150
lim <- vect("sj.gpkg", layer = "limits")
trs <- vect("sj.gpkg", layer = "trees")

# 范围吸附到 CELL 整数倍 —— 掩膜格心与下面的 floor 分箱天然同一套格网
e <- as.vector(ext(lim))
e <- ext(floor(e["xmin"]/CELL)*CELL, ceiling(e["xmax"]/CELL)*CELL,
         floor(e["ymin"]/CELL)*CELL, ceiling(e["ymax"]/CELL)*CELL)
msk    <- rasterize(lim, rast(e, resolution = CELL, crs = "EPSG:32610"))
fabric <- as.data.frame(xyFromCell(msk, cells(msk)))   # 市域内每个格心一行

xy <- crds(trs)
stats <- tibble(
    x = floor(xy[,1]/CELL)*CELL + CELL/2,
    y = floor(xy[,2]/CELL)*CELL + CELL/2,
    diam = na_if(trs$DIAMETER, 0)              # 0 = 未测,当缺失
  ) |>
  summarise(n = n(), diam = median(diam, na.rm = TRUE), .by = c(x, y))

grid <- left_join(fabric, stats, by = c("x", "y")) |>
  mutate(
    n        = coalesce(n, 0L),
    size_cl  = cut(n,    c(-1, 0, 3, 8, 15, Inf)),   # 第一档 = 0 棵 = 灰色底布
    color_cl = cut(diam, c(0, 10, 20, 30, 40, Inf))  # 英尺
  )
# 两套格网若差半个格,join 全落空,这里当场炸(界外杂散树正常掉几千棵以内)
stopifnot(sum(grid$n) > 0.95 * nrow(trs))

readr::write_csv(grid, "grid.csv")

# 市界描边给第 3 步用(不装 sf:terra 直接吐坐标)
readr::write_csv(as.data.frame(geom(lim))[, c("geom", "part", "hole", "x", "y")],
                 "limits_xy.csv")

cat(sprintf("格子 %d 个 | 有树 %d 个 (%.0f%%) | 落界内的树 %d / %d 棵\n",
            nrow(grid), sum(grid$n > 0), 100*mean(grid$n > 0),
            sum(grid$n), nrow(trs)))
