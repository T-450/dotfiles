# CLAUDE.md

@AGENTS.md

## Free resources

Always kill hanging, stale, unused or temporary runners to free their resources and memory: an
orphaned nested or headless `niri` (parent PID 1; do not quit the user's session: a clean quit
stops the hold unit and then `graphical-session.target`), a leftover qemu or
`desktop-vm` guest (`desktop-vm down`), an fzf/test process you started, a background job that has
done its work. Check `ps` and `free -h` before starting a VM: desktop-vm and CI guests need 6 GB.
Never kill the user's apps, the live `niri`, `runner-up.service`, or another live Claude session's
processes (its MCP servers have a running `claude` parent).
