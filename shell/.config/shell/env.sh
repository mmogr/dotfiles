# ~/.config/shell/env.sh — environment shared by bash and zsh (fish has its own
# config.fish). Sourced from ~/.bashrc and ~/.zshrc; keep it POSIX.
#
# Order matters: PATH, then conda, then direnv (so .envrc conda activations see
# an initialised conda), then mise last.

if [ -n "$ZSH_VERSION" ]; then
    __shell=zsh
else
    __shell=bash
fi

# PATH — local tools (mise, scripts) and cargo binaries
[ -d "$HOME/.local/bin" ] && export PATH="$HOME/.local/bin:$PATH"
[ -d "$HOME/.cargo/bin" ] && export PATH="$HOME/.cargo/bin:$PATH"

# >>> conda initialize >>>
# Tries AUR path (/opt/miniconda3) first, then manual install fallback
for __conda_prefix in /opt/miniconda3 "$HOME/.local/share/miniconda3"; do
    if [ -x "$__conda_prefix/bin/conda" ]; then
        __conda_setup="$("$__conda_prefix/bin/conda" "shell.$__shell" 'hook' 2>/dev/null)"
        if [ $? -eq 0 ]; then
            eval "$__conda_setup"
        elif [ -f "$__conda_prefix/etc/profile.d/conda.sh" ]; then
            . "$__conda_prefix/etc/profile.d/conda.sh"
        else
            export PATH="$__conda_prefix/bin:$PATH"
        fi
        break
    fi
done
unset __conda_setup __conda_prefix
# <<< conda initialize <<<

# direnv — per-directory env var loading. direnv is installed by mise, whose
# own PATH hook only runs at the first prompt, so resolve it through mise when
# it is not on PATH yet.
if command -v direnv > /dev/null 2>&1; then
    eval "$(direnv hook "$__shell")"
elif [ -x "$HOME/.local/bin/mise" ] && __direnv=$("$HOME/.local/bin/mise" which direnv 2>/dev/null); then
    eval "$("$__direnv" hook "$__shell")"
fi
unset __direnv

# mise — tool version manager (node, gh, lazygit, neovim, ...)
[ -x "$HOME/.local/bin/mise" ] && eval "$("$HOME/.local/bin/mise" activate "$__shell")"

unset __shell

# opencode, started with gglib's keys in its environment.
# ~/.config/opencode/opencode.json lists two gglib providers and reads their
# keys from these variables: this machine's proxy (127.0.0.1:8080) and a joined
# machine's proxy (127.0.0.1:8180, `gglib remote join`). gglib holds both keys
# and prints them on request, so neither is stored in a file or exported to
# every other program the shell starts. A key gglib does not hold stays empty,
# and that provider lists no models.
# opencode's background server reads the variables once, when it starts: after
# pairing with a machine, run `opencode service restart`.
opencode() {
    if command -v gglib > /dev/null 2>&1; then
        GGLIB_PROXY_API_KEY="$(command gglib config reveal proxy-api-key 2>/dev/null)" \
        GGLIB_REMOTE_API_KEY="$(command gglib config reveal remote-pairing.api-key 2>/dev/null)" \
            command opencode "$@"
    else
        command opencode "$@"
    fi
}
