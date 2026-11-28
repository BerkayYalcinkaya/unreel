# BottomSheet

Every picker, list and secondary flow opens from the bottom.

- `surface-2`, top corners `radius-sheet`, side padding `space-5`, a 40×5 `line-strong` handle, title in `title` with a close (x) icon in `text-3`.
- Backdrop `dim`. Opens over `dur-base` with `ease-float`; closes with `ease-exit`. Swipe down to close.
- Controls inside use the raised versions: secondary buttons and chips on `surface-3`.
- Use for: style picker, share, report, comments, caption and hashtags on Release, the welcome gift (500 coins), sort/filter.
- Not for irreversible confirmations: those use ConfirmDialog.

**Prompt phrase:** "a dark bottom sheet with rounded top corners and a small handle, title 'Pick a style', a grid of image tiles with one outlined in apricot, and a full-width apricot button"
