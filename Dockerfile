# ba0fde3d-bee7-4307-b97b-17d0d20aff50
# Homebrew tarball, systemd units and shell integration from Universal Blue
# (https://github.com/ublue-os/brew). Pinned by digest, bumped by Dependabot.
FROM ghcr.io/ublue-os/brew:latest@sha256:24e334c634da33caac0b4e740780477195a1ef23651810edd89e3da3a519cd75 AS brew

# Allow build scripts to be referenced without being copied into the final image
FROM scratch AS ctx

COPY --from=brew /system_files /system_files/
COPY files/system /system_files/
COPY --chmod=0755 files/scripts /build_files/
COPY *.pub /keys/

# Base Image
FROM quay.io/almalinuxorg/atomic-desktop-cosmic:10@sha256:c0a37c925095dc94984be8f14d3001df24134b62a4ab2cf29de3484df7eaa761

ARG IMAGE_NAME
ARG IMAGE_REGISTRY
ARG VARIANT

RUN --mount=type=tmpfs,dst=/opt \
    --mount=type=tmpfs,dst=/tmp \
    --mount=type=bind,from=ctx,source=/,target=/ctx \
    /ctx/build_files/build.sh

### LINTING
## Verify final image and contents are correct.
RUN bootc container lint
