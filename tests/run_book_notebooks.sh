#!/usr/bin/env bash
# Execute the course book's demo notebooks inside a built course image.
#
#   tests/run_book_notebooks.sh IMAGE BOOK_REPO_DIR OUTPUT_DIR [NOTEBOOK ...]
#
# Each notebook runs in its own container limited to 4 GB of RAM (about what a
# student gets on the UW-IT JupyterHub). The book checkout is mounted read-write
# at /home/jovyan/GDA_Wi27_jupyterbook, and OUTPUT_DIR/gda_demo_data at
# /home/jovyan/gda_demo_data (where the demos store downloads), so download
# notebooks leave data for the notebooks that follow them, as on the hub. Results are appended to OUTPUT_DIR/results.jsonl.
# Extra environment for the containers (for example proxy settings) can be passed
# with DOCKER_RUN_ARGS.
set -uo pipefail
IMAGE=$1; BOOK=$(realpath "$2"); OUT=$(realpath -m "$3"); shift 3
MEM=${MEM_LIMIT:-4g}
TIMEOUT=${CELL_TIMEOUT:-1800}
HERE=$(dirname "$(realpath "$0")")
DATA=${DATA_DIR:-$OUT/gda_demo_data}; mkdir -p "$OUT" "$DATA"
chmod a+rwx "$OUT"

# Demo notebooks in book order; download notebooks run before the demos that use their data.
DEFAULT=(
  01_Github_Python/01_demo_python.ipynb
  01_Github_Python/geospatial_gallery.ipynb
  02_NumPy_Pandas_Matplotlib/02_demo_numpy_pandas.ipynb
  02_NumPy_Pandas_Matplotlib/02_demo_matplotlib.ipynb
  03_Vector1_Geopandas_CRS_Proj/03_demo_geopandas_crs.ipynb
  03_Vector1_Geopandas_CRS_Proj/03_demo_projection_tradeoffs.ipynb
  04_Raster1/04_demo_download.ipynb
  04_Raster1/04_demo_array_masking.ipynb
  04_Raster1/04_demo_raster_packages_gdal.ipynb
  04_Raster1/04_demo_raster_packages_rasterio.ipynb
  04_Raster1/04_demo_raster_packages_rioxarray.ipynb
  05_Vector2/05_demo.ipynb
  06_Raster2/06_demo_download.ipynb
  06_Raster2/06_demo.ipynb
  07_NDarray/07_demo_download.ipynb
  07_NDarray/07_demo.ipynb
  07_NDarray/07_demo_pca_eof.ipynb
  08_Geostatistics/08_demo_download.ipynb
  08_Geostatistics/08_demo.ipynb
  08_Geostatistics/08_demo_timestamps.ipynb
  09_Advanced_workflows/09_demo_package_development.ipynb
  09_Advanced_workflows/09_demo_stac.ipynb
  09_Advanced_workflows/09_demo_dask.ipynb
)
if [ $# -gt 0 ]; then NBS=("$@"); else NBS=("${DEFAULT[@]}"); fi

for nb in "${NBS[@]}"; do
  echo "=== $nb" >&2
  docker run --rm --memory="$MEM" --memory-swap="$MEM" \
    ${DOCKER_RUN_ARGS:-} \
    -v "$BOOK":/home/jovyan/GDA_Wi27_jupyterbook \
    -v "$DATA":/home/jovyan/gda_demo_data \
    -v "$HERE/run_notebook.py":/tmp/run_notebook.py:ro \
    -v "$OUT":/out \
    --entrypoint bash "$IMAGE" -c \
    "cd /home/jovyan/GDA_Wi27_jupyterbook/book/modules/$(dirname "$nb") && \
     timeout $((TIMEOUT * 4)) python /tmp/run_notebook.py $(basename "$nb") /out/executed/$(dirname "$nb") $TIMEOUT" \
    > "$OUT/$(basename "$nb" .ipynb).log" 2>&1
  rc=$?
  line=$(grep '^RESULT ' "$OUT/$(basename "$nb" .ipynb).log" | tail -1 | cut -c8-)
  if [ -z "$line" ]; then
    # container killed (OOM, outer timeout) before the runner could report
    line="{\"notebook\": \"$(basename "$nb")\", \"status\": \"fail\", \"exception\": \"container exit $rc\"}"
  fi
  echo "$line" | tee -a "$OUT/results.jsonl"
done
