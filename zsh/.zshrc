# ~/.local/bin: this repo's commands (theme, screenshot, osd-*, ...), linked there by install.sh
export PATH=$HOME/.local/bin:$PATH
# Docker API clients that skip the docker command (testcontainers, the devcontainer CLI, SDKs) talk
# to rootless podman's socket (podman/setup.sh enables it). Owned by podman/, set here rather than in
# mango's env.conf: every such client starts from a shell, and zsh expands the per-user runtime dir.
# An explicit DOCKER_HOST wins.
export DOCKER_HOST=${DOCKER_HOST:-unix://$XDG_RUNTIME_DIR/podman/podman.sock}

# Path to your Oh My Zsh installation.
# oh-my-zsh from the oh-my-zsh-git package (zsh/packages); it updates with the package, not itself,
# and keeps its cache in ~/.cache (the install dir isn't writable)
export ZSH=/usr/share/oh-my-zsh
ZSH_CACHE_DIR=$HOME/.cache/oh-my-zsh
[[ -d $ZSH_CACHE_DIR ]] || mkdir -p "$ZSH_CACHE_DIR"
zstyle ':omz:update' mode disabled

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time Oh My Zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
# cdimascio's lambda (zsh/pkg/zsh-theme-cdimascio-lambda): λ green after success, red after a
# failure, then the directory and the git branch; recolored after oh-my-zsh loads (below)
ZSH_THEME="cdimascio-lambda"

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
ZSH_THEME_RANDOM_CANDIDATES=("random")

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
#HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
# zstyle ':omz:update' mode reminder  # just remind me to update when it's time

# Uncomment the following line to change the frequency the auto-updater is run (in days).
# zstyle ':omz:update' frequency 13

# Uncomment the following line to set how old an update must be before it's applied, manually or via the auto-updater (in days).
# zstyle ':omz:update' cooldown 10

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
HIST_STAMPS="mm/dd/yyyy"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(git mise node podman rust lighthouse golang)

source $ZSH/oh-my-zsh.sh

# the lambda prompt in the palette's roles, from ~/.config/theme/colors.sh: λ success, error after a
# failed command (both bold); the directory fg_bright; git:( ) fg_text, the branch link, a dirty ✗
# error. ANSI slots were picked for Colibri and fell under 3:1 on light palettes; these roles pass
# 4.5:1 (text) and 3:1 (λ, ✗) on every palette's terminal background. `theme set` rewrites
# colors.sh, so an open shell re-reads it at its next prompt. Pi's footer
# (pi/.pi/agent/extensions/lambda-footer) uses the same roles. Without colors.sh (before the first
# `theme set`) the cdimascio-lambda theme's own colors stay.
zmodload -F zsh/stat b:zstat
_theme_prompt() {
	local f=~/.config/theme/colors.sh
	local -a mtime
	zstat -A mtime +mtime -- $f 2>/dev/null || return
	[[ $mtime[1] == $_theme_prompt_mtime ]] && return
	typeset -g _theme_prompt_mtime=$mtime[1]
	source $f
	PROMPT="%(?:%B%F{$THEME_SUCCESS}λ%f%b :%B%F{$THEME_ERROR}λ%f%b ) %F{$THEME_FG_BRIGHT}%c%f \$(git_prompt_info)"
	ZSH_THEME_GIT_PROMPT_PREFIX="%F{$THEME_FG_TEXT}git:(%F{$THEME_LINK}"
	ZSH_THEME_GIT_PROMPT_SUFFIX="%f "
	ZSH_THEME_GIT_PROMPT_DIRTY="%F{$THEME_FG_TEXT}) %F{$THEME_ERROR}✗"
	ZSH_THEME_GIT_PROMPT_CLEAN="%F{$THEME_FG_TEXT})"
}
# first: oh-my-zsh's async git prompt forks from its own precmd hook with the colors it has then
precmd_functions=(_theme_prompt $precmd_functions)

# the tools from zsh/packages. fzf-tab turns the completion menu into fzf, so it loads after compinit
# (oh-my-zsh runs it) and before plugins that wrap the line editor's widgets; syntax highlighting
# wraps them all, so it loads last. eza, bat and fd are plain commands.
# fzf (ctrl+r, ctrl+t, alt+c and fzf-tab's menu) in the terminal's 16 ANSI colors, which theme
# renders into Ghostty from the palette; fzf's own default is a fixed 256-color scheme, and
# fzf-tab ignores FZF_DEFAULT_OPTS unless told
export FZF_DEFAULT_OPTS='--color=16'
zstyle ':fzf-tab:*' use-fzf-default-opts yes
source /usr/share/zsh/plugins/fzf-tab/fzf-tab.plugin.zsh
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/fzf/key-bindings.zsh # ctrl+r history, ctrl+t files, alt+c directories
eval "$(zoxide init zsh)"              # z NAME jumps to a directory you use often
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# User configuration

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
 if [[ -n $SSH_CONNECTION ]]; then
   export EDITOR='vim'
 else
   export EDITOR='helix'
 fi

# Compilation flags
export ARCHFLAGS="-arch $(uname -m)"

# Set personal aliases, overriding those provided by Oh My Zsh libs,
# plugins, and themes. Aliases can be placed here, though Oh My Zsh
# users are encouraged to define aliases within a top-level file in
# the $ZSH_CUSTOM folder, with .zsh extension. Examples:
# - $ZSH_CUSTOM/aliases.zsh
# - $ZSH_CUSTOM/macos.zsh
# For a full list of active aliases, run `alias`.
#
# Example aliases
alias zc="helix ~/.zshrc"
# the modern tools under the old names; these replace oh-my-zsh's ls and grep aliases. A script or
# `command grep` still gets the original.
alias ls='eza --icons=auto'
alias cat='bat'
alias find='fd'
alias grep='rg'
# alias ohmyzsh="mate ~/.oh-my-zsh"
# secrets (API keys) live in ~/.config/zsh/private.zsh: untracked, mode 600; this file is public
[[ -r ~/.config/zsh/private.zsh ]] && source ~/.config/zsh/private.zsh


# Wrap the mise function instead of aliasing `mise`: `mise activate zsh` defines `mise() { ... }`
# without `function`, so an alias expands during `eval` and fails on `source ~/.zshrc`.
if (( $+functions[mise] )) && [[ $functions[mise] != *_mise_orig* ]]; then
	functions[_mise_orig]=$functions[mise]
	function mise { MISE_VERBOSE=${MISE_VERBOSE:-1} _mise_orig "$@"; }
fi

# stepcode
case ":$PATH:" in
  *":$HOME/.stepcode/bin:"*) ;;
  *) export PATH="$HOME/.stepcode/bin:$PATH" ;;
esac
case ":$PATH:" in
  *":$HOME/.stepcode/agent/bin:"*) ;;
  *) export PATH="$HOME/.stepcode/agent/bin:$PATH" ;;
esac
# stepcode end
