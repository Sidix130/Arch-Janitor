#!/usr/bin/env bash
# ==============================================================================
# BOOTSTRAP: tests/bootstrap.sh
# DESCRIPTION: Installation locale de Bats-core et de ses bibliothèques.
# ==============================================================================

set -euo pipefail

LIB_DIR="tests/libs"
mkdir -p "${LIB_DIR}"

install_lib() {
    local name=$1
    local url=$2
    local target="${LIB_DIR}/${name}"

    if [[ ! -d "${target}" ]]; then
        echo "📦 Installation de ${name}..."
        git clone --depth 1 "${url}" "${target}"
    else
        echo "✅ ${name} est déjà installé."
    fi
}

# Bibliothèques Bats-core
install_lib "bats-core" "https://github.com/bats-core/bats-core.git"
install_lib "bats-support" "https://github.com/bats-core/bats-support.git"
install_lib "bats-assert" "https://github.com/bats-core/bats-assert.git"
install_lib "bats-file" "https://github.com/bats-core/bats-file.git"

echo "🚀 Environnement de test prêt !"
