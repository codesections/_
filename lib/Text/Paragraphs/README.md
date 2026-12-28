# _::Text::Paragraphs

Provides a `paragraphs` function analogous to Raku’s `lines`.  This function splits a `Str` or the
contents of a file into paragraphs.

```raku
use _ <&paragraphs>;

my $text = "One paragraph\nof two lines.\n\nAnother one.\n";
.raku.say for paragraphs($text);
# OUTPUT: «"One paragraph\nof two lines."␤"Another one."»
```

It can detect two types of paragraphs.  The first type is a sequence of lines separated by blank
lines.  For example, this text is formatted as three paragraphs of this type:

```text
We do not all have to write like Faulkner, or program like Dijkstra. I
will gladly tell people what my programming style is, and I will even
tell them where I think their own style is unclear or makes me jump
through mental hoops.

But I do this as a fellow programmer, not as the Perl god. Some
language designers hope to enforce style through various typographical
means such as forcing (more or less) one statement per line.

This is all very well for poetry, but I don't think I want to force
everyone to write poetry in Perl. Such stylistic limits should be
self-imposed, or at most policed by consensus among your buddies.
```

The second type of paragraph it can detect is indicated by an indented
first line.  Here's that same text (again as three paragraphs)
formatted in that style:

```text
    We do not all have to write like Faulkner, or program like Dijkstra. I
will gladly tell people what my programming style is, and I will even
tell them where I think their own style is unclear or makes me jump
through mental hoops.
    But I do this as a fellow programmer, not as the Perl god. Some
language designers hope to enforce style through various typographical
means such as forcing (more or less) one statement per line.
    This is all very well for poetry, but I don't think I want to force
everyone to write poetry in Perl. Such stylistic limits should be
self-imposed, or at most policed by consensus among your buddies.
```

`&paragraphs` can distinguish between initial indentation that indicates a paragraph and the
indentation of a bulleted/numbered list.  Each item of a list is a paragraph of its own (whether or
not the list is indented), which includes any following lines that are indented no further than the
item's text.  An item starts with `-`, `+`, `*`, or a number of one or two digits and a `.`

<!-- doctest hidden => 'use _;' -->
```raku
my $books = q:to/END/;
    Some books:
      * Learning Raku,
        by brian d foy
      * Raku Fundamentals, by Moritz Lenz
    There are more.
    END

.raku.say for paragraphs($books);
# OUTPUT: «"Some books:"␤"  * Learning Raku,\n    by brian d foy"␤»
# OUTPUT: «"  * Raku Fundamentals, by Moritz Lenz"␤"There are more."»
```

## Input

`&paragraphs` accepts a `Str` (or anything else that is `Cool`), an `IO::Path`, or an open
`IO::Handle`.  With a path you can pass the file's encoding as `:enc` (default: `utf8`); with a handle
you can pass `:close` to close it afterwards.  Files are read all at once, and (as with `slurp`)
their `\r\n` line endings become `\n`.

<!-- doctest hidden => 'my $file = $*TMPDIR.add("lowbar-readme-$*PID.txt"); $file.spurt("One\n\nTwo\n"); END $file.unlink; use _;' -->
```raku
say paragraphs($file);                     # OUTPUT: «(One Two)»
say paragraphs($file, :enc<latin-1>);      # OUTPUT: «(One Two)»
say paragraphs($file.open, :close);        # OUTPUT: «(One Two)»
```

## Options

`:limit` is the maximum number of paragraphs to return.

<!-- doctest hidden => 'use _;' -->
```raku
say paragraphs("One\n\nTwo\n\nThree", :limit(2));   # OUTPUT: «(One Two)»
```

By default, the whitespace that separates paragraphs is removed: blank lines, trailing whitespace, and
the indentation of a paragraph's first line (except in a list, where it shows how deep the item is).
With `:!chomp`, everything is kept, so joining the paragraphs gives back the original text.

<!-- doctest hidden => 'use _;' -->
```raku
my $text = "  One\n  Two\n\nThree\n";

say paragraphs($text).raku;                   # OUTPUT: «("One", "Two", "Three").Seq»
say paragraphs($text, :!chomp).raku;          # OUTPUT: «("  One\n", "  Two\n\n", "Three\n").Seq»
say paragraphs($text, :!chomp).join eq $text; # OUTPUT: «True»
```
