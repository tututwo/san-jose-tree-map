#!/usr/bin/env bash
# 第 0 步 下载 + 第 1 步 GDAL 入库。重跑安全:已下载的原料不重下,gpkg 每次重建。
set -euo pipefail
cd "$(dirname "$0")"

[ -f trees.geojson ]  || curl -L -o trees.geojson  "https://gisdata-csj.opendata.arcgis.com/api/download/v1/items/7db16e012fe8402db45074cd260c8f4e/geojson?layers=510"
[ -f limits.geojson ] || curl -L -o limits.geojson "https://gisdata-csj.opendata.arcgis.com/api/download/v1/items/f9d06700dae94c35a46cdf34c47e6e4e/geojson?layers=372"

rm -f sj.gpkg
ogr2ogr -t_srs EPSG:32610 -nln limits sj.gpkg limits.geojson
ogr2ogr -t_srs EPSG:32610 -nln trees -update \
        -where "VACANTSITE = 'No'" sj.gpkg trees.geojson

ogrinfo -so sj.gpkg trees        # 体检:要素数和 SRS,总数写进图注
