#!/bin/bash

# 1) Setup linux dependencies
sudo apt-get update -y
sudo apt-get install -y less nano htop ncdu nvtop lsof rsync btop jq vim xclip
curl https://getcroc.schollz.com | bash

# 2) Install uv (to /workspace-vast for cluster-wide access)
if [ -d "/workspace-vast/$(whoami)" ]; then
    export UV_INSTALL_DIR="/workspace-vast/$(whoami)/.local/bin"
    mkdir -p "$UV_INSTALL_DIR"
else
    export UV_INSTALL_DIR="$HOME/.local/bin"
fi
curl -LsSf https://astral.sh/uv/install.sh | sh
source $UV_INSTALL_DIR/env
export PATH="$UV_INSTALL_DIR:$PATH"
uv python install 3.11

# 3) Install nvm + node + Claude Code (to /workspace-vast for cluster-wide access)
if [ -d "/workspace-vast/$(whoami)" ]; then
    export NVM_DIR="/workspace-vast/$(whoami)/.nvm"
else
    export NVM_DIR="$HOME/.nvm"
fi
mkdir -p "$NVM_DIR"
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash
\. "$NVM_DIR/nvm.sh"
nvm install 22
node -v
npm -v

npm install -g @anthropic-ai/claude-code

# 4) Setup dotfiles and ZSH
if [ -d "/workspace-vast/$(whoami)" ]; then
    DOTFILES_DIR="/workspace-vast/$(whoami)/dotfiles"
else
    DOTFILES_DIR="$HOME/git/dotfiles"
fi

if [ ! -d "$DOTFILES_DIR" ]; then
    mkdir -p $(dirname "$DOTFILES_DIR")
    git clone https://github.com/obalcells/dotfiles.git "$DOTFILES_DIR"
else
    echo "Dotfiles already exist at $DOTFILES_DIR, skipping clone..."
fi
cd "$DOTFILES_DIR"
./install.sh --zsh --tmux --croc --extensions
./deploy.sh
git remote set-url origin git@github.com:obalcells/dotfiles.git
cd ..

git config pull.rebase true

# 5) Next steps
echo ""
echo "Done! Restart your shell: exec zsh"
echo ""
echo "To setup github auth, run:"
echo "  ./scripts/setup_github.sh \"balcells.oscar@gmail.com\" \"Oscar Balcells Obeso\""
