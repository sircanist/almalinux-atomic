# Put the tools from ~/.config/mise/config.toml on PATH
if command -v mise >/dev/null 2>&1; then
    eval "$(mise activate bash)"
fi
