# opencode, started with gglib's keys in its environment.
#
# ~/.config/opencode/opencode.json lists two gglib providers and reads their
# keys from these variables: this machine's proxy (127.0.0.1:8080) and a joined
# machine's proxy (127.0.0.1:8180, `gglib remote join`). gglib holds both keys
# and prints them on request, so neither is stored in a file or exported to
# every other program the shell starts. A key gglib does not hold stays empty,
# and that provider lists no models.
#
# opencode's background server reads the variables once, when it starts: after
# pairing with a machine, run `opencode service restart`.
function opencode --wraps opencode --description 'opencode with gglib keys'
    if command -q gglib
        set -fx GGLIB_PROXY_API_KEY (command gglib config reveal proxy-api-key 2>/dev/null)
        set -fx GGLIB_REMOTE_API_KEY (command gglib config reveal remote-pairing.api-key 2>/dev/null)
    end
    command opencode $argv
end
