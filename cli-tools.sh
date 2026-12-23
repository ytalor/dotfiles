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

  # Carrega o brew no PATH desta execução (Apple Silicon / Intel)
  local BREW_PREFIX=""
  if [[ -x /opt/homebrew/bin/brew ]]; then
    BREW_PREFIX="/opt/homebrew"
  elif [[ -x /usr/local/bin/brew ]]; then
    BREW_PREFIX="/usr/local"
  fi

  if [[ -n "$BREW_PREFIX" ]]; then
    eval "$("$BREW_PREFIX/bin/brew" shellenv bash)"

    # Deixa o brew padrão no zsh (próximos terminais), sem duplicar
    local ZPROFILE_LINE="eval \"\$($BREW_PREFIX/bin/brew shellenv zsh)\""
    touch "$HOME/.zprofile"
    if ! grep -Fxq "$ZPROFILE_LINE" "$HOME/.zprofile"; then
      echo >> "$HOME/.zprofile"
      echo "$ZPROFILE_LINE" >> "$HOME/.zprofile"
    fi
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

  # kubectx (inclui kubens)
  if ! command -v kubectx &> /dev/null; then
    echo "Instalando kubectx..."
    brew install kubectx
  else
    echo "kubectx já instalado: $(kubectx --version 2>/dev/null || kubectx -h 2>&1 | head -n 1)"
  fi

  # Binários CLI via Homebrew
  for formula in k9s terragrunt helm argocd gh jq; do
    if ! command -v "$formula" &> /dev/null; then
      echo "Instalando $formula..."
      brew install "$formula"
    else
      echo "$formula já instalado: $(brew list --versions "$formula" 2>/dev/null || command -v "$formula")"
    fi
  done

  # Terraform (HashiCorp tap)
  if ! command -v terraform &> /dev/null; then
    echo "Instalando terraform..."
    brew tap hashicorp/tap
    brew install hashicorp/tap/terraform
  else
    echo "terraform já instalado: $(terraform version | head -n 1)"
  fi

  # AWS Session Manager Plugin (cask)
  if ! command -v session-manager-plugin &> /dev/null; then
    echo "Instalando session-manager-plugin..."
    brew install --cask session-manager-plugin
  else
    echo "session-manager-plugin já instalado: $(session-manager-plugin --version)"
  fi

  # Plugins zsh
  for formula in zsh-autocomplete zsh-autosuggestions zsh-syntax-highlighting; do
    if ! brew list --versions "$formula" &> /dev/null; then
      echo "Instalando $formula..."
      brew install "$formula"
    else
      echo "$formula já instalado: $(brew list --versions "$formula")"
    fi
  done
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