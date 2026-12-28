# Text::Wrap

This module exports a single function, `wrap-words`, which wraps text
to a specified line length based on a simple greedy algorithm, and is
intended to be used to format simple text for terminal output (e.g.,
error messages or human-readable output for CLI programs.)  In
particular, it is designed to provide an alternative to Rakudo's
[`Str.naive-word-wrapper`](https://github.com/rakudo/rakudo/blob/master/src/core.c/Str.pm6#L3614-L3659),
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

## Options

### `:length`

The maximum width of a line (default: 80), including any indentation or prefix.

<!-- doctest hidden => 'use _;' -->
```raku
say wrap-words("The quick brown fox jumps over the lazy dog", :length(20));
# OUTPUT: «The quick brown fox␤jumps over the lazy␤dog»
```

A word that is wider than `:length` is never split; it goes on a line of its own.

<!-- doctest hidden => 'use _;' -->
```raku
say wrap-words("See https://docs.raku.org/type/Str for more", :length(12));
# OUTPUT: «See␤https://docs.raku.org/type/Str␤for more»
```

Characters that are two columns wide in a terminal, such as 日 or a flag, count as two (in practice,
this depends on the font).

<!-- doctest hidden => 'use _;' -->
```raku
say wrap-words("日月 星辰 泰然", :length(10));   # OUTPUT: «日月 星辰␤泰然»
```

### `:indent` and `:prefix`

`:indent` is the number of spaces to put before each line, and `:prefix` is a string to put there
instead.  (You can't use both.)  They are added to any indentation that the text already has.  Blank
lines stay blank.

<!-- doctest hidden => 'use _;' -->
```raku
my $text = "The quick brown fox␤␤jumps over the lazy dog".trans('␤' => "\n");

say wrap-words($text, :length(16), :indent(4));
# OUTPUT: «    The quick␤    brown fox␤␤    jumps over␤    the lazy dog»

say wrap-words($text, :length(16), :prefix('# '));
# OUTPUT: «# The quick␤# brown fox␤␤# jumps over the␤# lazy dog»
```

## Modes

`wrap-words` can treat the line breaks that are already in the text in three ways.  You can select
one of them by passing the corresponding named argument; passing more than one is an error.

  * `:keep-paragraphs` (the default) keeps the breaks between paragraphs, but fully reflows each
    paragraph.  Paragraphs are detected by
    [`Text::Paragraphs`](https://github.com/codesections/_/blob/main/lib/Text/Paragraphs/README.md):
    they are separated by a blank line or by indentation, and each item of a bulleted or numbered
    list is a paragraph too.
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

As this shows, the lines of a paragraph after its first are indented like its second line was; if it
had only one line, they are indented like that one.  This does not apply to `:reflow-all`, which
removes the indentation of every line.

## Limits

  * Blank lines at the start of the text are removed; a newline at its end is kept.
  * A tab counts as one column.
  * Text that is written without spaces, such as Chinese, counts as one long word.
  * A non-breaking space is treated like any other space.
