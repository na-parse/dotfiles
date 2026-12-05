# dotfiles

Bash shell profile shared across Windows (Git Bash) and Linux hosts.

## Install

```bash
git clone git@github.com:na-parse/dotfiles.git ~/dotfiles
~/dotfiles/install.sh
```

`install.sh` writes thin stubs to `~/.bashrc`, `~/.profile` and `~/.inputrc`
that source the files in this repo, and merges `.ssh/authorized_keys` into
`~/.ssh/authorized_keys`. Existing files are moved to
`<file>.pre-dotfiles.<timestamp>`. Re-running it is a no-op. Stubs are used
instead of symlinks because Git Bash `ln -s` silently creates copies unless
Developer Mode and `MSYS=winsymlinks:nativestrict` are set.

Update with `git -C ~/dotfiles pull`; new shells pick up changes immediately.

## Layout

| File                   | Purpose                                              |
|------------------------|------------------------------------------------------|
| `bashrc`               | Entry point: env, prompt, layered address/alias load |
| `profile`              | Login shell: sources `~/.bashrc`                     |
| `inputrc`              | Readline config (includes `/etc/inputrc` first)      |
| `bash_prompt.sh`       | Two-line ASCII PS1 with exit code, git branch/dirty   |
| `addresses.sh`         | Shell-local (unexported) service addresses           |
| `alias.sh`             | Global aliases/functions, `secret()` reader          |
| `alias-lambda-11.sh`   | Host override example (LAMBDA-11)                    |
| `install.sh`           | Stub installer + authorized_keys merge               |
| `.ssh/authorized_keys` | Public keys deployed to every host                   |

## Layered overrides

`addresses` then `alias` are each loaded in three layers; later files override
earlier ones:

| Order | File pattern               | Example                    |
|-------|----------------------------|----------------------------|
| 1     | `<layer>.sh`               | `alias.sh`                 |
| 2     | `<layer>-<os>.sh`          | `alias-windows.sh`, `alias-linux.sh` |
| 3     | `<layer>-<short host>.sh`  | `alias-lambda-11.sh`       |

`<os>` is `$DOTFILES_OS` (`windows` for Git Bash/MSYS/Cygwin, else `linux`).
The host name is `${HOSTNAME%%.*}`, lowercased.

## Secrets

Secrets are never stored in this repo or exported to the environment.
`secret <name>` prints `${SECRETS_DIR:-~/.config/secrets}/<name>` on demand.
Swap the body of `secret()` in `alias.sh` to use another backend.

## SSH keys

`install.sh` appends any key in `.ssh/authorized_keys` missing from
`~/.ssh/authorized_keys` and sets `700`/`600` permissions. It never removes
keys: revoking one means deleting it from the repo **and** from each host.
On Windows OpenSSH Server, accounts in the Administrators group read
`C:\ProgramData\ssh\administrators_authorized_keys` instead; that file is
not managed here.

## Requirements

bash >= 4.4, git >= 2.13 (for `git status --porcelain=v1`).
