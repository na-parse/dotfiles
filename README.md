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
`<file>.pre-dotfiles.<timestamp>` (older stubs of ours are replaced in place).
Where no git identity is configured it sets a repo-local one, so commits can
be made on any host. Re-running it is a no-op. Stubs are used instead of
symlinks because Git Bash `ln -s` silently creates copies unless Developer
Mode and `MSYS=winsymlinks:nativestrict` are set.

Update with `dotup` (`git -C ~/dotfiles pull --ff-only`); new shells pick up
changes immediately. `install.sh` also sets `core.hooksPath=hooks`, so every
pull that brings in changes (`dotup`, `git pull`, `pull --rebase`, or an
automated pull on servers) re-runs `install.sh --quiet`: new stubs and
`authorized_keys` additions apply without a manual re-install, and only
changes are printed. The hook only acts on the clone `~/.bashrc` points at,
so extra clones (workstation dev copies, root pulling another account's
clone) are skipped. Existing clones need one manual `install.sh` run to
enable it.

Interactive shells check for updates but never pull. At most once a day
`origin` is fetched in the background (detached, time-limited, no prompts);
each login then reports, without network, if the clone is behind, ahead or
has local edits (the latter two break an ff-only pull):

```
dotfiles: 3 behind - update: dotup
```

Silent when up to date or when there is no clone/upstream. Disable with
`DOTFILES_UPDATE_CHECK=0` (e.g. in `local/env.sh`).

### Servers (read-only deploy key)

Servers clone with a shared **read-only** deploy key and never hold a
credential that can write to GitHub. Pushes from a server use the operator's
forwarded SSH agent (`ssh -A`), via `pushurl`:

```bash
# ~/.ssh/config
Host github-dotfiles
    HostName github.com
    User git
    IdentityFile ~/.ssh/deploy_dotfiles
    IdentitiesOnly yes

git clone git@github-dotfiles:na-parse/dotfiles.git ~/dotfiles
git -C ~/dotfiles config remote.origin.pushurl git@github.com:na-parse/dotfiles.git
~/dotfiles/install.sh
```

Without a forwarded agent the push fails cleanly. Commit on the server
instead and pull it to a workstation:

```bash
~/dotfiles/update-from-host.sh na@xo     # fetch, show, fast-forward/merge
git push                                 # then on xo: git pull --ff-only
```

`update-from-host.sh` fetches the host clone's branch over SSH into
`from/<user>@<host>`, warns about uncommitted changes there (not fetched),
and fast-forwards or merges into the current branch.

## Layout

| File                   | Purpose                                              |
|------------------------|------------------------------------------------------|
| `profile`              | Login shells (bash or `/bin/sh`): `env.sh`, then `~/.bashrc` |
| `bashrc`               | `env.sh` for every shell, then interactive: history, completion, ls, prompt + title, scoped aliases |
| `env.sh`               | Scope resolver; loads each scope's `path` + `env.sh` (POSIX sh) |
| `inputrc`              | Readline config (includes `/etc/inputrc` first)      |
| `bash_prompt.sh`       | Two-line ASCII PS1 with exit code, git branch/dirty  |
| `install.sh`           | Stub installer + authorized_keys merge (`-q`: changes only) |
| `hooks/`               | `post-merge`/`post-rewrite`: re-run `install.sh -q` after pull |
| `update-from-host.sh`  | Pull commits from another host's clone over SSH      |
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
