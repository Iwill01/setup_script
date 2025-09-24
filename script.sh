#!/bin/bash
# =============================================================================
# Script to install Docker and Docker Compose on a fresh Ubuntu instance
# Author: Your Name
# Date: 2025-09-24
# =============================================================================

# Exit immediately if a command exits with a non-zero status
set -e

# Variables
USER_NAME=${SUDO_USER:-$(whoami)}
DOCKER_COMPOSE_VERSION="v2.29.2"   # Update to latest if needed
TMP_DIR=$(mktemp -d)

# Functions for error handling
function error_exit {
    echo "[ERROR] $1" 1>&2
    exit 1
}

function info {
    echo "[INFO] $1"
}

# -----------------------------
# 1. Update & Upgrade System
# -----------------------------
info "Updating and upgrading system packages..."
sudo apt update -y || error_exit "Failed to update package list"
sudo apt upgrade -y || error_exit "Failed to upgrade packages"

# -----------------------------
# 2. Install prerequisites
# -----------------------------
info "Installing prerequisites (ca-certificates, curl, gnupg, lsb-release)..."
sudo apt install -y ca-certificates curl gnupg lsb-release || error_exit "Failed to install prerequisites"

# -----------------------------
# 3. Install Docker
# -----------------------------
info "Setting up Docker repository..."
sudo mkdir -p /etc/apt/keyrings || error_exit "Failed to create keyrings directory"
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg || error_exit "Failed to add Docker GPG key"
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | \
    sudo tee /etc/apt/sources.list.d/docker.list > /dev/null || error_exit "Failed to add Docker repo"

info "Installing Docker Engine..."
sudo apt update -y || error_exit "Failed to update package list after adding Docker repo"
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin || error_exit "Failed to install Docker"

# -----------------------------
# 4. Add user to Docker group
# -----------------------------
info "Adding user '$USER_NAME' to Docker group..."
sudo usermod -aG docker "$USER_NAME" || error_exit "Failed to add user to Docker group"

info "Refreshing group membership..."
newgrp docker <<EONG
echo "[INFO] User group refreshed"
EONG

# -----------------------------
# 5. Install Docker Compose (standalone binary)
# -----------------------------
info "Installing Docker Compose $DOCKER_COMPOSE_VERSION..."
sudo curl -SL "https://github.com/docker/compose/releases/download/${DOCKER_COMPOSE_VERSION}/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose || error_exit "Failed to download Docker Compose"
sudo chmod +x /usr/local/bin/docker-compose || error_exit "Failed to make Docker Compose executable"

# -----------------------------
# 6. Test Docker Installation
# -----------------------------
info "Testing Docker installation..."
if docker run --rm hello-world >/dev/null 2>&1; then
    echo "=========================================="
    echo "[SUCCESS] Docker is installed and working!"
    docker --version
    docker-compose --version
    echo "You can now use Docker as user '$USER_NAME'."
    echo "=========================================="
else
    error_exit "Docker test failed. Check installation logs."
fi

# -----------------------------
# 7. Cleanup
# -----------------------------
info "Cleaning up temporary files..."
rm -rf "$TMP_DIR"

exit 0
