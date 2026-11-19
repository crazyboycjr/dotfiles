# nix profile 速查

profile 里的东西（`my-packages` 和 nix 本身）都来自这个目录的 `flake.nix`，
nixpkgs 的版本锁在 `flake.lock`。只用 `nix profile` 和 `nix flake`，不用 `nix-env`。

## 升级

```sh
nix flake update --flake ~/.nixpkgs   # nixpkgs 更新到最新，写进 flake.lock
nix profile upgrade --all             # 按新的 flake.lock 重建 my-packages 和 nix
nix profile diff-closures             # 看这次升级具体换了哪些版本
```

## 增减包

编辑 `flake.nix` 里 `my-packages` 的 `paths`，然后：

```sh
nix profile upgrade my-packages
```

## 查看

```sh
nix profile list                      # 装了什么、来自哪个 flake
nix profile history                   # 每一代改了什么
nix profile diff-closures             # 每两代之间换了哪些版本、大小变化
nix flake metadata ~/.nixpkgs         # 当前锁定的 nixpkgs 版本和日期
```

## 回滚

```sh
nix profile rollback                  # 回到上一代
nix profile rollback --to 105         # 回到指定的一代，代号见 nix profile history
```

回到更早的某一天：`flake.lock` 的历史在 dotfiles 里，取回当时的版本再升级。

```sh
git -C ~/Developing/dotfiles log --oneline -- .nixpkgs/flake.lock
git -C ~/Developing/dotfiles show <commit>:.nixpkgs/flake.lock > ~/.nixpkgs/flake.lock
nix profile upgrade --all
```

## 清理空间

```sh
nix profile wipe-history --older-than 30d   # 只删 30 天前的旧代，最近的回滚点还在
nix store gc                                # 删掉不再被任何一代引用的东西
```

不要用 `nix-collect-garbage -d`：它会删掉所有旧代，回滚点全没了。

## 注意

- 这个目录里的任何文件（包括这份 README）都算 flake 的内容。改过之后，下一次
  `nix profile upgrade` 会多出一代，装的东西不变。
- `flake.nix`、`flake.lock` 和这份 README 都同步在 dotfiles 的 `.nixpkgs/` 下，改了要一起提交。
