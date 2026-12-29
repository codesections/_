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
indentation of a bulleted/numbered list.  Each item of a list is a paragraph of its own:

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

## Options

`&paragraphs` accepts a `Str`, an `IO::Path` (with an optional `:enc`) or an open `IO::Handle` (with
an optional `:close`).  Unlike `lines`, it reads a file all at once.

`:limit` is the maximum number of paragraphs to return.

By default, the whitespace between paragraphs is removed, and so is the indentation of a first line
(but not that of a list item, which shows how deep the item is).  With `:!chomp`, everything is
kept, so joining the paragraphs gives back the original text.  (A file's `\r\n` line endings become
`\n`, as with `slurp`.)

<!-- doctest hidden => 'use _;' -->
```raku
my $text = "    One\nparagraph.\n    Another.\n";

say paragraphs($text).raku;                   # OUTPUT: «("One\nparagraph.", "Another.").Seq»
say paragraphs($text, :!chomp).join eq $text; # OUTPUT: «True»
```

## Limits

`&paragraphs` only looks at how lines begin, so it can guess wrong:

  * Any line that begins with `-`, `+`, `*` or a number of one or two digits and a `.` starts a list
    item, even if it is prose that happens to continue with `-5 degrees`.
  * Text directly after an unindented list becomes part of the last item, unless there is a blank
    line between them.
  * An indented block, such as code, is split up: each line that is indented at least as far as the
    paragraph's first line starts a new paragraph.
