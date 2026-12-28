# _::Text::Wrap

This module exports a single function, `wrap-words`, which wraps text
to a specified line length based on a simple greedy algorithm, and is
intended to be used to format simple text for terminal output (e.g.,
error messages or human-readable output for CLI programs.)  In
particular, it is designed to provide an alternative to Rakudo's
[`Str.naive-word-wrapper`](https://github.com/rakudo/rakudo/blob/2026.11/src/core.c/Str.rakumod#L3929),
a method that is marked as an `implementation-detail` and thus
generally should not be relied on in production code.

`wrap-words` is designed to do what you (probably) mean if given
nothing but the text you want wrapped, which it will by default wrap to
a width of 80 characters.

```raku
use _ <&wrap-words>;

say wrap-words("The quick brown fox jumps over the lazy dog, which does not seem to mind being jumped over.");
# OUTPUT: «The quick brown fox jumps over the lazy dog, which does not seem to mind being␤jumped over.»
```

## Modes

`wrap-words` can treat the line breaks that are already in the text in three ways:

  * `:keep-paragraphs` (the default) keeps the breaks between paragraphs, but fully reflows each
    paragraph.  Each item of a bulleted or numbered list counts as a paragraph; see
    [`_::Text::Paragraphs`](https://github.com/codesections/_/blob/main/lib/Text/Paragraphs/README.md)
    for the details.
  * `:keep-newlines` does not remove any of the line breaks in the text; all it does is wrap lines
    that are longer than the maximum line length.
  * `:reflow-all` removes all line breaks in the text and reflows it as a single block (this is the
    most direct equivalent to `.naive-word-wrapper`).

<!-- doctest hidden => 'use _;' -->
```raku
my $text = q:to/END/;
    Things
    to do:
      * buy milk and
        eggs
      * sleep
    END

say wrap-words($text, :length(14));
# OUTPUT: «Things to do:␤  * buy milk␤    and eggs␤  * sleep»

say wrap-words($text, :length(14), :keep-newlines);
# OUTPUT: «Things␤to do:␤  * buy milk␤  and␤    eggs␤  * sleep»

say wrap-words($text, :length(14), :reflow-all);
# OUTPUT: «Things to do:␤* buy milk and␤eggs * sleep»
```

In the default mode, wrapped lines are indented like the paragraph's second line.  If it has only one
line, they are indented like that one, so the rest of a one-line list item ends up under its bullet.

## Options

  * `:length` is the maximum width of a line (default: 80), including any indentation or prefix.  A
    longer word, such as a URL, is not split.
  * `:indent` is the number of spaces to put before each line.
  * `:prefix` is a string to put before each line instead.  Blank lines don't get one.

<!-- doctest hidden => 'use _;' -->
```raku
say wrap-words("The quick brown fox jumps over the lazy dog", :length(20), :prefix('# '));
# OUTPUT: «# The quick brown␤# fox jumps over the␤# lazy dog»
```

## Limits

  * Terminal escape codes count towards the width, so colored text wraps too early.  A tab counts as
    one column.
  * Lines break only at whitespace, so Chinese or Japanese text without spaces is not wrapped.  A
    non-breaking space doesn't prevent a break.
  * A line of prose that happens to begin with `-`, `+`, `*` or a number like `12.` looks like a list
    item, so by default it isn't joined to the line before it.
  * Blank lines at the start of the text are removed, even with `:keep-newlines`.
