---
name: root
description: Run a command as root (administrator) when it needs admin rights. Use instead of sudo, which fails in Claude Code because the shell has no terminal ("a terminal is required to read the password"). The user types their password in a system popup.
argument-hint: <command> [args...]
---

Run the command as root with the `as-root` helper (on PATH while this plugin is enabled):

```
as-root <program> [args...]
```

Rules:
- If invoked with arguments, run exactly: `as-root $ARGUMENTS`
- Pass the program and its arguments directly. Don't prefix with sudo, and don't wrap it in `sh -c`. For a pipeline or redirect that needs root, run `as-root sh -c '<script>'` and tell the user, because the popup will then only show `sh`.
- Before running, tell the user a password box will appear and which command it is for. The command waits until they answer.
- Each call asks for the password again. Batch related root steps into as few calls as is sensible.
- Exit 126 means the user closed the box or typed a wrong password: don't retry on your own, ask them.
- The command runs with a clean environment and as root, so files it creates belong to root.
- Never ask the user to type their password into the chat.
