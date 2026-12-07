#!/usr/bin/env bash
set -euo pipefail

groups=(bash zsh git gdb go tmux ghostty zellij herdr nvim vscode zed)
declare -A group_files=(
    [bash]=$'.bashrc\n.profile'
    [zsh]=$'.zshenv\n.zshrc\n.p10k.zsh'
    [git]=$'.gitconfig\n.config/git/ignore'
    [gdb]=.gdbinit
    [go]=.config/go/env
    [tmux]=$'.tmux.conf\n.config/tmux/tmux.conf'
    [ghostty]=$'.config/ghostty/config.ghostty\n.config/ghostty/themes/dankcolors'
    [zellij]=.config/zellij/config.kdl
    [herdr]=.config/herdr/config.toml
    [nvim]=$'.config/nvim/.gitignore\n.config/nvim/.neoconf.json\n.config/nvim/LICENSE\n.config/nvim/README.md\n.config/nvim/init.lua\n.config/nvim/lazy-lock.json\n.config/nvim/lazyvim.json\n.config/nvim/stylua.toml\n.config/nvim/lua/config/autocmds.lua\n.config/nvim/lua/config/keymaps.lua\n.config/nvim/lua/config/lazy.lua\n.config/nvim/lua/config/options.lua\n.config/nvim/lua/plugins/example.lua\n.config/nvim/lua/plugins/vscode-vim.lua'
    [vscode]=$'.config/Code/User/settings.json\n.config/Code/User/keybindings.json'
    [zed]=.config/zed/settings.json
)

usage() {
    cat <<'EOF'
Usage: restore.sh [--dry-run] [--no-plugins] (--all | GROUP...)
       restore.sh --list
       restore.sh --help

  --all          Restore all current development configs.
  --list         List groups and their files.
  --dry-run      Show file and plugin actions without making changes.
  --no-plugins   Restore configs without installing plugins.
EOF
}

die() {
    printf 'Error: %s\n' "$*" >&2
    exit 1
}

if (( $# == 0 )) || [[ $# == 1 && $1 == --help ]]; then
    usage
    exit 0
fi
if [[ $# == 1 && $1 == --list ]]; then
    for group in "${groups[@]}"; do
        printf '%s\n' "$group"
        while IFS= read -r path; do
            printf '  %s\n' "$path"
        done <<< "${group_files[$group]}"
    done
    exit 0
fi

dry_run=false
plugins=true
all=false
declare -A selected=()
for arg in "$@"; do
    case $arg in
        --all) all=true ;;
        --dry-run) dry_run=true ;;
        --no-plugins) plugins=false ;;
        bash|zsh|git|gdb|go|tmux|ghostty|zellij|herdr|nvim|vscode|zed)
            selected[$arg]=1
            ;;
        *) die "Unknown argument: $arg. See --list and --help." ;;
    esac
done
if "$all"; then
    (( ${#selected[@]} == 0 )) || die 'Use --all or name groups.'
    for group in "${groups[@]}"; do selected[$group]=1; done
fi
(( ${#selected[@]} > 0 )) || die 'Select --all or at least one group.'

[[ ${HOME:-} == /* && -d $HOME ]] || die 'HOME must be an existing absolute directory.'
home=$(realpath -ms -- "$HOME")
config_home=${XDG_CONFIG_HOME:-"$home/.config"}
[[ $config_home == /* ]] || die 'XDG_CONFIG_HOME must be absolute.'
config_home=$(realpath -ms -- "$config_home")
data_home=${XDG_DATA_HOME:-"$home/.local/share"}
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)

# Serialize restores targeting the same home without creating a lock file.
if ! "$dry_run"; then
    exec {lock_fd}<"$home"
    flock -n "$lock_fd" || die "Another restore is using $home."
fi

destination_for() {
    case $1 in
        .config/*) printf '%s/%s\n' "$config_home" "${1#.config/}" ;;
        *) printf '%s/%s\n' "$home" "$1" ;;
    esac
}

check_parent() {
    local parent=${1%/*}
    while [[ -n $parent ]]; do
        if [[ -L $parent || ( -e $parent && ! -d $parent ) ]]; then
            printf 'Error: Unsafe parent path: %s\n' "$parent" >&2
            return 1
        fi
        parent=${parent%/*}
    done
}

tmux_link=.config/tmux/tmux.conf
tmux_target=
if [[ ${selected[tmux]:-} ]]; then
    tmux_target=$(realpath -ms --relative-to="$config_home/tmux" -- "$home/.tmux.conf")
fi

paths=()
destinations=()
actions=()
for group in "${groups[@]}"; do
    [[ ${selected[$group]:-} ]] || continue
    while IFS= read -r path; do
        if [[ $path == "$tmux_link" ]]; then
            [[ -L "$repo/$path" && $(readlink -- "$repo/$path") == '../../.tmux.conf' ]] ||
                die "Missing or unexpected source link: $path"
        else
            [[ -f $repo/$path && ! -L $repo/$path && -r $repo/$path ]] ||
                die "Missing or unreadable source file: $path"
        fi

        dest=$(destination_for "$path")
        check_parent "$dest" || exit 1
        if [[ $dest == "$repo" || $dest == "$repo/"* || $dest -ef $repo/$path ]]; then
            die "Destination points into the repository: $dest"
        fi
        for previous in "${destinations[@]}"; do
            if [[ $dest == "$previous" || $dest == "$previous/"* || $previous == "$dest/"* ]]; then
                die "Conflicting destinations: $previous and $dest"
            fi
        done
        action=create
        if [[ -L $dest ]]; then
            action=replace
            if [[ $path == "$tmux_link" && $(readlink -- "$dest") == "$tmux_target" ]]; then
                action=skip
            fi
        elif [[ -f $dest ]]; then
            [[ -r $dest ]] || die "Cannot read existing file: $dest"
            action=replace
            if [[ $path != "$tmux_link" ]] && cmp -s -- "$repo/$path" "$dest"; then
                action=skip
            fi
        elif [[ -e $dest ]]; then
            die "Expected a file or link at $dest."
        fi
        paths+=("$path")
        destinations+=("$dest")
        actions+=("$action")
    done <<< "${group_files[$group]}"
done

# A missing plugin is cloned off to the side so an incomplete clone can be retried.
install_checkout() (
    local project=$1 dest=$2 entry=$3 branch=${4:-} scratch
    local -a options=(--filter=blob:none)
    if [[ -f $dest/$entry ]]; then
        printf 'Keep plugin: %s\n' "$dest"
        return
    fi
    if [[ -e $dest || -L $dest ]]; then
        printf 'Error: Existing plugin path is missing %s: %s\n' "$entry" "$dest" >&2
        return 1
    fi
    if [[ $dest == "$repo/"* ]]; then
        printf 'Error: Plugin destination is inside the repository: %s\n' "$dest" >&2
        return 1
    fi
    check_parent "$dest" || return 1
    printf 'Install plugin: %s -> %s\n' "$project" "$dest"
    "$dry_run" && return 0
    command -v git >/dev/null || { printf 'Error: Git is required to install %s.\n' "$project" >&2; return 1; }
    [[ -z $branch ]] || options+=(--branch "$branch")
    mkdir -p -- "${dest%/*}" || return 1
    scratch=$(mktemp -d -- "${dest%/*}/.dotfiles-plugin.XXXXXXXX") || return 1
    trap 'rm -rf -- "$scratch"' EXIT
    GIT_TERMINAL_PROMPT=0 git clone "${options[@]}" -- "https://github.com/$project.git" "$scratch/checkout" ||
        return 1
    [[ -f $scratch/checkout/$entry ]] || return 1
    mv -Tn -- "$scratch/checkout" "$dest" || return 1
    [[ ! -e $scratch/checkout ]]
)

install_nvim_plugins() (
    local scratch path staged
    [[ $data_home == /* ]] || { printf 'Error: XDG_DATA_HOME must be absolute.\n' >&2; return 1; }
    data_home=$(realpath -ms -- "$data_home") || return 1
    install_checkout folke/lazy.nvim "$data_home/nvim/lazy/lazy.nvim" lua/lazy/init.lua stable || return 1
    printf 'Install missing LazyVim plugins: %s/nvim/lazy\n' "$data_home"
    "$dry_run" && return 0

    scratch=$(mktemp -d) || return 1
    trap 'rm -rf -- "$scratch"' EXIT
    while IFS= read -r path; do
        staged=$scratch/config/${path#.config/}
        mkdir -p -- "${staged%/*}" && cp -- "$repo/$path" "$staged" || return 1
    done <<< "${group_files[nvim]}"
    cat > "$scratch/check.lua" <<'EOF' || return 1
local plugins = require("lazy.core.config").plugins
local has_errors = require("lazy.core.plugin").has_errors
assert(plugins.LazyVim and plugins.LazyVim._.installed, "LazyVim did not install")
local failed = {}
for name, plugin in pairs(plugins) do
  if not plugin._.installed or has_errors(plugin) then
    table.insert(failed, name)
  end
end
table.sort(failed)
assert(#failed == 0, "Plugin installation failed: " .. table.concat(failed, ", "))
EOF
    # Lazy installs missing plugins from the lockfile on startup and can rewrite
    # that file. Use the staged config but keep the resulting plugin data.
    cd -- "$scratch" || return 1
    XDG_CONFIG_HOME="$scratch/config" XDG_DATA_HOME="$data_home" \
        XDG_CACHE_HOME="$scratch/cache" XDG_STATE_HOME="$scratch/state" \
        NVIM_APPNAME=nvim NVIM_LOG_FILE="$scratch/nvim.log" GIT_TERMINAL_PROMPT=0 \
        nvim --headless -i NONE --cmd 'set loadplugins' \
        -u "$scratch/config/nvim/init.lua" -l "$scratch/check.lua" </dev/null
)

backup_dir=
pending_dir=
trap 'if [[ -n $pending_dir ]]; then rm -rf -- "$pending_dir"; fi' EXIT
apply_config() {
    local path=$1 dest=$2 action=$3 backup
    case $action in
        skip) printf 'Keep config: %s\n' "$dest"; return ;;
        create) printf 'Create config: %s\n' "$dest" ;;
        replace) printf 'Back up and replace config: %s\n' "$dest" ;;
    esac
    "$dry_run" && return 0
    check_parent "$dest" || exit 1
    mkdir -p -- "${dest%/*}"
    pending_dir=$(mktemp -d -- "${dest%/*}/.dotfiles-restore.XXXXXXXX")
    if [[ $path == "$tmux_link" ]]; then
        ln -s -- "$tmux_target" "$pending_dir/config"
    else
        cp -- "$repo/$path" "$pending_dir/config"
    fi
    if [[ $action == replace ]]; then
        if [[ -z $backup_dir ]]; then
            backup_dir=$(mktemp -d -- "$home/.dotfiles-backup.XXXXXXXX")
            printf 'Backups: %s\n' "$backup_dir"
        fi
        case $path in
            .config/*) backup=$backup_dir/xdg/${path#.config/} ;;
            *) backup=$backup_dir/home/$path ;;
        esac
        mkdir -p -- "${backup%/*}"
        cp -pP -- "$dest" "$backup"
        mv -fT -- "$pending_dir/config" "$dest"
    else
        mv -Tn -- "$pending_dir/config" "$dest"
        [[ ! -e $pending_dir/config && ! -L $pending_dir/config ]] ||
            die "Destination appeared during restore: $dest"
    fi
    rmdir -- "$pending_dir"
    pending_dir=
}

git_config_index=
for index in "${!paths[@]}"; do
    if [[ ${paths[$index]} == .gitconfig && $plugins == true ]]; then
        git_config_index=$index
        continue
    fi
    apply_config "${paths[$index]}" "${destinations[$index]}" "${actions[$index]}"
done

plugin_failed=0
restore_checkout() {
    install_checkout "$@" || {
        printf 'Error: Could not install %s at %s.\n' "$1" "$2" >&2
        plugin_failed=1
    }
}

if "$plugins"; then
    if [[ ${selected[zsh]:-} ]]; then
        if install_checkout ohmyzsh/ohmyzsh "$home/.oh-my-zsh" oh-my-zsh.sh; then
            custom=$home/.oh-my-zsh/custom
            restore_checkout romkatv/powerlevel10k "$custom/themes/powerlevel10k" powerlevel10k.zsh-theme
            restore_checkout zsh-users/zsh-autosuggestions "$custom/plugins/zsh-autosuggestions" zsh-autosuggestions.plugin.zsh
            restore_checkout zsh-users/zsh-syntax-highlighting "$custom/plugins/zsh-syntax-highlighting" zsh-syntax-highlighting.plugin.zsh
        else
            printf 'Error: Oh My Zsh is unavailable. Skipped its theme and plugins.\n' >&2
            plugin_failed=1
        fi
    fi
    if [[ ${selected[tmux]:-} ]]; then
        # .tmux.conf loads TPM from HOME. With the XDG config entry present,
        # TPM finds the other plugins under the XDG tmux directory.
        tmux_plugins=$config_home/tmux/plugins
        restore_checkout tmux-plugins/tpm "$home/.tmux/plugins/tpm" tpm
        restore_checkout tmux-plugins/tmux-sensible "$tmux_plugins/tmux-sensible" sensible.tmux
        restore_checkout erikw/tmux-powerline "$tmux_plugins/tmux-powerline" main.tmux
    fi
    if [[ ${selected[nvim]:-} ]]; then
        if ! "$dry_run" && ! command -v nvim >/dev/null; then
            printf 'Error: Neovim is required to install LazyVim plugins.\n' >&2
            plugin_failed=1
        elif ! install_nvim_plugins; then
            printf 'Error: Could not install LazyVim plugins.\n' >&2
            plugin_failed=1
        fi
    fi
fi

if [[ -n $git_config_index ]]; then
    apply_config .gitconfig "${destinations[$git_config_index]}" "${actions[$git_config_index]}"
fi
exit "$plugin_failed"
