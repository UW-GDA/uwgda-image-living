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
* `environment.yml`: conda packages, installed into the `base` environment
* `apt.txt`: system packages
* `matplotlibrc` and `ipython_config.py`: course-wide defaults that keep kernel memory use down on the 4 GB JupyterHub servers (see the comments in each file)

## Modifying the environment
1. Update `environment.yml` to add/remove conda packages
2. Update `apt.txt` to add/remove system packages
3. Commit and push. GitHub Actions builds the image to check that it still builds, but does not publish it.

## Publishing a release
1. On GitHub, go to Actions > "Build and publish course image" > Run workflow
2. Enter the next release tag for the year (for example `2027.02`). The workflow refuses to overwrite an existing release.
3. The workflow pushes the release tag, moves the year tag (`2027`) and, unless unchecked, moves `latest`. The image digest is written to the run summary.
4. Mark the same commit with a git tag so the source of each release is easy to find:

```bash
git tag 2027.02
git push origin 2027.02
```
