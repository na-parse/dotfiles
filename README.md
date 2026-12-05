# dotfiles

Bash shell profile shared across Windows (Git Bash) and Linux hosts.

## Install

```bash
git clone git@github.com:na-parse/dotfiles.git ~/dotfiles
~/dotfiles/install.sh
```

`install.sh` writes thin stubs to `~/.bashrc`, `~/.profile` and `~/.inputrc`
that source the files in this repo (older stubs are replaced in place), and merges `.ssh/authorized_keys` into
`~/.ssh/authorized_keys`. Existing files are moved to
`<file>.pre-dotfiles.<timestamp>`. Re-running it is a no-op. Stubs are used
instead of symlinks because Git Bash `ln -s` silently creates copies unless
Developer Mode and `MSYS=winsymlinks:nativestrict` are set.

Update with `git -C ~/dotfiles pull`; new shells pick up changes immediately.

## Layout

| File                   | Purpose                                              |
|------------------------|------------------------------------------------------|
| `profile`              | Login shells (bash or `/bin/sh`): `env.sh`, then `~/.bashrc` |
| `bashrc`               | `env.sh` for every shell, then interactive: ls, prompt, scoped aliases |
| `env.sh`               | Scope resolver; loads each scope's `path` + `env.sh` (POSIX sh) |
| `inputrc`              | Readline config (includes `/etc/inputrc` first)      |
| `bash_prompt.sh`       | Two-line ASCII PS1 with exit code, git branch/dirty  |
| `install.sh`           | Stub installer + authorized_keys merge               |
| `.ssh/authorized_keys` | Public keys deployed to every host                   |
| `common/`, `os/`, `group/`, `host/`, `user/` | Scope directories (below) |

## Scopes

Settings live in scope directories, loaded in this order (later overrides
earlier):

| Order | Scope                | Applies to                                     |
|-------|----------------------|------------------------------------------------|
| 1     | `common/`            | Every host                                     |
| 2     | `os/<os>/`           | `windows` (Git Bash/MSYS/Cygwin) or `linux`    |
| 3     | `group/<name>/`      | Hosts listed in `group/<name>/hosts` (one per line, globs allowed, e.g. `dns*`) |
| 4     | `host/<host>/`       | Short host name, lowercase (`host/lambda-11/`) |
| 5     | `user/<user>/`       | Login name (`user/root/`)                      |
| 6     | `local/`             | This machine only, git-ignored                 |

Each scope directory may hold any of:

| File       | Loaded by                     | Use                                    |
|------------|-------------------------------|----------------------------------------|
| `path`     | every shell                   | One directory per line (`~/` allowed); prepended to `PATH` if it exists and is not already there |
| `env.sh`   | every shell, POSIX sh         | Exports (`EDITOR`, tool settings)      |
| `alias.sh` | interactive bash only         | Aliases, functions, shell options      |

"Every shell" includes non-interactive ones (`ssh host cmd`, `su - u -c`,
`bash -lc`), so keep `path`/`env.sh` quiet and idempotent. A host+user
combination goes in the host file behind `[[ $EUID == 0 ]]` or similar.
`DOTFILES_OS`, `DOTFILES_HOST`, `DOTFILES_GROUPS` and `DOTFILES_SCOPES` are
available to every scope file.

## Secrets

Secrets are never stored in this repo or exported to the environment.
`secret <name>` prints `${SECRETS_DIR:-~/.config/secrets}/<name>` on demand.
Swap the body of `secret()` in `common/alias.sh` to use another backend.

## SSH keys

`install.sh` appends any key in `.ssh/authorized_keys` missing from
`~/.ssh/authorized_keys` and sets `700`/`600` permissions. It never removes
keys: revoking one means deleting it from the repo **and** from each host.
On Windows OpenSSH Server, accounts in the Administrators group read
`C:\ProgramData\ssh\administrators_authorized_keys` instead; that file is
not managed here.

## Requirements

bash >= 4.4, git >= 2.13 (for `git status --porcelain=v1`).
