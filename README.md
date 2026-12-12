<div align="center">

# 🐚 dotfiles

**A layered terminal setup for macOS and Debian / Ubuntu: zsh + bash, Ghostty, tmux, git, one colour palette.**

<code>git clone</code> &nbsp;→&nbsp; <code>./bootstrap.sh</code> &nbsp;→&nbsp; <code>exec $SHELL</code>

[![License: MIT](https://img.shields.io/badge/license-MIT-22c55e?style=flat-square)](LICENSE)
![Shell](https://img.shields.io/badge/shell-zsh%20·%20bash-3776ab?style=flat-square&logo=gnubash&logoColor=white)
![Platforms](https://img.shields.io/badge/platforms-macOS%20·%20Debian%20·%20Ubuntu-0ea5e9?style=flat-square&logo=apple&logoColor=white)
[![CI](https://img.shields.io/github/actions/workflow/status/JtheGunner/dotfiles/ci.yml?branch=main&style=flat-square&label=CI)](https://github.com/JtheGunner/dotfiles/actions/workflows/ci.yml)

</div>

---

## 🧭 Overview

The setup is split across five layers. Each layer owns one kind of thing, so
nothing is configured twice:

| Layer                                                    | Owns                                                                                                                                                                                                                                             | Mechanism                                                                                                 |
|----------------------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|-----------------------------------------------------------------------------------------------------------|
| **[omnishell](https://github.com/JtheGunner/omnishell)** | rc *lines*: plugin inits, history, completion, `zsh-completions`, `dynamic-completion`, `zsh-edit-select`, `fzf`, `navi`, `zoxide`, `modern-aliases`, `colorized-man`, `tealdeer`, `you-should-use`, `direnv`, `broot`, `mise`, `starship` (prompt + its seeded config), `root-loops` (OSC palette push), `tmux` (installs it; auto-attach is off) | one marker block in `~/.zshrc` / `~/.bashrc`, sourcing a generated `init.<shell>`                         |
| **this repo: stow packages**                             | standalone config *files*: `git`, `tmux` (`.tmux.conf` only), `bat`, `ghostty` (+ optional `nvim`)                                                                                                                                               | [GNU Stow](https://www.gnu.org/software/stow/) symlinks into `$HOME`                                      |
| **this repo: rc libraries**                              | the base `~/.zshrc` / `~/.bashrc` content: env, keybindings, zsh completion styling                                                                                                                                                              | `zsh/zshrc.zsh` + `bash/bashrc.bash`, **`source`d** from a generated real rc file (not stowed, see below) |
| **this repo: `shell.d/`**                                | personal rc lines not worth a public module: k8s / docker aliases, `linuxbrew`, helper functions                                                                                                                                                 | a second marker block, sourced *after* omnishell                                                          |
| **`~/.zshrc.local` / `~/.bashrc.local`**                 | machine-specific and secret: per-host `PATH`, tool completions, tokens. **Not version-controlled.**                                                                                                                                              | sourced last by the same marker block                                                                     |

omnishell is consumed as a released binary (Homebrew tap / curl installer); this
repo never modifies it. **omnishell 0.11.0 or newer is required**: older releases
don't know all of the `starship`, `root-loops`, `tmux`, `broot`, `direnv`, `mise` and
`colorized-man` modules, and install `mise`, `starship` and `broot` with a long
source build where no distro package exists, 0.7.0 is the first with
`omnishell tui`, which `--interactive` uses, before 0.7.1 a tool installed
from a release binary or a source build is not on `PATH` at shell start (no
`starship` prompt), before 0.8.0 `modern-aliases` is degraded where the
distro has no `eza` package, before 0.9.0 there is no `zsh-completions`
module, before 0.10.0 there are no `navi`, `tealdeer`, `you-should-use` and
`dynamic-completion` modules, and before 0.11.0 there is no `zsh-edit-select`
module. `bootstrap.sh` upgrades an older
install, or stops with a message if it can't.

```text
 ~/.zshrc  (generated, real file)
   ├─ dotfiles:base  →  zsh/zshrc.zsh → zsh/zshrc-<os>.zsh
   ├─ omnishell      →  ~/.config/omnishell/init.zsh   (from omnishell/config.toml)
   └─ dotfiles       →  shell.d/*.sh  →  ~/.zshrc.local
```

### Why the rc files aren't stowed

`~/.zshrc` and `~/.bashrc` are **generated real files**, each starting with:

```sh
# >>> dotfiles:base >>>
export DOTFILES="$HOME/.dotfiles"
[ -r "$DOTFILES/zsh/zshrc.zsh" ] && . "$DOTFILES/zsh/zshrc.zsh"
# <<< dotfiles:base <<<
```

(The `~/.bashrc` block has one more line after the `export`, `case $- in *i*) ;; *) return ;; esac`:
bash reads `~/.bashrc` for ssh commands too, and they must not load the shell setup.)

omnishell and the `shell.d` block then *append* their marker blocks to those
files. If the rc file were a stow symlink into the repo, this appends would be
written straight back into version control, so bootstrap writes a real file that
`source`s the repo's rc library instead.

---

## 🚀 Install

```sh
git clone https://github.com/JtheGunner/dotfiles ~/.dotfiles
~/.dotfiles/bootstrap.sh
exec $SHELL
```

`bootstrap.sh`:

1. checks that nothing points at another checkout (see [Multiple checkouts](#multiple-checkouts))
2. installs dependencies, omnishell (upgrading it below 0.11.0) and Ghostty (unless switched off), and zsh if you opted in, then offers to make zsh your login shell (see [Settings file](#-settings-file)); on apt systems with a CPU other than x86_64 / arm64 also a Rust toolchain
3. writes real `~/.zshrc` / `~/.bashrc`
4. stows the packages (unless skipped)
5. writes the git `delta` config and asks for your git identity (unless skipped) (see [Git identity](#-git-identity))
6. on Homebrew, removes the group/other write bit from `share` and `share/zsh` so zsh's `compinit` accepts the `zsh-completions` directory (unless switched off), then applies `omnishell/config.toml`, which also installs `zsh-completions`, `navi`, `tealdeer`, `you-should-use`, `zsh-edit-select`, `starship`, `mise`, `tmux`, `direnv` and `broot`
7. appends the `shell.d` block to both rc files
8. renders the terminal colour themes

It changes your login shell (`chsh`) only when you agree, and re-running it is safe. An existing handwritten
`~/.zshrc` is moved to `~/.zshrc.pre-dotfiles` first. Pass `--yes` to answer every
prompt with "yes" (and skip the identity prompt). `--yes` never installs zsh.

Pass `--interactive` to be asked instead of editing the settings file: it prompts
for every `[bootstrap]`, `[ghostty]`, `[tmux]` and `[git]` key (Enter keeps the
shown value, `-` unsets it, invalid answers are asked again), then opens
`omnishell tui` for the module selection. Both are written to
`~/.config/dotfiles/config.toml` as a diff you confirm; comments and unknown
content stay, and the previous file is kept as `config.toml.bak`. It needs a
terminal and cannot be combined with `--yes`. The directory of the settings file
must be writable, because the replacement file is created next to it (behind a
symlink: next to the file it points at) and the backup next to the link. Answering `n` at the settings diff
ends the run before anything is installed. Answering `n` at the module diff ends
the run there: the file stays as it was and the omnishell config is reset to it,
but the tools installed so far remain.

> [!TIP]
> Run it from whichever checkout you want to be live: it installs from there. If
> the rc files or stow links point at a *different* checkout, it asks once before
> switching everything over.

> [!NOTE]
> On Debian / Ubuntu, both `bootstrap.sh` (for `stow`, `bat`, `fd-find` and
> other dependencies) and omnishell's modules install packages with
> `sudo apt-get`. Run `bootstrap.sh` from an interactive terminal so `sudo` can
> ask for your password. Without a terminal and without passwordless `sudo`:
>
> - a missing `stow` stops the run;
> - any other package that fails to install only logs a warning, and a module
>   that cannot install its tool (for example `modern-aliases`) is reported as
>   degraded while the run continues.
>
> Fix the cause (or install the packages yourself) and re-run `./bootstrap.sh`.

### Multiple checkouts

Several clones on one machine are fine, e.g. a working copy to hack on and a
second one to test the install end to end. Only one of them is live. Two things
reference it:

| | Reference | Written by |
| :-: | --- | --- |
| 📄 | `export DOTFILES="…"` in the `dotfiles:base` block of `~/.zshrc` / `~/.bashrc` | step 3 |
| 🔗 | every stow symlink (`~/.tmux.conf`, `~/.config/ghostty`, …) | step 4 |

Every run checks **both** before it changes anything. Paths are compared after
resolving symlinks. If any reference points at another checkout, it lists each
one with its target (a deleted checkout is marked `(missing)`) and asks a single
question:

```text
 warn: references to another dotfiles checkout:
         ~/.zshrc (dotfiles:base)  ->  /Users/me/Projects/dotfiles
         ~/.bashrc (dotfiles:base)  ->  /Users/me/Projects/dotfiles
         ~/.tmux.conf  ->  /Users/me/old-dotfiles (missing)
 warn: this run installs from: /Users/me/Git/dotfiles
 switch everything to /Users/me/Git/dotfiles? [y/N]
```

- **yes:** only the `dotfiles:base` blocks are rewritten (a backup
  `~/.zshrc.pre-dotfiles.<timestamp>` comes first; the omnishell block, the
  `shell.d` block and your own lines stay untouched), the old stow links are
  removed and stow re-links them here.
- **no**, or no terminal to ask: it exits with status 1 and changes nothing.

To move to another checkout, run `./bootstrap.sh` from it and answer yes, or
pass `--yes` (`DOTFILES_ASSUME_YES=1`) to switch without asking.

### Manual / partial

```sh
cd ~/.dotfiles
stow git tmux bat # only the packages you want
```

---

## ⚙️ Settings file

Every per-machine choice lives in one untracked file:
`~/.config/dotfiles/config.toml`. The first run copies
[`config.toml.example`](config.toml.example) there with every option commented
out, so the file itself shows what is available. An existing file is never
overwritten. Point `DOTFILES_CONFIG` at another path to use a different file.

| Table / key                        | Values                          | Default | Command line                         | Environment             |
|------------------------------------|---------------------------------|---------|--------------------------------------|-------------------------|
| `[bootstrap]` `install_zsh`        | `"yes"` · `"no"` · `"ask"`      | `"ask"` | `--install-zsh` / `--no-install-zsh` | `DOTFILES_INSTALL_ZSH`  |
| `[bootstrap]` `set_default_shell`  | `"yes"` · `"no"` · `"ask"`      | `"ask"` | `--set-default-shell` / `--no-set-default-shell` | `DOTFILES_SET_DEFAULT_SHELL` |
| `[bootstrap]` `install_ghostty`    | `true` · `false`                | `true`  | `--ghostty` / `--no-ghostty`         | `DOTFILES_INSTALL_GHOSTTY` |
| `[bootstrap]` `skip_packages`      | `fzf` `zoxide` `ripgrep` `fd` `bat` `git-delta` (list) | `[]` | -                            | `DOTFILES_SKIP_PACKAGES` |
| `[bootstrap]` `skip_stow`          | `git` `tmux` `bat` `ghostty` (list) | `[]`      | -                                    | `DOTFILES_SKIP_STOW`    |
| `[bootstrap]` `terminal_app_profile` | `true` · `false`              | `true`  | -                                    | `DOTFILES_TERMINAL_APP_PROFILE` |
| `[bootstrap]` `fix_completion_permissions` | `true` · `false`        | `true`  | -                                    | `DOTFILES_FIX_COMPLETION_PERMISSIONS` |
| `[bootstrap]` `assume_yes`         | `true` · `false`                | `false` | `--yes`                              | `DOTFILES_ASSUME_YES`   |
| `[bootstrap]` `terminals`          | list of package names           | `[]`    | -                                    | `DOTFILES_TERMINALS`    |
| `[ghostty]` `keybinds`             | `"auto"` · `"mac"` · `"linux"`  | `"auto"`| -                                    | `DOTFILES_GHOSTTY_KEYBINDS` |
| `[ghostty]` `font_family`, `font_size`, `background_opacity` | string, number, number | the tracked Ghostty config | - | - |
| `[tmux]` `prefix`, `mouse`, `mode_keys`, `base_index`, `escape_time`, `history_limit`, `status_position` | tmux key, bool, `"vi"`/`"emacs"`, integers, `"top"`/`"bottom"` | the tracked tmux config | - | - |
| `[git]` `user_name`, `user_email`, `signing_key`, `default_branch`, `editor`, `pull_rebase` | strings, bool; `signing_key` is a `*.pub` path | the tracked git config | - | - |
| `[omnishell]`, `[modules.*]`       | omnishell's own config          | `omnishell/config.toml` | - | - |

Precedence: command line, then environment, then the settings file, then the default.

```toml
# ~/.config/dotfiles/config.toml
[bootstrap]
install_zsh = "yes"
terminals = ["alacritty", "kitty"]

[ghostty]
font_size = 13

[modules.history.options]
size = 10000
```

> [!NOTE]
> zsh is installed only on an **explicit "yes"**; `--yes` / `assume_yes` alone never
> installs it. With `"ask"` (the default), `bootstrap.sh` prompts when a terminal is
> available and otherwise prints a hint and carries on, so bash stays fully usable.
> zsh is installed with `brew` or `apt-get`.
>
> `set_default_shell` works the same way for the login shell. When zsh is installed and
> is not your login shell, `"ask"` prompts to run `chsh -s`; `--yes` / `assume_yes` alone
> never do. The change takes effect at your next login; when `chsh` succeeds, the closing
> hint of `bootstrap.sh` says `exec zsh` (or log in again) instead of `exec $SHELL`, because
> `$SHELL` of the running session is still the old login shell. If `chsh` cannot run (no
> terminal, zsh missing from `/etc/shells`, `chsh` fails), `bootstrap.sh` prints the
> command to run yourself and carries on. `/etc/shells` is never edited.
>
> `install_ghostty = false` (or `--no-ghostty`, `DOTFILES_INSTALL_GHOSTTY=0`) skips only the
> Ghostty installation. The `ghostty` config is still stowed, so installing Ghostty later needs no
> further setup. The environment variable accepts `1`/`0`, `true`/`false` or `yes`/`no`.
>
> `fix_completion_permissions = false` (or `DOTFILES_FIX_COMPLETION_PERMISSIONS=0`) stops
> `bootstrap.sh` from changing permissions under the Homebrew prefix. By default it runs
> `chmod go-w` on `share` and `share/zsh` (recursively, directories only) when they are group- or
> world-writable, they belong to you and the `zsh-completions` module is on; a directory that belongs
> to someone else is reported with the `sudo chmod go-w` command to run. Without Homebrew nothing happens.
>
> `skip_packages` leaves base packages out of the installation and `skip_stow` leaves stow
> packages unlinked and their generated config unrendered. Skipping only stops bootstrap from
> acting: a package that is already installed or linked stays that way (nothing is uninstalled or
> unlinked). Both take the names listed in the table (the environment variables are
> space separated), and any other name is reported with a warning and ignored.
> `terminal_app_profile = false` leaves the macOS Terminal.app profile untouched (it only matters on macOS). `stow`,
> `omnishell`, `curl`, `ca-certificates` and the `zsh` stow package cannot be skipped.
>
> The grey inline suggestions (`autosuggestions`) and command colouring
> (`syntax-highlighting`) exist only in zsh, so they stay off while bash is your login shell.

**omnishell.** `omnishell/config.toml` stays the tracked default. A table in your
settings file replaces the whole table of the same name, so restate every key you
want to keep; tables the default does not have are added. The merged result is
written to `~/.config/omnishell/config.toml` on every run and checked with
`omnishell validate`; an invalid result stops the bootstrap. Change modules here,
not with `omnishell set`, which the next run would overwrite.

**Ghostty.** The `[ghostty]` values are written to the generated
`~/.config/ghostty-settings.conf`, loaded after the tracked config and before your
hand-written `~/.config/ghostty.local`.
`font_size` must be above 0 and `background_opacity` between 0 and 1; other values
are reported and ignored.

**tmux and git.** `[tmux]` is rendered to the generated `~/.config/tmux-settings.conf`,
which `~/.tmux.conf` loads, followed by your own optional, hand-written
`~/.tmux.conf.local`. `[git]` is rendered to the generated `~/.gitconfig.settings`,
included after the delta config and before your own `~/.gitconfig.local`. Unset keys
keep the tracked defaults, and a file that was not generated by `bootstrap.sh` is
never touched. The bootstrap only asks for the git identity parts the settings leave
unset (`user_name` and `user_email` count separately), and it skips the SSH signing
prompt when `signing_key` points at an existing `*.pub` file. `~/.gitconfig.local` is
included last, so a value set there overrides the settings file; the bootstrap warns
about every such key.

The file is a small TOML subset (tables, strings, numbers, booleans, one-line
arrays, `#` comments), parsed line by line and never executed; unknown tables, keys
and invalid values are reported and ignored. An old `~/.config/dotfiles/bootstrap.conf`
is converted once and renamed `bootstrap.conf.migrated`. If a `bootstrap.conf` is
still there next to an existing `config.toml`, the bootstrap warns and ignores it.

---

## 🪪 Git identity

This repo ships **no** `user.name` / `user.email`. The git config sets
`user.useConfigOnly = true` instead, so git refuses to commit until you set an
identity yourself. Nobody who clones this repo commits under someone else's
name by accident.

Your identity lives in `~/.gitconfig.local`. That file is yours: it is included
last by the git config, never version-controlled and never overwritten.
`bootstrap.sh` offers to create it when no identity is set. To set it by hand:

```sh
git config --file ~/.gitconfig.local user.name  "Your Name"
git config --file ~/.gitconfig.local user.email "12345+you@users.noreply.github.com"
```

### ✍️ Signing commits with SSH (optional)

`bootstrap.sh` also asks for the path to your **public** SSH key. Give just the
path and the rest of the signing setup is derived from it. Leave it empty to
skip signing. To set it by hand:

```sh
git config --file ~/.gitconfig.local gpg.format ssh
git config --file ~/.gitconfig.local user.signingkey ~/.ssh/id_ed25519.pub
git config --file ~/.gitconfig.local commit.gpgsign true
git config --file ~/.gitconfig.local tag.gpgsign true
```

The key itself is never shipped by this repo, and nothing is asked again once
`user.signingkey` is set.

> [!IMPORTANT]
> `~/.config/git/config` is a stow symlink into this repo, so anything written
> there ends up in version control. `bootstrap.sh` creates an empty `~/.gitconfig`
> so that `git config --global …` writes there instead. Prefer
> `--file ~/.gitconfig.local` anyway.

Using your GitHub **noreply** address keeps your real email out of public
commits. Turn on *Block command line pushes that expose my email* under
GitHub → Settings → Emails to enforce that.

---

## ⚙️ Configuring

Every setting lives in **one** of five places. None of this needs `bootstrap.sh`
re-run (though re-running it is always safe); the "Apply with" column says how
to pick up a change.

|    | I want to change...                                                   | Edit                                                                     | Apply with                                   |
|:--:|-----------------------------------------------------------------------|--------------------------------------------------------------------------|----------------------------------------------|
| 🐚 | base shell behaviour (env, keybindings, completion styling)           | `zsh/zshrc.zsh`, `bash/bashrc.bash`, or the `*-mac` / `*-linux` siblings | `exec $SHELL`                                |
| 🧩 | a personal rc line (aliases, functions)                               | a file in `shell.d/`                                                     | `exec $SHELL`                                |
| 🔌 | a plugin / prompt / tool activation (fzf, direnv, broot, starship, …) | `omnishell/config.toml`                                                  | `omnishell apply`                            |
| 📄 | a standalone program's config file (git, tmux, bat, ghostty, nvim)    | the matching stow package                                                | live immediately (symlinked); reload the app |
| 🎨 | terminal colours                                                      | `rootloops/`, see [Colours](#-colours-root-loops)                        | `make colors`                                |
| 🔒 | anything host-specific or secret                                      | `~/.zshrc.local` / `~/.bashrc.local` (**not** in the repo)               | `exec $SHELL`                                |

### 1. Base rc libraries: `zsh/`, `bash/`

`zsh/zshrc.zsh` and `bash/bashrc.bash` are the pristine `~/.zshrc` / `~/.bashrc`
content, `source`d (not stowed) from the generated real rc file. Base config goes
here: `$EDITOR`, `$LANG`, `bindkey`, zsh `zstyle` completion rules, `shopt`.

OS-specific bits go in the siblings, sourced at the end of each library:
`zsh/zshrc-mac.zsh` + `zsh/zshrc-linux.zsh`, `bash/bashrc-mac.bash` +
`bash/bashrc-linux.bash` (today: Homebrew `shellenv` on macOS, `open` →
`xdg-open` on Linux).

Load order per shell: base library → OS sibling → omnishell block → `shell.d`
block → `~/.<shell>rc.local`.

### 2. Personal rc fragments: `shell.d/*.sh`

POSIX-`sh` snippets, sourced in filename order **after** omnishell, by both
shells. Add one with a numeric prefix for ordering and keep it `sh`-compatible (`make lint` checks this).

| File               | Purpose                                                                           |
|--------------------|-----------------------------------------------------------------------------------|
| `00-path.sh`       | prepend `~/.local/bin`, `~/bin` to `PATH`                                         |
| `10-infra.sh`      | `kubectl` / `flux` / `terraform` aliases + completion, `$KUBECONFIG`              |
| `20-docker.sh`     | docker `dk*` aliases, `dsd` / `dsr` Swarm stack helpers (only if `docker` exists) |
| `30-linuxbrew.sh`  | linuxbrew `shellenv` (Linux only)                                                 |
| `40-aliases.sh`    | `ll`, `..` / `...`, `week`, `serve`                                               |
| `41-functions.sh`  | `whatsonport`, `jwtdecode`, `img2pdf`                                             |
| `70-fzf-colors.sh` | **generated** by `rootloops/apply.sh`; don't hand-edit                            |

`dsd <stack> [compose-file]` deploys a Docker Swarm stack from
`$DOCKER_STACKS_DIR/<stack>/<stack>.yml` (default `/var/data/config`, the
[Geek Cookbook](https://geek-cookbook.funkypenguin.co.nz/) layout); set
`DOCKER_STACKS_DIR` in `~/.<shell>rc.local` to use another directory.
`dsr <stack>` removes one.

### 3. omnishell: `omnishell/config.toml`

Version-controlled here, copied to `~/.config/omnishell/config.toml` by
`bootstrap.sh`. It owns rc *lines*: plugin inits, history/completion options,
tool activation. After editing:

```sh
omnishell apply      # rewrites the generated init.<shell>; -y skips the prompt
omnishell doctor     # check for drift / degraded modules
```

| Module                                                            | What it does                                                                | Notable options                              |
|-------------------------------------------------------------------|-----------------------------------------------------------------------------|----------------------------------------------|
| `completion`, `history`                                           | zsh/bash plugin baseline                                                    | `history.size = 50000`                       |
| `zsh-completions`                                                 | zsh only: extra completion definitions, on `fpath` before `compinit`        | -                                            |
| `autosuggestions`, `syntax-highlighting`                          | zsh only: grey inline suggestions, command colouring as you type            | -                                            |
| `dynamic-completion`                                              | bash only: `complete -C` for CLIs that complete themselves                  | `commands = [...]`                           |
| `fzf`                                                             | key bindings + defaults                                                     | `ctrl_r`, `ctrl_t`, `default_opts`           |
| `navi`                                                            | interactive cheatsheet browser on Ctrl+G (uses `fzf`)                       | `key = "ctrl-g"`                             |
| `tealdeer`                                                        | `tldr`: short command examples instead of long man pages                    | -                                            |
| `you-should-use`                                                  | zsh only: reminds you of an existing alias for the command you typed        | `message_position`, `mode`, `ignored_aliases` |
| `zsh-edit-select`                                                 | zsh only: edit the command line like a text editor (Shift selection, copy, cut, paste, undo, mouse); see below | `terminal_ghostty = true`                    |
| `zoxide`                                                          | smarter `cd`                                                                | `cmd = "z"`                                  |
| `modern-aliases`                                                  | `ls` / `cat` / `find` → `eza` / `bat` / `fd`                                | `replace = [...]`                            |
| `colorized-man`                                                   | man pages through `bat`; plain `less` colours when `bat` is missing         | -                                            |
| `direnv`                                                          | per-directory environment from `.envrc`                                     | -                                            |
| `broot`                                                           | directory-tree TUI; `br` cd's into the directory you pick                   | `cmd = "br"`                                 |
| `mise`                                                            | runtime version manager, `mise activate` per prompt                         | -                                            |
| `starship`                                                        | prompt; seeds `~/.config/omnishell/starship.toml` once, never overwrites it | edit that file for prompt styling            |
| `root-loops`                                                      | OSC 4/10/11 palette push on shell start                                     | `appearance = "dark"`                        |
| `tmux`                                                            | installs tmux; optional auto-attach to a session on shell start             | `session = "default"`, `auto_attach = false` |

`zsh-edit-select` needs key bindings in the terminal. `omnishell apply` writes the Ghostty ones
to `~/.config/ghostty.local` (`terminal_ghostty = true`); restart Ghostty afterwards. That file loads
after the tracked keybinds, so `Cmd+A` / `Cmd+C` / `Cmd+X` / `Cmd+Z` act on the command line instead of
selecting or copying terminal text (`copy-on-select` still copies mouse selections). On macOS the mouse
selection needs the Accessibility permission: run `edit-select setup-ax`. The Linux Ghostty
bindings overlap with `keybinds-linux.conf` and are not verified.

`ble-sh` (bash autosuggestions and highlighting) is not enabled: omnishell rejects it together with `fzf`, which `navi` needs.

`starship`, `mise`, `tmux`, `direnv` and `broot` are **installed** by
`omnishell apply`, not by `bootstrap.sh`. Where the distro has no package,
`mise`, `starship` and `broot` come from a checksum-verified upstream release
binary:

| Architecture | Release binary | Built from source |
|:--|:--|:--|
| Linux x86_64, arm64 | `mise`, `starship`, `broot` | - |
| 32-bit ARM, armv7 (`armv7l`, `armv8l`) | `mise`, `starship` | `broot` |
| 32-bit ARM, armv6 (`armv6l`) | `starship` | `mise`, `broot` |
| any other CPU (riscv64, ...) | - | all three |

The source builds use `cargo`. That needs Rust 1.95 or newer for `mise` and
`starship` (1.85 for `broot`), which is newer than the distro `cargo`, plus `cmake`,
`pkg-config` and the OpenSSL headers. On those CPUs, on apt systems, `bootstrap.sh`
installs the build dependencies and a Rust toolchain via
[rustup](https://rustup.rs) (minimal profile, skipped when `cargo` is already recent
enough); x86_64 and arm64 machines get neither. A module that still can't be
installed is reported as *degraded*; the rest keeps working, and `bootstrap.sh` lists
every degraded module and its reason again at the end of the run.

Prompt styling is `~/.config/omnishell/starship.toml` (seeded once, then yours,
not tracked here); the `~/.tmux.conf` *file* is the `tmux/` stow package below.
`tmux`'s `auto_attach` is `false` here: tmux is installed and configured, but
shells start outside it. Flip it to `true` to attach to (or create) the
`default` session on every shell start.

### 4. Stow packages: standalone config files

`stow` symlinks these into `$HOME`, so **editing the file in the repo changes the
live config immediately** (you may still need to reload the target app). After
adding or removing files in a package, run `make restow`.

|    | Package    | Symlinks to                            | Contains                                                                                                                                          |
|:--:|------------|----------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------------------|
| 🐚 | `zsh/`     | `~/.zprofile`                          | login-shell `PATH` setup only; the `zshrc*.zsh` rc libraries in the same directory are **not** stowed (`sourced` instead, see above)              |
| 🌿 | `git/`     | `~/.config/git/{config,ignore}`        | aliases (`st`, `co`, `lg`, `coi` = fzf branch switch), `main` default branch, global ignore; **no identity** (see [Git identity](#-git-identity)) |
| 🪟 | `tmux/`    | `~/.tmux.conf`                         | prefix `C-a`, 1-based index, `\|` / `-` splits, mouse on, vi mode, Root-Loops-flavoured status bar (`prefix r` reloads; after changing `prefix` in the settings file, reload once with the old prefix or restart the server)                           |
| 🦇 | `bat/`     | `~/.config/bat/config`                 | `--theme="ansi"` so `bat` / `delta` / fzf previews inherit the terminal palette                                                                   |
| 👻 | `ghostty/` | `~/.config/ghostty/config` + `themes/` | primary terminal; `theme = light:rootloops-light,dark:rootloops-dark` follows the OS; platform keybinds (see below)                               |
| 📝 | `nvim/`    | `~/.config/nvim/`                      | opt-in: only stowed if the directory exists                                                                                                       |

Stow a subset with `cd ~/.dotfiles && stow git tmux`; add an extra terminal
package via `DOTFILES_TERMINALS="alacritty kitty" ./bootstrap.sh` or `terminals` in the
[settings file](#-settings-file).

Per-machine Ghostty overrides go in `~/.config/ghostty.local` (optional, outside
the stowed directory).

**Ghostty keybinds are platform-specific.** `bootstrap.sh` links
`~/.config/ghostty-keybinds.conf` to the file for the current system:

| System | File                                    | Scheme                                                                              |
|--------|-----------------------------------------|-------------------------------------------------------------------------------------|
| macOS  | `ghostty/.config/ghostty/keybinds-mac.conf`   | `super` (Cmd), Windows-style via Karabiner; Ghostty's defaults are cleared |
| other  | `ghostty/.config/ghostty/keybinds-linux.conf` | `ctrl+shift+X`; `ctrl+shift+alt+X` for the shifted variants; `f11` fullscreen |

Plain `ctrl+<letter>` stays with the shell (SIGINT, EOF, readline, fzf). Force a
scheme with `DOTFILES_GHOSTTY_KEYBINDS=mac|linux ./bootstrap.sh`. Both files bind
the same actions; `make test` fails when they drift apart.

### 5. Machine-specific & secrets: `~/.zshrc.local` / `~/.bashrc.local`

Sourced last by the `shell.d` marker block, **never version-controlled**:
per-host `PATH`, private tokens, work-only completions and aliases, one-off
overrides. Create it by hand; nothing generates it.

---

## 🎨 Colours: Root Loops

Terminal colours are defined **once**; everything else inherits the 16 ANSI
colours. See [`rootloops`](rootloops):

- [`rootloops/RECIPE`](rootloops/RECIPE): the canonical [rootloops.sh](https://rootloops.sh) recipe
- [`rootloops/palette.env`](rootloops/palette.env): the 16 colours + fg/bg, **the dark source of truth**
- [`rootloops/palette-light.env`](rootloops/palette-light.env): a light companion,
  derived from `palette.env` by `rootloops/derive-light.py` (rootloops.sh only
  makes dark schemes). Hand-tweak it freely; `apply.sh` won't overwrite it.

`rootloops/apply.sh` renders the **emulator** config that can't just inherit the
16 ANSI colours. The **OSC 4/10/11 palette push** to the running terminal is
omnishell's `root-loops` module (`appearance = "dark"` in `omnishell/config.toml`).

| Target                          | File                                                    | Notes                                                                                                                                                                                    |
|---------------------------------|---------------------------------------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| **Ghostty**                     | `ghostty/.config/ghostty/themes/rootloops-{dark,light}` | The config sets `theme = light:rootloops-light,dark:rootloops-dark`, so Ghostty follows the OS appearance.                                                                               |
| Any OSC-capable terminal        | omnishell `root-loops` module                           | Pushes the **dark** palette on shell start (tmux-aware): VTE/GNOME Terminal, kitty, alacritty, wezterm, foot, konsole, xterm, iTerm2, Linux console. Keep it in sync with `palette.env`. |
| GNOME Terminal (persistent)     | generated by `rootloops/gen-vte-terminal.sh`            | Writes the dark palette into the default GNOME Terminal profile via `gsettings`. Best-effort; run automatically by `apply.sh` on Linux.                                                  |
| macOS Terminal.app *(fallback)* | `rootloops/RootLoops.terminal`                          | Importable dark profile (`rootloops/gen-terminal-app.py`); `bootstrap.sh` imports it and sets it as default.                                                                             |
| `fzf` UI chrome                 | `shell.d/70-fzf-colors.sh`                              | dark; doesn't inherit ANSI cleanly                                                                                                                                                       |

Only Ghostty gets the light/dark pair; everything else uses the dark palette (they can't switch automatically anyway). `bat`, `tmux`, `git`/`delta` and
`starship` inherit ANSI, so they need no generated file.

**Change the theme:** edit `rootloops/RECIPE` + `rootloops/palette.env` (and
`palette-light.env` for light), run `make colors`, commit. On macOS re-import
`RootLoops.terminal`; on GNOME re-run `rootloops/apply.sh`.

---

## 🧪 Development

|    | Command           | What it does                                                                                   |
|:--:|-------------------|------------------------------------------------------------------------------------------------|
| 🔍 | `make lint`       | `bash -n` / `sh -n` / `zsh -n`, shellcheck (if installed), Python syntax, Terminal.app profile |
| 🧪 | `make test`       | `tests/test-*.sh` in a throwaway `$HOME` / `PATH`; safe to run on your own machine             |
| 📦 | `make stow-check` | dry-run stow against your real `$HOME` (reports conflicts, changes nothing)                    |
| ✅ | `make check`      | all three                                                                                      |

CI ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) runs `make lint test`
on Ubuntu and macOS, bootstraps a fresh Ubuntu runner twice and checks the
result with `tests/bootstrap-smoke.sh`, and scans the full history for secrets
with [gitleaks](https://github.com/gitleaks/gitleaks).

[`dependabot-review.yml`](.github/workflows/dependabot-review.yml) requests a
review from the repository owner on every Dependabot pull request.

> [!WARNING]
> `tests/bootstrap-smoke.sh` inspects the real `$HOME` after a full bootstrap.
> Run it only on a disposable machine or container.

### Layout

```text
bootstrap.sh              one-shot installer
config.toml.example       template for ~/.config/dotfiles/config.toml (all options, commented out)
lib/settings.sh           settings file parser, omnishell merge and migration (sourced by bootstrap.sh)
Makefile                  stow / colors / lint / test wrappers
omnishell/config.toml     version-controlled omnishell config
zsh/zshrc.zsh             rc library sourced by the generated ~/.zshrc (not stowed)
bash/bashrc.bash          rc library sourced by the generated ~/.bashrc (not stowed)
zsh/.zprofile             stowed
shell.d/*.sh              personal rc fragments (sourced after omnishell)
rootloops/                colour single source (palette.env) + emulator-theme generators
git/ tmux/ bat/ ghostty/  stow packages  →  ~/  and  ~/.config/
nvim/                     optional stow package (opt-in)
tests/                    test-*.sh (make test) + bootstrap-smoke.sh (CI)
```

### Notes

- The git config lives at `~/.config/git/config` (not `~/.gitconfig`). The
  `delta` paging config is `~/.gitconfig.delta`, which `bootstrap.sh` writes only
  when `delta` is installed. On Debian stable, `git-delta` lives in
  `bookworm-backports`, so without it that piece degrades gracefully instead of
  breaking `git`. `eza` (used by omnishell's `modern-aliases`) is installed as
  an upstream release binary where the distro has no package.
- `zsh/zshrc.zsh` and `shell.d/41-functions.sh` started from
  [hamvocke/dotfiles](https://github.com/hamvocke/dotfiles); the Ghostty cursor
  shader is [sahaj-b/ghostty-cursor-shaders](https://github.com/sahaj-b/ghostty-cursor-shaders)
  (MIT, notice kept in the file).

---

## 🤝 Contributing

Issues and pull requests are welcome. Run `make check` before opening a PR — CI
runs the same lint and tests (see [Development](#-development)).

---

## 📜 License

[MIT](LICENSE) for everything in this repo, except
`ghostty/.config/ghostty/shaders/cursor_warp.glsl`, which keeps its upstream
MIT notice.

<div align="center">
<sub>One palette, two shells, zero hand-edited rc files.</sub>
</div>
