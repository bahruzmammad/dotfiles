# config

Per-tool configs, symlinked into `$HOME` by `install.sh`:

- `clang/` — `clang-format` (`~/.clang-format`) and `clang-tidy` (`~/.clang-tidy`)
- `docker/` — CLI config (`~/.docker/config.json`) and a `daemon.json.example` for `/etc/docker/daemon.json`
- `editorconfig/` — shared editor defaults (`~/.editorconfig`)
- `gradle/` — Gradle properties (`~/.gradle/gradle.properties`)
- `maven/` — Maven settings (`~/.m2/settings.xml`)
- `npm/` — npm config (`~/.npmrc`)
- `pip/` — pip config (`~/.config/pip/pip.conf`)
- `prettier/` — Prettier config (`~/.prettierrc`) and ignore file (`~/.prettierignore`)

## Password and secrets

This repository never stores passwords, tokens or keys. Any password shared in chat is **not** written into these files — change it on the machine with `passwd` (or the system settings UI). The intended local username is `bahruzmammad`, but no OS account or default password is created by the scripts. `install.sh` and `packages.sh` may ask for `sudo`; enter your own password interactively.

Machine-local files stay untracked: `~/.gitconfig.local`, `~/.extra`, `~/.ssh/`. `~/.docker/config.json` is only the non-secret CLI config; credentials go to the OS keyring/credential store.
