#!/bin/bash
set -e

OS="$(uname -s)"
ARCH="$(uname -m)"

echo "Detectado: $OS ($ARCH)"

# --------------------------------------------------
# macOS (Homebrew)
# --------------------------------------------------
install_macos() {
  if ! command -v brew &> /dev/null; then
    echo "Homebrew não encontrado. Instalando..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  fi

  # AWS CLI v2
  if ! command -v aws &> /dev/null; then
    echo "Instalando AWS CLI..."
    brew install awscli
  else
    echo "AWS CLI já instalado: $(aws --version)"
  fi

  # kubectl
  if ! command -v kubectl &> /dev/null; then
    echo "Instalando kubectl..."
    brew install kubectl
  else
    echo "kubectl já instalado: $(kubectl version --client --short 2>/dev/null || kubectl version --client)"
  fi
}

# --------------------------------------------------
# Linux (Binários oficiais)
# --------------------------------------------------
install_linux() {
  local KUBECTL_ARCH="amd64"
  local AWS_ARCH="x86_64"

  if [[ "$ARCH" == "aarch64" || "$ARCH" == "arm64" ]]; then
    KUBECTL_ARCH="arm64"
    AWS_ARCH="aarch64"
  fi

  # AWS CLI v2
  if ! command -v aws &> /dev/null; then
    echo "Instalando AWS CLI v2..."
    curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-${AWS_ARCH}.zip" -o "/tmp/awscliv2.zip"
    unzip -q /tmp/awscliv2.zip -d /tmp
    sudo /tmp/aws/install
    rm -rf /tmp/aws /tmp/awscliv2.zip
  else
    echo "AWS CLI já instalado: $(aws --version)"
  fi

  # kubectl
  if ! command -v kubectl &> /dev/null; then
    echo "Instalando kubectl..."
    local VERSION
    VERSION="$(curl -L -s https://dl.k8s.io/release/stable.txt)"
    curl -fsSLO "https://dl.k8s.io/release/${VERSION}/bin/linux/${KUBECTL_ARCH}/kubectl"
    chmod +x kubectl
    sudo mv kubectl /usr/local/bin/kubectl
  else
    echo "kubectl já instalado: $(kubectl version --client)"
  fi
}

# --------------------------------------------------
# Execução
# --------------------------------------------------
case "$OS" in
  Darwin)
    install_macos
    ;;
  Linux)
    install_linux
    ;;
  *)
    echo "Sistema operacional não suportado: $OS"
    exit 1
    ;;
esac

echo "Instalação concluída!"