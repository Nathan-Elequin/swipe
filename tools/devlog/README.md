# Devlog drafts

1. Write the "What's new" note in `data/whats-new.json` as usual, then run `py tools/devlog/make_devlog.py` (add a note's id for an older one, or `--all`).
2. Open the draft it names in `playtest/itch/devlog/` and fill in every `____`: one reason per change, what you learned, one question for readers.
3. Delete the DRAFT line at the top and paste the rest into a new devlog post on itch. The tool never posts anything itself.
4. To have blanks filled for you next time, add `why`, `learned`, `ask` or `because_of_feedback` to the note (the game ignores them) or to `playtest/itch/devlog/notes-extra.json`; the top of `make_devlog.py` shows the shapes.
5. Running it again never replaces a draft you have typed in (`--force` does). Check the tool with `py tools/devlog/test_make_devlog.py`.
