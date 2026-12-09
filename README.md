# Dotfiles

GNU Stow packages with XDG paths, so config is tracked in git while secrets and app data stay local.
Bootstrap is driven by [just](https://github.com/casey/just). CLI dev tools are pinned and installed by
[mise](https://mise.jdx.dev). Pinned versions are kept fresh by [Renovate](https://docs.renovatebot.com).

Supported platforms: macOS, Ubuntu/Debian, Arch/CachyOS.

## Layout

- `<package>/` — a stow package. Files sit in their real `$HOME`-relative shape (e.g. `nvim/.config/nvim/`).
- `modules/<tool>/mod.just` — install/init recipes for one tool.
- `lib/` — helpers sourced by recipes: `detect.sh` (OS + package manager), `paths.sh` (OS-dependent
  targets), `backup.sh` (a backup name that is not taken), `stow-safe.sh` (stow with conflict backup).
- `packages` in `Justfile` — the single list of stow packages, used by `stow-all` and `check`.

Stow always targets `$HOME` explicitly, so the clone can live anywhere; `~/.dotfiles` is just the
convention used below. It links files only, never whole directories (`--no-folding`), so nothing a
program writes under `~/.config` or `~/.local` ends up in the repo.

Adding a stow-only tool: create the package folder and add its name to `packages`.
Adding a tool that needs installing: also add `modules/<tool>/mod.just` and a `mod` line in `Justfile`.

## Stow packages

| Package | Symlinks into |
|---|---|
| `shell` | `~/.config/shell/{aliases.sh,env.sh}`, `~/.local/bin/{podman-stack,pgup,myup,dbdown,nbup,nbdown}` |
| `bash` | `~/.bashrc`, `~/.bash_profile` |
| `zsh` | `~/.zshrc` |
| `fish` | `~/.config/fish/config.fish`, `~/.config/fish/functions/` (greeting, window title, and the `opencode` wrapper) |
| `fastfetch` | `~/.config/fastfetch/config.jsonc` (layout of the fish greeting) |
| `git` | `~/.gitconfig` (identity lives in untracked `~/.gitconfig-local`) |
| `direnv` | `~/.config/direnv/direnvrc` |
| `mise` | `~/.config/mise/config.toml` |
| `nvim` | `~/.config/nvim/` |
| `dev-db` | `~/.config/dev-db/compose.yml` |
| `jupyter` | `~/.config/jupyter/{Containerfile,compose.yml,compose.uninotes.yml,environment.yml}` |
| `claude` | `~/.claude/skills/{design,issue}/SKILL.md` (`/design <number>`: agree a solution for an issue; `/issue <number>`: work an issue by the house contribution rules) |
| `opencode` | `~/.config/opencode/opencode.json` (gglib's models, from this machine and from a joined one, as the only models opencode offers) |
| `vscode` (desktop tier; source `vscode/agents/`) | macOS: `~/Library/Application Support/Code/User/prompts/*.agent.md`<br>Linux: `${XDG_CONFIG_HOME:-~/.config}/Code/User/prompts/*.agent.md` |

`~/.bashrc` and `~/.zshrc` are thin: prompt, history, completion. Everything shared (PATH, conda,
direnv, mise) is in `~/.config/shell/env.sh`. Fish has the same logic in its own syntax.

### opencode and gglib

`opencode.json` lists two gglib providers, and a plugin asks each for its models when opencode starts:
`gglib` is this machine's proxy (`127.0.0.1:8080`) and `gglib-remote` is a joined machine's
(`127.0.0.1:8180`, after `gglib remote join --port 8180`). One that is not running, not joined or
holds no models lists nothing. Image models are left out by name (`Image`, `FLUX`).

Each model runs the way gglib has it set up. Its context size is read from gglib's model list (the
plugin's `gproxy` format reads the same `context_window` field gglib sends). opencode sends no
temperature or other sampling value, so gglib's own apply; the one value it does send is a
32,000-token cap on a reply. gglib reports the size a model is running at only once it is loaded, and
the model's full size before that: `/models-discovery-refresh` in opencode reads the list again.

No other provider is offered: a `provider.use` policy denies all but these two, so opencode's own
hosted models stay out of the picker. To use another provider on one machine, allow it there.

Both proxies want a key. gglib holds the keys, so the `opencode` shell function (in `env.sh` for
bash and zsh, `functions/opencode.fish` for fish) reads them with `gglib config reveal` and passes
them to opencode alone. opencode's background server reads them once, when it starts: after pairing
with a machine, run `opencode service restart`.

## Tracked vs local

Tracked: compose/config files, shell configs, editor config, the Neovim plugin lock file.

Local only (never tracked):

- `~/.config/dotfiles/profile` — which tiers this machine gets (written by `just profile`)
- `~/.config/mise/conf.d/local.toml` — per-machine mise tools such as Ruby (written by `just profile`)
- `~/.gitconfig-local` — git identity (written by `just git::init`)
- Runtime data under `~/.local/share/`: `dev-db/{postgres,mysql}`,
  `jupyter/{notebooks,conda-envs}`. Created on demand by the `podman-stack` helper.

## Bootstrap

1. Install `git`, `stow`, and `just` (1.31 or newer, for modules):

   **Arch/CachyOS:** `sudo pacman -S just stow git` (plus `paru` or `yay` for AUR packages)
   **macOS:** `brew install just stow git`
   **Ubuntu/Debian:** `sudo apt install stow git`, then the packaged `just` is too old, so:
   `curl --proto '=https' --tlsv1.2 -sSf https://just.systems/install.sh | bash -s -- --to ~/.local/bin`

2. Clone:

       git clone https://github.com/mmogr/dotfiles.git ~/.dotfiles

3. Run setup:

       cd ~/.dotfiles
       just setup

   The first run asks three questions and saves the answers to `~/.config/dotfiles/profile`.
   Every later run is silent and safe to repeat. With no terminal attached (CI, piped) it
   installs the core tier only. Change the answers any time with `just profile`.

### Tiers

| Tier | Always? | Installs |
|---|---|---|
| core | yes | fish, zsh, conda, mise + its tools (node, gh, lazygit, direnv, neovim), Rust via rustup, git identity |
| Ruby | asked | `ruby = "3"` via mise (compiled from source, several minutes) |
| desktop | asked | VS Code (+ agent files), Zed, JetBrains Toolbox |
| containers | asked | podman (+ rootless socket, or a podman machine on macOS), JupyterLab image build (~15 min first time) |

Each tier is also a recipe: `just setup-core`, `just setup-desktop`, `just setup-containers`.

## Tools managed by mise

`mise/.config/mise/config.toml` sets node, gh, lazygit, direnv, and neovim for every platform:
exact versions, except node (pinned to a major). This replaces per-distro
package names and keeps Neovim current on Ubuntu,
whose packaged version is too old for the `vim.pack`-based config in `nvim/`.

- `just mise::install` — install mise (if missing) and every pinned tool
- `just mise::outdated` — see what has newer releases
- `just mise::upgrade` — upgrade within the pins; Renovate PRs move the pins themselves

Neovim must be 0.12 or newer. If a release ever lags behind what `init.lua` needs, set
`"aqua:neovim/neovim" = "nightly"` in the mise config.

A project's `.nvmrc` or `.node-version` decides its Node, so a repo that pins Node 24 gets 24
there and the config's version everywhere else. `mise install` in that project fetches it.

Shells, podman, conda, and GUI apps stay with the system package manager.

## Rust

Rust is installed by rustup, not mise, so a project's `rust-toolchain.toml` decides which toolchain
runs there. As a mise tool it exported `RUSTUP_TOOLCHAIN` in every shell, which overrides that file,
and every binary in `~/.cargo/bin` got a mise shim that failed once the binary was removed.

- `just rust::install` — install rustup and the stable toolchain if missing. On a machine set up
  while mise managed Rust, it also removes mise's link to rustup's binaries (`~/.cargo/bin`, or a
  package manager's rustup) and the shims made from it. Run it once on each such machine after
  pulling, then restart the shell. Where rustup came from Homebrew or pacman, the recipe still
  installs one into `~/.cargo/bin`, since that is the directory the shell configs put on PATH; the
  two share `~/.rustup`.
- `just rust::upgrade` — update rustup and the stable toolchain

## Daily commands

Databases on demand: `pgup` (Postgres), `myup` (MySQL), `dbdown` (stop both)
JupyterLab (Python, Rust, Java, SQL, SoS; Quarto + TinyTeX): `nbup` / `nbdown` / `nblog`,
`just jupyter::build` after changing the Containerfile or `environment.yml`

All of these wrap `podman-stack <dev-db|jupyter> <compose args>`, which starts the
podman socket on Linux or the podman machine on macOS, creates the data directories, and mounts
`~/.local/src/uninotes` into JupyterLab on machines that have it.

On macOS the `*down` commands also stop the podman machine once no container is left running, and
do nothing if it is already stopped. `PODMAN_STACK_KEEP_MACHINE=1` keeps it up — use it for a
`*down` while `just jupyter::build` is running, because a build does not count as a running
container.

Every service binds to `127.0.0.1` only. Jupyter runs without a token and the databases with
default passwords, so nothing is reachable from the network.

In any notebook, connect to dev-db with two lines:

    %load_ext sql
    %sql $POSTGRES_URL   # or $MYSQL_URL or $SQLITE_URL

JupyterLab serves at http://localhost:8890.

## Keeping versions fresh

Every pin in this repo is watched by Renovate: compose image tags, the Containerfile build args
(`JJAVA_VERSION`, `EVCXR_VERSION`, `QUARTO_VERSION`), the Jupyter base image digest, the mise tool
versions, and GitHub Actions. Config is in `renovate.json`: one grouped PR per week for minor and
patch bumps, separate PRs for majors, releases must be at least three days old.

One-time setup: install the [Renovate GitHub app](https://github.com/apps/renovate) on this
repo. It opens an onboarding PR and a "Dependency Dashboard" issue listing everything it tracks.

Neovim plugins are the exception: `nvim/.config/nvim/nvim-pack-lock.json` is updated from inside
Neovim with `:lua vim.pack.update()` and committed like any other change.

## Verify

    just check

Confirms the repo is clean and every stow package (plus the VS Code agents, once the desktop tier
is installed) is correctly linked. CI runs the same check on Ubuntu and macOS, plus shellcheck, a
fish syntax check, a mise install of the pinned tools, a Rust install that has to take Rust back
from mise, and a first start of Neovim that installs every plugin at its pinned revision and must
report no errors.

## VS Code Rust tasks

`vscode/tasks/rust-tasks.json` is a per-project template, not stowed. Copy it into a Rust
project as `.vscode/tasks.json` for build, test, clippy, and format tasks.
