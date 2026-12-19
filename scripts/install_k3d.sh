#!/bin/bash
# installs k3d and kubectl in a directory that the job owns, so that a hosted runner or a container needs neither root access nor sudo.
# Reads RUNNER_TEMP, GITHUB_PATH, and RUNNER_ARCH, which the runner gives as X64 or ARM64.

set -euo pipefail

k3d_version="v5.9.0"          # https://github.com/k3d-io/k3d/releases
kubectl_version="v1.37.3"     # https://dl.k8s.io/release/stable.txt, within one minor version of the cluster

case "$RUNNER_ARCH" in
  X64)
    arch=amd64
    k3d_sha256="06d8f25bc3a971c4eb29e0ff08429b180402db0f4dec838c9eac427e296800a0"
    kubectl_sha256="9a1b55af2795b25dd288dbef62387db9b5530087ab918d28c6ad067f2e3cb07c"
    ;;
  ARM64)
    arch=arm64
    k3d_sha256="03cde5cf23e6e8e67de5a039ecf26e5b85aca82fba3e5d13dadf904cd218a250"
    kubectl_sha256="da160b41491cc5c5e575d78bb665810fb900f70fad666d834094b24ec56d304f"
    ;;
  *)
    echo "::error::Unsupported architecture: ${RUNNER_ARCH}"
    exit 1
    ;;
esac

download_dir="$(mktemp -d)"
trap 'rm -rf "$download_dir"' EXIT

install_binary() {
  local name="$1" url="$2" sha256="$3"
  curl -fsSL --retry 3 --retry-all-errors -o "${download_dir}/${name}" "$url"
  if ! echo "${sha256}  ${download_dir}/${name}" | sha256sum --check --status; then
    echo "::error::Checksum verification failed for ${name}"
    exit 1
  fi
  install -m 0755 "${download_dir}/${name}" "${RUNNER_TEMP}/bin/${name}"
}

mkdir -p "${RUNNER_TEMP}/bin"
install_binary k3d "https://github.com/k3d-io/k3d/releases/download/${k3d_version}/k3d-linux-${arch}" "$k3d_sha256"
install_binary kubectl "https://dl.k8s.io/release/${kubectl_version}/bin/linux/${arch}/kubectl" "$kubectl_sha256"
echo "${RUNNER_TEMP}/bin" >> "$GITHUB_PATH"
"${RUNNER_TEMP}/bin/k3d" version
"${RUNNER_TEMP}/bin/kubectl" version --client
