# _::File::Temporary

Provides a `with-tempdir` function that makes a new, empty directory, passes it to a block, and
removes the directory and everything in it when the block ends.  It's meant for tests and for
scripts that need a place for files that nobody should find afterwards.

```raku
use _ <&with-tempdir>;

my $total = with-tempdir -> $dir {
    $dir.add('numbers.txt').spurt("1\n2\n3\n");
    $dir.add('numbers.txt').lines.sum
}
say $total; # OUTPUT: «6»
```

`&with-tempdir` returns the block's value.  The block gets the directory as an absolute `IO::Path`,
either in `$_` or in its parameter.  There's no separate function for a temporary file: make the
file in the directory.

The directory is removed however the block ends: when it returns, when it throws an exception,
when `return`, `last` or `next` leaves it, and when it calls `exit`.

```raku
use _ <&with-tempdir>;

my $dir;
try with-tempdir { $dir = $_; .add('notes').mkdir; die 'disk on fire' }
say "$!.message(); the directory is {$dir.e ?? 'still there' !! 'gone'}";
# OUTPUT: «disk on fire; the directory is gone»
```

The directory is made in `$*TMPDIR`, or in the directory that you pass as `:in`.  Its name is random
and begins with `tmp-`, or with your `:prefix`.  Only you can read it or write to it (except on
Windows and on file systems without Unix permissions, such as FAT).

## What gets deleted

Everything in the directory goes when the block ends, **including the contents of any file system
that's mounted inside it**.  Symbolic links are removed, but what they point to stays.

To keep some of the files, copy them somewhere else before the block ends.  You can also keep the
whole directory by renaming it, but only within the same file system: `/tmp` is often a separate one,
and then [`rename`](https://docs.raku.org/routine/rename) returns a `Failure` and the directory is
removed as usual.  So pass an `:in` that's on the file system where you want the directory to end up.

**Don't delete the directory and make another at the same path.**  `&with-tempdir` may not be able to
tell the two apart, and then it removes the new one with everything in it.

If the directory can't be removed, `&with-tempdir` throws.  If the block was already ending in some
other way, such as with an exception of its own, you get a line on `STDERR` instead.

## Signals

A signal such as Ctrl-C ends the program at once, and **the directory stays**.  To have Ctrl-C clean
up, let the signal set a variable that the block checks as it works:

<!-- doctest hidden => 'my @chapters = <one two three>; sub render($_) { .uc }' -->
```raku
use _ <&with-tempdir>;

my $interrupted = False;
signal(SIGINT).tap: { $interrupted = True };
with-tempdir -> $dir {
    for @chapters -> $chapter {
        last if $interrupted;
        $dir.add("$chapter.html").spurt: render($chapter)
    }
}
exit 130 if $interrupted;
```

Don't call `exit` in the signal handler.  It runs in another thread, so the directory would be removed
while the block is still writing to it, and might stay after all.

## Limits

  * If the block returns a lazy `Seq` that reads the directory, it's read only after the directory is
    gone, and you may get an empty list instead of an error.  End such a block with `.eager`.
  * In a shared directory like `/tmp`, another user who tries hard enough could slip something of
    theirs in under the name.  Where that matters, pass an `:in` that only you can write to.
