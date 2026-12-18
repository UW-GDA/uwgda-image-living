# Course-wide IPython defaults: keep memory use down on the 4 GB JupyterHub servers.
c = get_config()  # noqa: F821

# Do not keep every cell's result in Out[] and _ : a cell that ends with a plotting
# call would otherwise keep its figure, and a copy of the plotted raster, for the
# whole session.
c.InteractiveShell.cache_size = 0

# Free unreachable figures and arrays after each cell rather than whenever
# Python's garbage collector next happens to run.
c.InteractiveShellApp.exec_lines = [
    "import gc as _gc; get_ipython().events.register('post_run_cell', lambda *_a: _gc.collect())"
]
