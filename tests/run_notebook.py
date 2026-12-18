"""Execute one notebook inside the course image and print a JSON result line.

Usage (inside the container):
    python run_notebook.py NOTEBOOK.ipynb OUTPUT_DIR [TIMEOUT_SECONDS]

Uses nbclient, which ships with the Jupyter base image, so no extra packages
are needed. Every cell is run even after an error (allow_errors). An error is
"expected" when the committed notebook already shows an error output in that
cell (intentional teaching examples such as np.array(0, 1, 2)); any other error
makes the notebook fail. Reports pass/fail, runtime, peak memory of the
container (cgroup v2 memory.peak), and each unexpected error's cell index, name
and message. When the kernel dies or a cell times out, "cell" is the index
of the cell that was running.
"""
import json
import os
import sys
import time
from pathlib import Path

import nbformat
from nbclient import NotebookClient
from nbclient.exceptions import CellTimeoutError, DeadKernelError


def peak_memory_mb():
    for p in ("/sys/fs/cgroup/memory.peak", "/sys/fs/cgroup/memory/memory.max_usage_in_bytes"):
        try:
            return round(int(Path(p).read_text().strip()) / 2**20)
        except (OSError, ValueError):
            continue
    return None


def main():
    nb_path = Path(sys.argv[1]).resolve()
    out_dir = Path(sys.argv[2])
    timeout = int(sys.argv[3]) if len(sys.argv) > 3 else 1800
    out_dir.mkdir(parents=True, exist_ok=True)

    nb = nbformat.read(nb_path, as_version=4)
    committed_errors = {
        i for i, c in enumerate(nb.cells)
        if any(o.get("output_type") == "error" for o in c.get("outputs", []))
    }
    client = NotebookClient(
        nb,
        timeout=timeout,
        kernel_name="python3",
        allow_errors=True,
        resources={"metadata": {"path": str(nb_path.parent)}},
    )
    current = {"cell": None}

    def on_cell_start(cell, cell_index):
        current["cell"] = cell_index

    client.on_cell_start = on_cell_start
    result = {"notebook": nb_path.name, "status": "pass"}
    t0 = time.time()
    try:
        client.execute()
    except (CellTimeoutError, DeadKernelError) as exc:
        result["status"] = "fail"
        result["exception"] = type(exc).__name__
        result["evalue"] = str(exc)[-500:]
        result["cell"] = current["cell"]
    except Exception as exc:  # kernel start failures etc.
        result["status"] = "fail"
        result["exception"] = type(exc).__name__
        result["evalue"] = str(exc)[-500:]
    errors, expected = [], []
    for i, cell in enumerate(nb.cells):
        for out in cell.get("outputs", []):
            if out.get("output_type") == "error":
                e = {"cell": i, "ename": out.get("ename"),
                     "evalue": str(out.get("evalue"))[:400], "source": cell.source[:200]}
                (expected if i in committed_errors else errors).append(e)
                break
    if errors:
        result["status"] = "fail"
    result["errors"] = errors
    result["expected_errors"] = [(e["cell"], e["ename"]) for e in expected]
    result["runtime_s"] = round(time.time() - t0, 1)
    result["peak_mem_mb"] = peak_memory_mb()
    nbformat.write(nb, out_dir / nb_path.name)
    print("RESULT " + json.dumps(result), flush=True)


if __name__ == "__main__":
    main()
