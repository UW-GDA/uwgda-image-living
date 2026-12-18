# uwgda-image-living - GDA Docker Environment

This repository contains the configuration for building the Docker image used on the JupyterHub for the UW Geospatial Data Analysis course (CEE 467 / CEWA 567).

## Image location and tags
The image is published to `ghcr.io/uw-gda/uwgda-image-living`.

| Tag | Meaning |
| --- | --- |
| `2027.01`, `2027.02`, ... | One per release. Never overwritten. Use one of these (ideally with its digest) for a JupyterHub. |
| `2027` | The newest release for that year's offering. |
| `2026` | The image used for the previous offering. |
| `latest` | The newest release of any year. |

To pull the image for a given year:

```bash
docker pull ghcr.io/uw-gda/uwgda-image-living:2027
```

To run JupyterLab locally with the current directory mounted:

```bash
docker compose up
```

## Contents
* `Dockerfile`: starts from a Jupyter Docker Stacks `minimal-notebook` image, pinned by date tag and digest
* `environment.yml`: the conda packages we ask for, with pinned versions
* `conda-linux-64.lock` and `pip.lock.txt`: the exact, complete package set (including all dependencies) that the image is built from, so that a rebuild gives the same environment
* `scripts/relock.sh`: solves `environment.yml` again and rewrites the lock files
* `tests/`: a quick smoke test of a built image, and a script that runs the course notebooks inside it
* `apt.txt`: system packages
* `matplotlibrc` and `ipython_config.py`: course-wide defaults that keep kernel memory use down on the 4 GB JupyterHub servers (see the comments in each file)

## Modifying the environment
1. Update `environment.yml` to add/remove conda packages, or change their versions
2. Run `scripts/relock.sh` (needs Docker) to solve the environment and rewrite the lock files. Review the diff of the lock files.
3. Update `apt.txt` to add/remove system packages
4. Build and test locally (see below)
5. Commit and push. GitHub Actions builds the image and runs the smoke test, but does not publish it.

## Testing
```bash
docker build -t course-image:test .
tests/smoke_test.sh course-image:test
```

To run the demo notebooks from a clone of the course book inside the image, each limited to 4 GB of memory like a JupyterHub server:

```bash
tests/run_book_notebooks.sh course-image:test /path/to/GDA_Wi27_jupyterbook /path/to/output_dir
```

Results are written to `results.jsonl` in the output directory. Notebooks can also be listed individually (see the comments in the script). Some notebooks need API keys in the home directory, which can be mounted with `DOCKER_RUN_ARGS`.

## Publishing a release
1. On GitHub, go to Actions > "Build and publish course image" > Run workflow
2. Enter the next release tag for the year (for example `2027.02`). The workflow refuses to overwrite an existing release.
3. The workflow pushes the release tag, moves the year tag (`2027`) and, unless unchecked, moves `latest`. The image digest is written to the run summary.
4. Mark the same commit with a git tag so the source of each release is easy to find:

```bash
git tag 2027.02
git push origin 2027.02
```
