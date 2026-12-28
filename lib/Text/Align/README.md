# _::Text::Align

Provides an `align-columns` function that lines text up in columns.  It is intended for simple
tables in terminal output, such as a list of files or of a program's options.

```raku
use _ <&align-columns>;

my %options = '--help' => 'Print this message', '--length' => 'Maximum width of a line';
say align-columns %options.sort.map(*.kv), :gap(2);
# OUTPUT: «--help    Print this message␤»
# OUTPUT: «--length  Maximum width of a line␤»
```

`&align-columns` takes a list of rows, each of which is a list of cells, and returns a `Str`.  It
also takes a `Str`, in which each line is a row and each word is a cell:

```raku
use _ <&align-columns>;

say align-columns "apples 5 fresh\nkiwis 12\nwatermelons 1 ripe";
# OUTPUT: «apples      5  fresh␤kiwis       12␤watermelons 1  ripe␤»
```

## Options

  * `:gap` is the number of spaces between columns (default: 1).
  * `:justify` is `left` (the default), `right`, or `center`, or a list with one of these for each
    column.
  * `:separator` is the `Str` or `Regex` that separates the cells of a `Str` (default: any
    whitespace).  You need it if cells contain spaces or are empty, as in tab-separated text.

```raku
use _ <&align-columns>;

say align-columns "New York\t8.5\nRome\t12.75", :separator("\t"), :justify<left right>;
# OUTPUT: «New York   8.5␤Rome     12.75␤»
```

## Limits

`&align-columns` estimates how wide each cell is on the screen, so columns line up even when they
contain emoji or East Asian characters (if the font cooperates).  Cells that contain newlines, tabs,
or terminal escape codes (such as colors) will not line up.
