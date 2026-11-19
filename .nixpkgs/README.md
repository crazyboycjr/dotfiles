# nix profile cheat sheet

Everything in the profile (`my-packages` and nix itself) comes from this
directory's `flake.nix`, with nixpkgs pinned in `flake.lock`. Use `nix profile`
and `nix flake` only, never `nix-env`.

## Upgrade

```sh
nix flake update --flake ~/.nixpkgs   # move nixpkgs to the latest, recorded in flake.lock
nix profile upgrade --all             # rebuild my-packages and nix from the new lock
nix profile diff-closures             # see which versions this upgrade changed
```

## Add or remove packages

Edit the `paths` of `my-packages` in `flake.nix`, then:

```sh
nix profile upgrade my-packages
```

## Inspect

```sh
nix profile list                      # what is installed, and from which flake
nix profile history                   # what each generation changed
nix profile diff-closures             # version and size changes between generations
nix flake metadata ~/.nixpkgs         # the pinned nixpkgs revision and its date
```

## Roll back

```sh
nix profile rollback                  # back to the previous generation
nix profile rollback --to 105         # back to a given one; numbers are in nix profile history
```

To go back to a given day: `flake.lock`'s history lives in dotfiles, so restore
that day's lock and upgrade.

```sh
git -C ~/Developing/dotfiles log --oneline -- .nixpkgs/flake.lock
git -C ~/Developing/dotfiles show <commit>:.nixpkgs/flake.lock > ~/.nixpkgs/flake.lock
nix profile upgrade --all
```

## Free space

```sh
nix profile wipe-history --older-than 30d   # drop generations older than 30 days; recent rollbacks stay
nix store gc                                # delete what no generation references
```

Never `nix-collect-garbage -d`: it deletes every old generation, and every
rollback point with them.

## Notes

- Every file in this directory, this README included, is part of the flake.
  After an edit, the next `nix profile upgrade` adds a generation that changes
  nothing.
- `flake.nix`, `flake.lock` and this README are mirrored in dotfiles under
  `.nixpkgs/`; commit them there when they change.
