# Homebrew, for non-login shells too (ssh commands, T3 device hosts).
[ -d /opt/homebrew/bin ] && export PATH="/opt/homebrew/bin:/opt/homebrew/sbin:$PATH"
# OrbStack's docker CLI, likewise.
[ -d "$HOME/.orbstack/bin" ] && export PATH="$PATH:$HOME/.orbstack/bin"

# uv
export PATH="$HOME/.local/bin:$PATH"
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

# Vite+ bin (https://viteplus.dev)
[ -f "$HOME/.vite-plus/env" ] && . "$HOME/.vite-plus/env"
