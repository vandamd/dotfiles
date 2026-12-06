ZIM_HOME=~/.zim
source ${ZIM_HOME}/init.zsh
[[ -f ~/.secrets ]] && source ~/.secrets

alias d="cd ~/Developer"
alias dink='/Users/vandam/Developer/ink/scripts/ink'
alias dev='proj ~/Developer true'
alias c='proj ~/Developer rex'
alias y="cd ~/Year\ 5"
alias o="open ."
alias uni='proj ~/Year\ 5'
alias v="nvim"
alias vim="nvim"
alias q="nvim ~/quicknote.md"
alias zshconfig="nvim ~/.zshrc"
alias vimconfig="cd ~/.config/nvim/ && nvim ."
alias gconfig="nvim /Users/vandam/Library/Application\ Support/com.mitchellh.ghostty/config"
alias gst='git status'
alias gaa='git add .'
alias cl='function _cl() { git clone "$1" ~/Developer/$(basename "$1" .git); }; _cl'
alias cc="claude --dangerously-skip-permissions"
alias bi='brew install --cask'
alias act='source .venv/bin/activate'
alias build='bun run sync-version && bunx expo run:android'
alias sc="yt-dlp --extract-audio --audio-format mp3 --audio-quality 0 --embed-metadata --embed-thumbnail --convert-thumbnail jpg --output '~/Music/Tunes/%(title)s.%(ext)s'"
alias dj="yt-dlp --extract-audio --audio-format mp3 --audio-quality 0 --embed-metadata --embed-thumbnail --convert-thumbnail jpg --output '~/Music/DJ/%(title)s.%(ext)s'"
alias yt="yt-dlp --format mp4 --embed-metadata --embed-thumbnail --convert-thumbnail jpg --output '~/Videos/%(title)s.%(ext)s'"
alias confetti='open raycast://extensions/raycast/raycast/confetti'
alias cr='~/Developer/crossword/crossword'
alias bw-unlock='export BW_SESSION="$(bw unlock --raw)"'

ts() {
  local selected=$(tmux list-sessions -F "#{session_name}" 2>/dev/null | fzf \
    --preview-window=right,50%,border-left,noinfo \
    --preview "tmux list-windows -t {} -F '#{window_index}: #{window_name} (#{pane_current_command})' 2>/dev/null" \
    --header="Select session (or type new name)" \
    --print-query \
    --bind "enter:accept-or-print-query" | tail -1)
  [[ -n "$selected" ]] && tmux attach -t "$selected" 2>/dev/null || tmux new -s "$selected"
}

_rex_cli() {
  local rex_cli="${commands[rex]:-/Applications/Rex Beta.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex}"
  if [[ ! -x "$rex_cli" ]]; then
    print -u2 'Rex CLI not found; open a terminal in Rex and try again.'
    return 1
  fi
  print -r -- "$rex_cli"
}

# Print the session ID of the session holding this terminal if it is still an
# untouched Rex default: a generated name, one default window, one shell pane.
_rex_fresh_session() {
  local rex_cli="$1" current current_label
  [[ -n "$REX_BLOCK" ]] || return 1
  # Rex no longer exports REX_SESSION; resolve the session from this block.
  current=$("$rex_cli" session inspect "$REX_BLOCK" --json 2>/dev/null) || return 1
  current_label=$(print -r -- "$current" | jq -r '.label') || return 1

  # Rex's generated session names use these adjectives and places.
  local -a default_adjectives=(
    amber arid bold brave calm cosmic crisp dawn drifting dusty eager electric
    fading floral gentle hidden humming icy lively lunar misty morning polished
    quiet restless rolling shy silent solar sparkling still sunlit tidal twilight
    wandering wispy
  )
  local -a default_places=(
    atoll basin bay brook canyon cedar cliff cove dune ember fjord forest glade
    harbour hollow lagoon meadow mesa moor orchard pine prairie reef ridge river
    shoal sierra spire steppe summit thicket tundra valley willow alcove bluff
    creek delta grotto isle marsh narrows oasis quarry savanna strait terrace vale
  )
  local default_name="^(${(j:|:)default_adjectives})-(${(j:|:)default_places})$"
  [[ "$current_label" =~ "$default_name" ]] || return 1

  print -r -- "$current" | jq -er --arg block "$REX_BLOCK" '
    select(
      (.windows | length) == 1 and
      .windows[0].label == ("Window " + .windows[0].window_id[-8:]) and
      (.windows[0].layers | length) == 1 and
      (.windows[0].layers[0].blocks | length) == 1 and
      .windows[0].layers[0].blocks[0].block_id == $block and
      .windows[0].layers[0].blocks[0].flavor == "com.superlogical.terminal.shell"
    ) | .session_id
  ' 2>/dev/null
}

# Print the ID of the session labelled $2 on the server in $1 ("" for local).
_rex_session_named() {
  local rex_cli="$1" name="$2" server="$3"
  local -a target=(); [[ -n "$server" ]] && target=(-S "$server")
  "$rex_cli" "${target[@]}" ls --json | jq -r --arg name "$name" '
    .sessions | map(select(.label == $name)) |
    if length > 1 then error("Multiple Rex sessions are named \($name)")
    else .[0].session_id // empty end
  '
}

_rex_project() {
  local project_dir="$1"
  local session_name="${project_dir:t}"
  local rex_cli session_id fresh_id created
  rex_cli=$(_rex_cli) || return

  session_id=$(_rex_session_named "$rex_cli" "$session_name") || return

  if [[ -z "$session_id" ]] && fresh_id=$(_rex_fresh_session "$rex_cli"); then
    cd -- "$project_dir" || return
    "$rex_cli" session rename "$fresh_id" "$session_name"
    return
  fi

  if [[ -z "$session_id" ]]; then
    created=$("$rex_cli" new "$session_name" --cwd "$project_dir" --window Terminal --json) || return
    session_id=$(print -r -- "$created" | jq -er '.session_id') || return
  fi

  "$rex_cli" do session.select "session_id=$session_id"
}

# p: pick a repo in ~/Developer on a remote Rex host (default polar) and open
# a session for it there. A fresh default session here is closed afterwards,
# the same way c replaces it.
p() {
  emulate -L zsh
  setopt no_monitor no_notify
  local host="${1:-polar}"
  local rex_cli selected session_id created client_id fresh_id remote_dev bg
  local fetch="$HOME/.config/zsh/p-fetch"
  local cache="${XDG_CACHE_HOME:-$HOME/.cache}/p/$host"
  rex_cli=$(_rex_cli) || return
  mkdir -p "${cache:h}"

  # While fzf is open, look up the host's sessions and which of its clients is
  # this Mac's Rex app, so nothing is left to fetch after the pick.
  {
    "$rex_cli" -S "$host" ls --json >| "$cache.sessions" 2>/dev/null
    local label=$("$rex_cli" client ls --json | jq -r '[.clients[] | select(.info.kind == "app")][0].info.label // empty')
    "$rex_cli" -S "$host" client ls --json | jq -r --arg label "$label" '
      [.clients[] | select(.info.kind == "app" and .info.label == $label)][0].client_id // empty' >| "$cache.client"
  } &
  bg=$!

  # Show the cached list at once; replace it when the fresh listing arrives.
  local cached="$cache.list"; [[ -r "$cached" ]] || cached=/dev/null
  selected=$(fzf < "$cached" \
    --prompt "$host> " \
    --bind "start:reload-sync:zsh -f '$fetch' list '$host'" \
    --preview-window=right,50%,border-left,noinfo \
    --preview "zsh -f '$fetch' preview '$host' {}")
  [[ -n "$selected" ]] || { wait $bg; return; }
  wait $bg

  session_id=$(jq -r --arg name "$selected" '
    [.sessions[] | select(.label == $name)][0].session_id // empty' "$cache.sessions" 2>/dev/null)
  if [[ -z "$session_id" ]]; then
    remote_dev=$(<"$cache.path")
    created=$("$rex_cli" -S "$host" new "$selected" --cwd "$remote_dev/$selected" --window Terminal --json) || return
    session_id=$(print -r -- "$created" | jq -er '.session_id') || return
  fi

  client_id=$(<"$cache.client")
  if [[ -z "$client_id" ]]; then
    print -u2 "p: opened $selected on $host, but this Mac's Rex app isn't connected to $host to show it."
    return 1
  fi

  fresh_id=$(_rex_fresh_session "$rex_cli")
  "$rex_cli" -S "$host" -C "$client_id" do session.select "session_id=$session_id" || return
  if [[ -r "$cache.picker" ]]; then
    "$rex_cli" -S "$host" kill "$(<"$cache.picker")" >/dev/null 2>&1
    command rm -f "$cache.picker" "$cache.block"
  fi
  [[ -n "$fresh_id" ]] && "$rex_cli" kill "$fresh_id"
}

proj() {
  local base_dir="${1:-$HOME/Developer}"
  local action="${2:-cd}"
  local selected
  selected=$(printf '%s\n' "$base_dir"/*(N/:t) | fzf \
    --preview-window=right,50%,border-left,noinfo \
    --preview "bash -c '
      dir=\"$base_dir/\$1\"

      # Git info
      if [ -d \"\$dir/.git\" ]; then
        branch=\$(git -C \"\$dir\" branch --show-current 2>/dev/null)
        echo \"Branch: \${branch:-detached}\"
        git -C \"\$dir\" log -1 --format=\"Latest Commit: %s, %ar\" 2>/dev/null
        mod=\$(git -C \"\$dir\" diff --numstat 2>/dev/null | wc -l | tr -d \" \")
        unt=\$(git -C \"\$dir\" ls-files --others --exclude-standard 2>/dev/null | wc -l | tr -d \" \")
        echo \"Modified: \$mod | Untracked: \$unt\"
        remote=\$(git -C \"\$dir\" remote get-url origin 2>/dev/null | sed \"s/git@github.com:/https:\/\/github.com\//\" | sed \"s/\.git\$//\")
        [ -n \"\$remote\" ] && echo \"Remote: \$remote\"
        tag=\$(git -C \"\$dir\" describe --tags --abbrev=0 2>/dev/null)
        [ -n \"\$tag\" ] && echo \"Latest Tag: \$tag\"
        size=\$(du -sh \"\$dir\" 2>/dev/null | cut -f1)
        echo \"Size: \$size\"
        echo \"\"
      fi

      # Tree view
      if command -v tree &>/dev/null; then
        tree -C -L 2 --dirsfirst --filelimit 15 \"\$dir\" 2>/dev/null | sed \"1s|\$HOME|~|\" | head -20
      else
        ls -1 \"\$dir\" | head -15
      fi

      # README with syntax highlighting
      readme=\"\$(find \"\$dir\" -maxdepth 1 -iname \"readme.md\" | head -1)\"
      if [ -n \"\$readme\" ] && [ -s \"\$readme\" ]; then
        echo \"\"
        if command -v bat &>/dev/null; then
          bat --color=always --style=plain \"\$readme\" 2>/dev/null
        else
          cat \"\$readme\"
        fi
      fi
    ' _ {}") || return
  [[ -n "$selected" ]] || return

  if [[ "$action" == rex ]]; then
    _rex_project "$base_dir/$selected"
  else
    cd "$base_dir/$selected" || return
    if [[ "$action" == true ]]; then
      nvim .
    fi
  fi
}

apk() {
  local name=$(node -p "require('./app.json').expo.name.toLowerCase()")
  local version=$(node -p "require('./app.json').expo.version")
  bun run sync-version && \
  eas build -p android --profile production --local --output ~/Downloads/${name}_v${version}.apk
}

stty -ixon
bindkey -s '^S' 'ts\n'
source <(fzf --zsh)

[ -s "/Users/vandam/.bun/_bun" ] && source "/Users/vandam/.bun/_bun"
export EDITOR=nvim
export BUN_INSTALL="$HOME/.bun"
export JAVA_HOME=/Library/Java/JavaVirtualMachines/zulu-17.jdk/Contents/Home
export ANDROID_HOME=$HOME/Library/Android/sdk
export ANDROID_NDK_HOME="/opt/homebrew/share/android-ndk"
export PATH="$BUN_INSTALL/bin:$PATH"
export PATH="$PATH:$ANDROID_HOME/emulator"
export PATH="$PATH:$ANDROID_HOME/platform-tools"

# adb uses the MacBook's adb server (its plugged-in devices) whenever the
# MacBook's `adb-polar` tunnel ends here, checked at every prompt. Only polar
# ever has it; elsewhere the check fails instantly. `adb-local` runs adb against
# this machine's own server: emulators and anything plugged into polar.
zmodload zsh/net/tcp; autoload -Uz add-zsh-hook
_adb_macbook() {
  if ztcp 127.0.0.1 15037 2>/dev/null; then
    ztcp -c $REPLY; export ANDROID_ADB_SERVER_PORT=15037
  elif [[ $ANDROID_ADB_SERVER_PORT == 15037 ]]; then
    unset ANDROID_ADB_SERVER_PORT
  fi
}
add-zsh-hook precmd _adb_macbook
adb-local() { ANDROID_ADB_SERVER_PORT=5037 adb "$@" }
export PATH="$PATH:/Users/vandam/.lmstudio/bin"
export PATH="/Applications/Blender.app/Contents/MacOS:$PATH"
export PATH="/usr/local/texlive/2026basic/bin/universal-darwin:$PATH"

autoload -Uz add-zsh-hook
add-zsh-hook -d precmd git-info
add-zsh-hook -d precmd duration-info-precmd
add-zsh-hook -d preexec duration-info-preexec
# Per-machine prompt symbol. Starship has no includes, so build a copy of the
# shared config with this machine's symbol in place of ❯.
typeset -A prompt_symbols=(polar 'λ')
if [[ -n ${prompt_symbols[${HOST%%.*}]} ]]; then
  _starship_host="${XDG_CACHE_HOME:-$HOME/.cache}/starship/${HOST%%.*}.toml"
  mkdir -p ${_starship_host:h}
  sed "s/❯/${prompt_symbols[${HOST%%.*}]}/" ~/.config/starship.toml >| $_starship_host
  export STARSHIP_CONFIG=$_starship_host
  unset _starship_host
fi
eval "$(starship init zsh)"

setopt EXTENDED_HISTORY

_clear_screen_and_refresh_prompt() {
  print -rn -- $'\e[3J'
  zle reset-prompt
  zle .clear-screen
}
zle -N _clear_screen_and_refresh_prompt
bindkey -M emacs '^L' _clear_screen_and_refresh_prompt
bindkey -M viins '^L' _clear_screen_and_refresh_prompt
bindkey -M vicmd '^L' _clear_screen_and_refresh_prompt

zing() {
  local binary="/Users/vandam/Developer/zing/zig-out/bin/zing"

  if [[ ! -x "$binary" ]]; then
    print -u2 "zing: no built app found at $binary"
    return 1
  fi

  pkill -x zing >/dev/null 2>&1 || true
  "$binary" >| /dev/null 2>&1 &!
}

# Vite+ bin (https://viteplus.dev)
[ -f "$HOME/.vite-plus/env" ] && . "$HOME/.vite-plus/env"
export PATH=$PATH:$HOME/.maestro/bin
