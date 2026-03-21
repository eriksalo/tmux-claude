---
name: lint
description: Run shellcheck on all bash scripts in the project. Use when reviewing code quality or before committing changes.
---

Run shellcheck on all bash scripts in the project:

```bash
shellcheck scripts/*.sh claude.tmux
```

Fix any issues found. If shellcheck is not installed, tell the user to install it (`brew install shellcheck` on macOS).
