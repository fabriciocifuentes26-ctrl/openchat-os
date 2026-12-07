# OpenChat OS: Bazzite (AMD/Intel GPU image, KDE) rebranded as "OpenChat".
# For NVIDIA use bazzite-nvidia, for handheld use bazzite-deck, for GNOME use bazzite-gnome.
FROM ghcr.io/ublue-os/bazzite:stable

COPY files/ /tmp/files/
COPY build_files/ /tmp/build_files/

RUN /tmp/build_files/build.sh && \
    rm -rf /tmp/files /tmp/build_files && \
    ostree container commit
