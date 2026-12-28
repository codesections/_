# _::Text::Align

Provides an `align-columns` function that lines text up in columns.  It is intended for simple
tables in terminal output, such as a list of files or of a program's options.

`&align-columns` takes either a `Str` or a list of rows and returns a `Str`.  In a `Str`, each line
is a row and each word is a cell:

```raku
use _ <&align-columns>;

say align-columns "apples 5 fresh\nkiwis 12\nwatermelons 1 ripe";
# OUTPUT: «apples      5  fresh␤kiwis       12␤watermelons 1  ripe␤»
```

which prints

```text
apples      5  fresh
kiwis       12
watermelons 1  ripe
```

As that example shows, rows don't need to have the same number of cells.  Lines never end in
whitespace (nor does the returned `Str` end in a newline).

If you already have separate cells, pass a list of rows, each of which is a list of cells.  A cell
can be anything with a `.Str` method, and can contain spaces:

```raku
use _ <&align-columns>;

my @cities = ['New York', 8.5], ['Rome', 2.75];
say align-columns @cities, :justify<left right>;
# OUTPUT: «New York  8.5␤Rome     2.75␤»
```

(As always in Raku, a list with a _single_ row needs a trailing comma: `[<a b c>,]`.)

## Options

  * `:justify` is `left` (the default), `right`, or `center`.  Pass one value to use it for every
    column, or a list with a value for each column.  Any other value is an error, and so is a list
    with fewer values than there are columns.  If a cell can't be exactly in the center, it is one
    space closer to the left.
  * `:gap` is the number of spaces between columns (by default, 1).
  * `:separator` is the `Str` or `Regex` that separates the cells in a line (by default, any
    whitespace).  The whitespace around each cell is removed.  This option is only for a `Str`; a
    list of rows is already separated.

```raku
use _ <&align-columns>;

say align-columns "name | role\nAda | analyst\nGrace | admiral", :separator('|'), :gap(3), :justify<right left>;
# OUTPUT: « name   role␤  Ada   analyst␤Grace   admiral␤»
```

## Width

`&align-columns` measures cells by their estimated width on the screen, not by their number of
characters.  Thus, columns line up even when they contain flags or East Asian characters,
which are twice as wide as others:

```raku
use _ <&align-columns>;

say align-columns "東京 Tokyo\nRoma Rome\nBrno Brno";
# OUTPUT: «東京 Tokyo␤Roma Rome␤Brno Brno␤»
```

This is an estimate because the real width depends on the font.  Cells that contain newlines, tabs, or
terminal escape codes (such as colors) will not line up.
