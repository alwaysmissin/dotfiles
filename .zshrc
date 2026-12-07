# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time Oh My Zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
ZSH_THEME="powerlevel10k/powerlevel10k"

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
# HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
# zstyle ':omz:update' mode reminder  # just remind me to update when it's time

# Uncomment the following line to change how often to auto-update (in days).
# zstyle ':omz:update' frequency 13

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
# COMPLETION_WAITING_DOTS="true"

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
# HIST_STAMPS="mm/dd/yyyy"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(
	git
	z
  extract
  web-search
	zsh-autosuggestions
	zsh-syntax-highlighting
)

export ZSH="${ZSH:-$HOME/.oh-my-zsh}"
source "$ZSH/oh-my-zsh.sh"
# User configuration

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='vim'
# else
#   export EDITOR='nvim'
# fi

# Compilation flags
# export ARCHFLAGS="-arch $(uname -m)"

# Set personal aliases, overriding those provided by Oh My Zsh libs,
# plugins, and themes. Aliases can be placed here, though Oh My Zsh
# users are encouraged to define aliases within a top-level file in
# the $ZSH_CUSTOM folder, with .zsh extension. Examples:
# - $ZSH_CUSTOM/aliases.zsh
# - $ZSH_CUSTOM/macos.zsh
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"
alias vim="nvim"

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# Yazi shell wrapper - change directory when exiting yazi
function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
	local cwd
	command yazi "$@" --cwd-file="$tmp"
	IFS= read -r -d '' cwd < "$tmp"
	[ "$cwd" != "$PWD" ] && [ -d "$cwd" ] && builtin cd -- "$cwd"
	rm -f -- "$tmp"
}

# === 14键双拼输入法 开发工具链 (统一在 ~/.android-dev) ===
if [[ -x "$HOME/.android-dev/jdk/bin/java" ]]; then
    export JAVA_HOME="$HOME/.android-dev/jdk"
    export ANDROID_HOME="$HOME/.android-dev/sdk"
    export ANDROID_SDK_ROOT="$HOME/.android-dev/sdk"
    export PATH="$JAVA_HOME/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"
    export PATH="$ANDROID_HOME/emulator:$PATH"
fi

# pnpm
export PNPM_HOME="$HOME/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac
# pnpm end

# DeepSeek Harness TUI (source build; keeps your current directory as the workspace)
# TSX_TSCONFIG_PATH is required: tsx locates tsconfig from cwd, and the repo's
# paths mapping (@deepseek-ai/cordis -> vendor src) only applies when it's found
alias dst='TSX_TSCONFIG_PATH=$HOME/code/opensource/deepseek-harness/tsconfig.json node --import ~/code/opensource/deepseek-harness/node_modules/tsx/dist/esm/index.mjs ~/code/opensource/deepseek-harness/apps/cli/src/bin.ts --profile dsh-tui'

# Go toolchain (installed to ~/.local/go, no root needed)
if [ -x "$HOME/.local/go/bin/go" ]; then
  case ":$PATH:" in
    *":$HOME/.local/go/bin:"*) ;;
    *) export PATH="$HOME/.local/go/bin:$PATH" ;;
  esac
fi
# go end

export DISPLAY=:0
export NEMU_HOME=/home/jiunian/Program/ysyx-workbench/nemu
export AM_HOME=/home/jiunian/Program/ysyx-workbench/abstract-machine
export NPC_HOME=/home/jiunian/Program/ysyx-workbench/npc
export NVBOARD_HOME=/home/jiunian/Program/ysyx-workbench/nvboard
export YSYX_HOME=/home/jiunian/Program/ysyx-workbench
export NAVY_HOME=/home/jiunian/Program/ysyx-workbench/navy-apps
export FPGA_HOME=/home/jiunian/Program/fpga
export FPGA_NPC_HOME=/home/jiunian/Program/fpga/npc

export PATH=/usr/local/lib/nodejs/node-v18.17.0-linux-x64/bin:$PATH

export RISCV=/opt/riscv64
export PATH=$RISCV/bin:$PATH

export PATH=~/.local/share/coursier/bin:$PATH
case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) export PATH="$PATH:$HOME/.local/bin" ;;
esac

if [[ ! -x "$HOME/.android-dev/jdk/bin/java" && -x "$HOME/jdk17/bin/java" ]]; then
    export JAVA_HOME="$HOME/jdk17"
    export PATH="$PATH:$JAVA_HOME/bin"
fi

# vscode
export PATH="$PATH:/mnt/e/SoftWare/IDE/Microsoft VS Code/bin"

# Windows PowerShell only (for WSL clipboard interop)
export PATH="$PATH:/mnt/c/Windows/System32/WindowsPowerShell/v1.0"

# oss cad suit
export PATH="$PATH:/home/jiunian/oss-cad-suite/bin"

# preload AddressSanitizer with LD_PRELOAD
# export LD_PRELOAD=/usr/lib/gcc/x86_64-linux-gnu/11/libasan.so

alias rv32gcc="riscv64-linux-gnu-gcc -march=rv32g -mabi=ilp32"
alias rvobjdump="riscv64-linux-gnu-objdump"

eval $(thefuck --alias)
# You can use whatever you want as an alias, like for Mondays:
eval $(thefuck --alias FUCK)

# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
__conda_setup="$('/home/jiunian/miniconda3/bin/conda' 'shell.zsh' 'hook' 2> /dev/null)"
if [ $? -eq 0 ]; then
    eval "$__conda_setup"
else
    if [ -f "/home/jiunian/miniconda3/etc/profile.d/conda.sh" ]; then
        . "/home/jiunian/miniconda3/etc/profile.d/conda.sh"
    else
        export PATH="/home/jiunian/miniconda3/bin:$PATH"
    fi
fi
unset __conda_setup
# <<< conda initialize <<<
export PATH=/opt/riscv/bin:$PATH
# Do not add Miniconda libraries globally: doing so makes system programs such
# as /usr/bin/curl load incompatible Conda versions of libcurl/OpenSSL.
