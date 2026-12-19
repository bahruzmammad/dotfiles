# config

Portable configs live here and are symlinked into `$HOME` by `install.sh`:

- `editorconfig/` — shared editor defaults (`~/.editorconfig`)
- `prettier/` — Prettier config and ignore file (`~/.prettierrc`, `~/.prettierignore`)
- `node/` — `npmrc` (`~/.npmrc`)
- `python/` — `pip.conf` (`~/.config/pip/pip.conf`)
- `cpp/` — `clang-format` and `clang-tidy` (`~/.clang-format`, `~/.clang-tidy`)
- `java/` — Gradle and Maven user config (`~/.gradle/gradle.properties`, `~/.m2/settings.xml`)
- `docker/` — Docker CLI config (`~/.docker/config.json`) and a daemon.json example (copy to `/etc/docker/daemon.json` if you want custom logging)

## Password and secrets

This repository never stores passwords, tokens or keys. Any password shared in chat is **not** written into these files — change it on the machine with `passwd` (or the system settings UI). The intended local username is `bahruzmammad`, but no OS account or default password is created by the scripts. `install.sh` and `packages.sh` may ask for `sudo`; enter your own password interactively.

Machine-local files stay untracked: `~/.gitconfig.local`, `~/.extra`, `~/.ssh/`, `~/.docker/config.json` is only the non-secret CLI config (credentials go to the OS keyring/credential store).
