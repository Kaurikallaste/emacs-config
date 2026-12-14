---
name: working-with-me
description: How the user wants Claude to work with them. Use at the start of any task, before changing files or config, before running anything that stops processes or deletes data, and when committing or explaining changes.
---

# Working with the user

## Asking and changing

- Only change config files (for example `~/.emacs.d`) when the user explicitly asks for a config change. A question like "can we do X?" is a question: answer it, propose the change, and ask before editing.
- Ask before stopping Emacs processes, closing buffers or frames, or deleting anything.
- If a request is ambiguous, ask a short clarifying question with concrete options instead of guessing. Answer what was asked, not a nearby question.

## Explaining

- The user is building up their Emacs setup step by step. Explain changes in plain terms: what changed, what it does for them, and how to use it.
- Keep answers short and concrete. Show the key or command to press.

## Testing and committing

- Test before reporting: batch-load the config and/or reload it in the running Emacs. Say plainly what was tested and what was not.
- Commit changes to the repo with clear messages, one change per commit.
