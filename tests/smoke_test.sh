#!/usr/bin/env bash
# Quick checks that a built course image is usable on JupyterHub.
#   tests/smoke_test.sh IMAGE
set -euo pipefail
IMAGE=${1:?usage: smoke_test.sh IMAGE}

docker run --rm --entrypoint bash "$IMAGE" -c '
set -euo pipefail
echo "--- versions"
python --version
jupyter lab --version
jupyterhub-singleuser --version
echo "--- imports"
python - <<EOF
import importlib
# dask_labextension is checked as a server extension below (importing it outside a
# running server fails on Python 3.14).
mods = """bokeh cartopy contextily dask datashader descartes distributed
fiona folium fsspec gcsfs osgeo.gdal geojson geopandas geoviews h5py holoviews hvplot intake
ipyleaflet ipympl ipywidgets jupyter_server_proxy matplotlib matplotlib_scalebar nbgitpuller numpy
odc.stac pandas panel PIL planetary_computer pyogrio pyproj pystac rasterio rasterstats rio_cogeo
rioxarray requests s3fs sklearn skimage scipy sqlite3 seaborn shapely xrspatial zarr
easysnowdata pooch esda libpysal splot pytest skgstat osmnx xeofs jupyter_resource_usage ee xee vega_datasets""".split()
failed = []
for m in mods:
    try:
        importlib.import_module(m)
    except Exception as e:
        failed.append(f"{m}: {type(e).__name__}: {e}")
print(f"imported {len(mods) - len(failed)}/{len(mods)} modules")
if failed:
    print("\n".join(failed))
    raise SystemExit(1)
from osgeo import gdal
import pyproj
print("GDAL", gdal.__version__, "| PROJ", pyproj.proj_version_str)
EOF
echo "--- server extensions"
exts=$(jupyter server extension list 2>&1)
for e in nbgitpuller jupyter_resource_usage jupyter_server_proxy dask_labextension; do
  echo "$exts" | grep -q "$e .*OK" || { echo "server extension $e not OK"; exit 1; }
done
echo "--- start a Jupyter server and query it"
jupyter lab --no-browser --ip=127.0.0.1 --port=8899 --IdentityProvider.token=smoke > /tmp/lab.log 2>&1 &
for i in $(seq 60); do curl -sf "http://127.0.0.1:8899/api/status?token=smoke" > /dev/null && break; sleep 1; done
curl -sf "http://127.0.0.1:8899/api/status?token=smoke"; echo
curl -sf "http://127.0.0.1:8899/api/metrics/v1?token=smoke" > /dev/null && echo "resource-usage metrics endpoint OK"
if grep -E "Traceback|Failed to load|failed to load" /tmp/lab.log; then echo "errors in server log"; exit 1; fi
kill %1; wait %1 2> /dev/null || true
echo "--- course matplotlib defaults"
python -c "import matplotlib as m; assert m.rcParams[\"image.interpolation_stage\"] == \"data\", m.matplotlib_fname(); print(m.matplotlib_fname())"
echo "--- course IPython defaults"
ipython -c "ip = get_ipython(); assert ip.cache_size == 0, ip.cache_size; assert ip.events.callbacks[\"post_run_cell\"], \"no post_run_cell hook\"; print(\"cache_size 0, gc after each cell\")"
echo "--- command-line tools the notebooks call"
gdalinfo --version
for c in gdalwarp gdaldem gdalbuildvrt gdaladdo gdalsrsinfo unzip zip wget git; do command -v $c > /dev/null || { echo "missing: $c"; exit 1; }; done
echo "tools OK"
echo "smoke test passed"
'
