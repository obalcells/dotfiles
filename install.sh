#!/bin/bash
set -euo pipefail
USAGE=$(cat <<-END
    Usage: ./install.sh [OPTION]
    Install dotfile dependencies on mac or linux

    OPTIONS:
        --tmux       install tmux
        --zsh        install zsh
        --croc       install croc (file transfer tool)
        --extensions install VSCode/Cursor extensions

    If OPTIONS are passed they will be installed
    with apt if on linux or brew if on OSX
END
)

zsh=false
tmux=false
croc=false
extensions=false
force=false
while (( "$#" )); do
    case "$1" in
        -h|--help)
            echo "$USAGE" && exit 1 ;;
        --zsh)
            zsh=true && shift ;;
        --tmux)
            tmux=true && shift ;;
        --croc)
            croc=true && shift ;;
        --extensions)
            extensions=true && shift ;;
        --force)
            force=true && shift ;;
        --) # end argument parsing
            shift && break ;;
        -*|--*=) # unsupported flags
            echo "Error: Unsupported flag $1" >&2 && exit 1 ;;
    esac
done

operating_system="$(uname -s)"
case "${operating_system}" in
    Linux*)     machine=Linux;;
    Darwin*)    machine=Mac;;
    *)          machine="UNKNOWN:${operating_system}"
esac

# Installing on linux with apt
if [ $machine == "Linux" ]; then
    DOT_DIR=$(dirname $(realpath $0))
    [ $zsh == true ] && sudo apt-get install -y zsh
    [ $tmux == true ] && sudo apt-get install -y tmux 

# Installing on mac with homebrew
elif [ $machine == "Mac" ]; then
    brew install coreutils  # Mac won't have realpath before coreutils installed
    DOT_DIR=$(dirname $(realpath $0))
    [ $zsh == true ] && brew install zsh
    [ $tmux == true ] && brew install tmux
fi

# Setting up oh my zsh and oh my zsh plugins
# Use /workspace-vast for cluster-wide access if it exists
if [ -d "/workspace-vast/$(whoami)" ]; then
    ZSH=/workspace-vast/$(whoami)/.oh-my-zsh
else
    ZSH=~/.oh-my-zsh
fi
ZSH_CUSTOM=$ZSH/custom
if [ -d $ZSH ] && [ "$force" = "false" ]; then
    echo "Skipping download of oh-my-zsh and related plugins, pass --force to force redeownload"
else
    echo " --------- INSTALLING DEPENDENCIES ⏳ ----------- "
    rm -rf $ZSH
    # Pass ZSH variable to installer so it installs to the correct location
    ZSH=$ZSH sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended

    git clone https://github.com/romkatv/powerlevel10k.git \
        ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/themes/powerlevel10k

    git clone https://github.com/zsh-users/zsh-syntax-highlighting.git \
        ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting 

    git clone https://github.com/zsh-users/zsh-autosuggestions \
        ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-autosuggestions 

    git clone https://github.com/zsh-users/zsh-completions \
        ${ZSH_CUSTOM:=~/.oh-my-zsh/custom}/plugins/zsh-completions 

    git clone https://github.com/zsh-users/zsh-history-substring-search \
        ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-history-substring-search 
    
    echo " --------- INSTALLED SUCCESSFULLY ✅ ----------- "
    echo " --------- NOW RUN ./deploy.sh [OPTION] -------- "
fi

# Install croc (file transfer tool)
[ $croc == true ] && curl https://getcroc.schollz.com | bash

# Install VSCode/Cursor extensions if an editor is available
setup_vscode_extensions() {
    echo "Setting up VSCode/Cursor extensions..."

    vscode_path=""
    cursor_path=""

    # Check both old (cli/servers/) and new (bin/) layout
    if ls ~/.vscode-server/cli/servers/*/server/bin/remote-cli/code 2>/dev/null 1>&2; then
        vscode_path=$(ls -td ~/.vscode-server/cli/servers/*/server/bin/remote-cli/code 2>/dev/null | head -1 || true)
    elif ls ~/.vscode-server/bin/*/*/bin/remote-cli/code 2>/dev/null 1>&2; then
        vscode_path=$(ls -td ~/.vscode-server/bin/*/*/bin/remote-cli/code 2>/dev/null | head -1 || true)
    fi

    if ls ~/.cursor-server/cli/servers/*/server/bin/remote-cli/cursor 2>/dev/null 1>&2; then
        cursor_path=$(ls -td ~/.cursor-server/cli/servers/*/server/bin/remote-cli/cursor 2>/dev/null | head -1 || true)
    elif ls ~/.cursor-server/bin/*/*/bin/remote-cli/cursor 2>/dev/null 1>&2; then
        cursor_path=$(ls -td ~/.cursor-server/bin/*/*/bin/remote-cli/cursor 2>/dev/null | head -1 || true)
    fi

    if [ -n "$cursor_path" ]; then
        echo "Found Cursor installation, using Cursor..."
        editor="$cursor_path"
        editor_name="cursor"
    elif [ -n "$vscode_path" ]; then
        echo "Found VSCode installation, using VSCode..."
        editor="$vscode_path"
        editor_name="code"
    else
        echo "Neither VSCode nor Cursor found, skipping extension installation"
        return
    fi

    # Install recommended extensions from .vscode/extensions.json if present
    local dot_dir
    dot_dir=$(dirname "$(realpath "$0")")
    if [ -f "$dot_dir/config/extensions.json" ]; then
        jq -r '.recommendations[]' "$dot_dir/config/extensions.json" | while read extension; do
            echo "Installing extension: $extension"
            "$editor" --install-extension "$extension" || echo "Failed to install $extension, continuing..."
        done
        echo "Extensions installed successfully!"
    else
        echo "No config/extensions.json found, skipping extension installation"
    fi
}
[ $extensions == true ] && setup_vscode_extensions

