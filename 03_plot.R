#!/usr/bin/env Rscript
# 第 3 步 · 印刷版。色标从手册那条锁定的 9 档色带里等距抽 5 档,跨产品可比。
library(ggplot2); library(readr); library(dplyr)
local({ a <- grep("^--file=", commandArgs(), value = TRUE)   # Rscript 跑时切到脚本目录;source() 跑时不动
        if (length(a)) setwd(dirname(sub("^--file=", "", a))) })

grid <- read_csv("grid.csv", show_col_types = FALSE)
lim  <- read_csv("limits_xy.csv", show_col_types = FALSE)

PAL <- c("#faf7c0", "#8dcd6f", "#37ad71", "#157c8d", "#152f5e")   # 直径 <10 / 10-20 / 20-30 / 30-40 / 40+ ft
# 默认 sans 解析到 Helvetica,没有汉字字形 → PDF 里全是豆腐块。显式钉一个有 CJK 的字体,别靠 fallback
FONT <- "PingFang SC"
stopifnot(FONT %in% systemfonts::system_fonts()$family)

p <- ggplot(grid, aes(x, y)) +
  geom_point(aes(size = size_cl, colour = color_cl), stroke = 0) +
  geom_path(data = lim, aes(group = interaction(geom, part, hole)),
            colour = "grey55", linewidth = .15) +     # 飞地的洞自己讲故事
  scale_colour_manual(values = PAL, na.value = "grey82",       # 0 树底布 / 未测直径
                      breaks = levels(cut(1, c(0, 10, 20, 30, 40, Inf))),  # 图例不列 NA,但 NA 照画
                      labels = c("<10", "10–20", "20–30", "30–40", "40+ ft"),
                      name = "中位胸径") +
  scale_size_manual(values = c(.12, .4, .75, 1.15, 1.7),
                    labels = c("0", "1–3", "4–8", "9–15", "16+ 棵"),
                    name = "格内株数") +
  coord_equal(expand = FALSE) +
  labs(title = "San Jose 行道树 · 150 m 格网",
       caption = sprintf("%s 棵在册行道树(已剔除空树穴),%s 个 150 m 格 · EPSG:32610 · data.sanjoseca.gov",
                         format(sum(grid$n), big.mark = ","),
                         format(nrow(grid), big.mark = ","))) +
  theme_void(base_size = 9, base_family = FONT) +
  theme(plot.background = element_rect(fill = "white", colour = NA),
        plot.margin = margin(12, 12, 12, 12),
        legend.position = "right",
        plot.caption = element_text(colour = "grey40", hjust = 0))

ggsave("sj_trees_150m.png", p, width = 10, height = 11, dpi = 300)
# 坑:base pdf() 不认 CJK,中文被整个丢成小点(mbcsToSbcs conversion failure);
# 本机 cairo_pdf() 会静默退回 base pdf(dev.cur() 报的名字就是 "pdf"),一样丢。
# quartz 是这台机器上唯一认中文的矢量设备 —— macOS only,换平台要改回 cairo_pdf 并先验一次。
ggsave("sj_trees_150m.pdf", p, width = 10, height = 11,
       device = function(filename, width, height, ...)
         grDevices::quartz(file = filename, type = "pdf", width = width, height = height))
