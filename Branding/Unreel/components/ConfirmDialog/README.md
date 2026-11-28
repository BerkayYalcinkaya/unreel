# ConfirmDialog

A centered dialog for critical, irreversible decisions only.

- `surface-2`, `radius-sheet` on all corners, `space-6` padding, 28px from the screen sides, centered vertically; backdrop `dim`.
- A 52px icon disc (danger at 14% with a `danger` icon) for destructive actions, title in `title`, one or two lines of `body` `text-2`, then two 48px buttons side by side: safe choice left (secondary, surface-3), destructive right (danger).
- Use for: delete video, delete account, sign out, block a user, discard an unsaved prompt.
- Everything else (choices, pickers, info) is a BottomSheet.
- Copy: ask a question in the title, explain the consequence plainly, keep it plain, no jokes; buttons name the action (Delete, Keep it), never Yes/No/OK.

**Prompt phrase:** "a centered dark rounded dialog with a red trash icon in a soft circle, title 'Delete this reel?', a short grey explanation and two buttons 'Keep it' (dark) and 'Delete' (coral red)"
