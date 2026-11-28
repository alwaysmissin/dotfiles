# dotfiles

在 Linux 上用 Bash 运行恢复脚本。

```sh
./restore.sh --all
./restore.sh zsh tmux nvim
./restore.sh --list
./restore.sh --dry-run --all
./restore.sh --no-plugins --all
```

根目录配置写入 `$HOME`，应用配置写入 `${XDG_CONFIG_HOME:-$HOME/.config}`。现有配置内容相同时跳过。需要替换的文件和链接会备份到脚本打印的 `~/.dotfiles-backup.*` 目录，其中 `home/` 对应家目录，`xdg/` 对应应用配置目录。恢复旧文件时，从对应的备份路径复制回原位置。目标的父路径需为实际目录，脚本会拒绝经过符号链接的父路径。

选择 Zsh、tmux 或 Neovim 时，默认使用 Git 下载缺失的插件。Neovim 还需要可用的 `nvim` 命令，LazyVim 会用仓库的锁文件安装缺失插件。下载失败后可重跑对应分组或用 `--no-plugins` 离线恢复配置。脚本使用已有的网络和代理设置。

配置保留了仓库中的机器专用值。换机器后检查 Shell 和 Git 中的本地代理、绝对路径和 Git 身份。全量恢复覆盖当前开发配置，历史 Vim 配置留在仓库中。
