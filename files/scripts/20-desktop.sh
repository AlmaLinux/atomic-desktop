#!/usr/bin/env bash

set -xeuo pipefail

dnf install -y \
    @core \
    @fonts \
    @guest-desktop-agents \
    @hardware-support \
    @input-methods \
    @multimedia \
    @networkmanager-submodules \
    @print-client \
    @standard \
    glibc-all-langpacks

if [[ "${VARIANT}" == "gnome" ]]; then
    # aarch64 doesn't have @workstation group
    if [[ "${TARGETARCH}" == "arm64" ]]; then
        dnf install -y \
            @gnome-desktop \
            @internet-browser \
            @workstation-product
    else
        dnf install -y \
            @"Workstation"
    fi

    systemctl enable gdm

elif [[ "${VARIANT}" == "kde" ]]; then
    # EPEL 10s has no okular for Qt 6.11 yet
    OKULAR=okular
    grep -q Kitten /etc/os-release && OKULAR=

    dnf install -y \
        --exclude=plasma-discover-packagekit \
        @"KDE Plasma Workspaces" \
        gwenview \
        ${OKULAR}

    systemctl enable plasmalogin

elif [[ "${VARIANT}" == "cosmic" ]]; then
    # workaround: cosmic-greeter requires fprintd-pam but for aarch64 it's only in devel repo
    if [[ "${TARGETARCH}" == "arm64" && ! $(dnf repoinfo devel -q | grep enabled) ]]; then
        # almalinux-release-devel, or almalinux-kitten-release-devel on Kitten
        dnf install -y "$(rpm -q --qf '%{NAME}' --whatprovides almalinux-release)-devel"
        dnf config-manager --set-disabled devel
        dnf install -y fprintd-pam --enablerepo=devel
    fi

    dnf copr enable -y "ligenix/enterprise-cosmic" "rhel+epel-10-$(uname -m)"
    dnf install -y \
        cosmic-desktop \
        initial-setup \
        initial-setup-gui-wayland-cosmic

    systemctl enable cosmic-greeter
    # cosmic-greeter can't create the first user, initial-setup does it before the greeter starts
    systemctl enable initial-setup

else
    true

fi

systemctl set-default graphical.target

dnf -y remove \
    setroubleshoot \
    PackageKit-command-not-found
