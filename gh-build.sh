#!/usr/bin/env bash

# SPDX-License-Identifier: BSD-3-Clause
# Copyright 2026 <Nitrux Latinoamericana S.C. <hello@nxos.org>>

set -e

upstream_url="https://github.com/89luca89/distrobox"
version="${1:-latest}"

if [[ "$version" == "latest" ]]; then
    release_url="$(curl --fail --location --silent --show-error \
        --output /dev/null --write-out '%{url_effective}' \
        "${upstream_url}/releases/latest")"
    version="${release_url##*/}"
fi

if [[ ! "$version" =~ ^[0-9]+(\.[0-9]+)*$ ]]; then
    echo "Invalid Distrobox version: $version" >&2
    exit 1
fi

echo "Building Distrobox $version"

### Clone the source
git clone --branch "$version" --depth=1 "${upstream_url}.git" src
mv src/* . && rm -r src

### Basic Packages
sudo apt -qq update
sudo apt -qq -yy install equivs git devscripts lintian --no-install-recommends

### Set the package version
current_version="$(dpkg-parsechangelog --show-field Version)"
if [[ "${current_version%-*}" != "$version" ]]; then
    dch --newversion "$version" --distribution unstable --force-bad-version --maintmaint \
        "New upstream version $version."
fi

### Install Dependencies
mk-build-deps -i --root-cmd sudo -t "apt-get --yes" -r

### Build Deb
debuild --set-envvar=GOMODCACHE="${GOMODCACHE:-$HOME/go/pkg/mod}" -b -uc -us

### Move Deb to current directory because debuild decided
### that it was a GREAT IDEA TO PUT THE FILE ONE LEVEL ABOVE
mv ../*.deb .
