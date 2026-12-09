# secret-prompt

A Claude Code plugin that lets Claude run admin (root) commands. You type your password in your system's own password popup. Claude never sees it.

## Why

Claude Code's shell has no terminal, so `sudo` fails straight away:

```
sudo: a terminal is required to read the password; either use the -S option to read from standard input or configure an askpass helper
```

Both suggestions in that message are risky. `-S` puts your password through Claude's logged input. An askpass helper hands a root password prompt to every program running as you. This plugin uses the OS's own admin dialog instead:

- **Linux:** `pkexec`, which shows the polkit password box.
- **macOS:** `osascript ... with administrator privileges`, the standard macOS admin dialog. **Not yet tested on a real Mac.**

## Install

In Claude Code:

```
/plugin marketplace add Ars-Paulina/secret-prompt
/plugin install secret-prompt@secret-prompt
```

## Use

- Ask Claude to do something that needs root. The `root` skill tells it to use `as-root` instead of sudo.
- Or run it yourself: `/secret-prompt:root apt update`.
- Claude runs `as-root <program> [args...]`, a password box appears, and the command runs once you answer.

## Requirements

- **Linux:** a desktop session, with `pkexec` (polkit) and a polkit authentication agent. GNOME, KDE, Cinnamon, MATE and XFCE start an agent by default.
- **macOS:** nothing extra.

## Good to know

- You enter your password for each call. Some Linux setups remember it for a few minutes; that's polkit's own setting.
- Commands run with a clean root environment. Exported variables aren't passed through.
- Arguments are passed as a list, never glued into a shell string. Quotes, `$` and `;` in them stay literal.
- On Linux, the polkit box names the program. Check it before you type your password, and click Cancel if you didn't expect it.

## Test

```
bash tests/as-root.test.sh
```

The tests stub `pkexec` and `osascript`, so nothing actually runs as root.

## License

MIT
