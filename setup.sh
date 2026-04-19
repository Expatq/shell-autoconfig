#!/usr/bin/env bash
set -euo pipefail

# ─── detect OS ───────────────────────────────────────────────────────────────
if [[ "$OSTYPE" == "darwin"* ]]; then
    OS=mac
elif [[ -f /etc/debian_version ]]; then
    OS=ubuntu
else
    echo "Unsupported OS" >&2
    exit 1
fi

# ─── packages ────────────────────────────────────────────────────────────────
if [[ $OS == ubuntu ]]; then
    sudo apt update
    sudo apt install -y zsh curl git

    curl -Lo /tmp/nvim.appimage https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.appimage
    chmod +x /tmp/nvim.appimage
    sudo mv /tmp/nvim.appimage /usr/local/bin/nvim

    # starship
    curl -sS https://starship.rs/install.sh | sh -s -- --yes

elif [[ $OS == mac ]]; then
    if ! command -v brew &>/dev/null; then
        echo "Homebrew not found, install it first: https://brew.sh" >&2
        exit 1
    fi
    brew install zsh curl git neovim starship
fi

# ─── default shell ───────────────────────────────────────────────────────────
ZSH_PATH="$(which zsh)"
if [[ "$SHELL" != "$ZSH_PATH" ]]; then
    grep -qxF "$ZSH_PATH" /etc/shells || echo "$ZSH_PATH" | sudo tee -a /etc/shells
    chsh -s "$ZSH_PATH"
    echo "Default shell changed to zsh. Restart terminal to apply."
fi

# ─── zinit ───────────────────────────────────────────────────────────────────
if [[ ! -d "$HOME/.local/share/zinit/zinit.git" ]]; then
    bash -c "$(curl -fsSL https://raw.githubusercontent.com/zdharma-continuum/zinit/HEAD/scripts/install.sh)" -- --no-modify-config
fi

# ─── .zshrc ──────────────────────────────────────────────────────────────────
cat > "$HOME/.zshrc" << 'EOF'
# Zinit
export ZINIT_HOME="$HOME/.local/share/zinit/zinit.git"
source $ZINIT_HOME/zinit.zsh

# Starship prompt (init is appended at end of setup.sh)
export STARSHIP_LOG=error

# Autocomplete settings
zstyle ':autocomplete:*' verbose no

# Must load first
zinit light marlonrichert/zsh-autocomplete

# Async plugins
zinit ice wait lucid
zinit light zsh-users/zsh-autosuggestions

zinit ice wait lucid
zinit light zsh-users/zsh-syntax-highlighting

# History
HISTSIZE=2000
SAVEHIST=2000
setopt HIST_IGNORE_ALL_DUPS
setopt SHARE_HISTORY

# Lazy NVM
export NVM_DIR="$HOME/.nvm"

load-nvm() {
  unset -f node npm npx nvm
  source "$NVM_DIR/nvm.sh"
}

for cmd in node npm npx nvm; do
  eval "$cmd() { load-nvm; $cmd \"\$@\" }"
done

# Completion cache
autoload -Uz compinit
compinit -C

# Compile zshrc
if [[ ! -f ~/.zshrc.zwc || ~/.zshrc -nt ~/.zshrc.zwc ]]; then
  zcompile ~/.zshrc
fi
EOF

# ─── starship.toml ───────────────────────────────────────────────────────────
mkdir -p "$HOME/.config"
cat > "$HOME/.config/starship.toml" << 'EOF'
add_newline = false

format = """
$directory\
$git_branch\
$git_status\
$character
"""

[directory]
style = "cyan blue"
truncation_length = 3
truncate_to_repo = true

[git_status]
style = "red"
format = '[$all_status$ahead_behind]($style) '

[character]
success_symbol = "[❯](green)"
error_symbol = "[❯](red)"

[package]
disabled = true

[nodejs]
disabled = true

[aws]
disabled = true

[gcloud]
disabled = true

[battery]
disabled = true

[time]
disabled = true
EOF

printf '\neval "$(starship init zsh)"\n' >> "$HOME/.zshrc"

zsh -c 'source ~/.zshrc'

echo ""
echo "Done. Restart terminal (or run: exec zsh) to apply."
