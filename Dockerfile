# Dockerfile
# Base: Jupyter Docker Stacks minimal-notebook, pinned by date tag and digest.
# The Docker Stacks are published on quay.io; the Docker Hub copies stopped updating in October 2023.
# This tag provides Python 3.14, JupyterLab 4.7 and JupyterHub 6.2 on Ubuntu 26.04.
FROM quay.io/jupyter/minimal-notebook:2026-12-15@sha256:3146adc11236d1f43d50bbe6d0a870b6ae9a237b7961121ff12bded1b476bdbd

ENV PROJ_LIB=/opt/conda/share/proj/
# Install system dependencies
COPY apt.txt /tmp/apt.txt
USER root
RUN apt-get update && \
    xargs apt-get install -y < /tmp/apt.txt && \
    apt-get install -y sqlite3 libsqlite3-dev && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Switch back to jovyan user
USER ${NB_UID}

# Copy environment.yml
COPY environment.yml /tmp/environment.yml

# Create conda environment
RUN mamba env update -n base -f /tmp/environment.yml && \
    mamba clean --all -f -y

# Course-wide matplotlib defaults (see the comment in the file).
COPY matplotlibrc /opt/conda/etc/matplotlibrc
ENV MATPLOTLIBRC=/opt/conda/etc/matplotlibrc

# Course-wide IPython defaults that keep kernel memory down (see the comments in the file).
COPY ipython_config.py /opt/conda/etc/ipython/ipython_config.py
