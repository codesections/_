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
when `return`, `last` or `next` leaves it, and when the program calls `exit`.

```raku
use _ <&with-tempdir>;

my $dir;
try with-tempdir { $dir = $_; .add('notes').mkdir; die 'disk on fire' }
say "$!.message(); the directory is {$dir.e ?? 'still there' !! 'gone'}";
# OUTPUT: «disk on fire; the directory is gone»
```

## Options

| Option    | Default    | Meaning                                                                    |
|-----------|------------|----------------------------------------------------------------------------|
| `:prefix` | `tmp-`     | what the directory's name begins with; 16 random letters and digits follow |
| `:in`     | `$*TMPDIR` | the directory to make it in, which must exist                              |

The prefix may contain letters, digits, `_`, `.` and `-`, or be empty.

```raku
use _ <&with-tempdir>;

say with-tempdir({ .basename.substr(0, 6) ~ '…' }, :prefix<build->); # OUTPUT: «build-…»
```

## What it promises

  * **The directory is new.**  `&with-tempdir` never uses a directory that was already there: if
    something has the name, it throws.  On Linux, macOS and other Unix-like systems, the directory
    is created so that only you can read it or write to it (mode `0700`).
  * **Links are removed, not followed.**  If the block puts a symbolic link (or, on Windows, a
    junction) in the directory, the link goes and what it points to stays.
  * **Nothing else is removed.**  `&with-tempdir` remembers the directory that it made, by its full
    path, so it doesn't matter if the block changes `$*CWD`.  If the block has removed the directory
    itself, or renamed it (which is how to keep one), there's nothing left to do.  If something else
    is at the path by then – even another directory – `&with-tempdir` leaves that alone, and
    treats it as a directory that it couldn't remove.
  * **Trouble with the removal doesn't hide the block's own error.**  If the block ran to its end
    and the directory can't be removed, `&with-tempdir` throws (and the block's value is lost).  If
    the block ended in any other way, it prints one line to `STDERR` instead, and the block's
    exception is the one that you get.

## Signals

A signal such as Ctrl-C ends the program at once, and **the directory stays**.  It also stays when
the program crashes or is killed.  To have Ctrl-C clean up, turn it into an `exit`:

```raku
use _ <&with-tempdir>;

signal(SIGINT).tap: { exit 130 };
with-tempdir { say 'Ctrl-C at this point would remove the directory' }
# OUTPUT: «Ctrl-C at this point would remove the directory»
```

## Limits

  * If the block returns a lazy `Seq` that reads files in the directory, the `Seq`'s code runs only
    after the directory is gone.  End such a block with `.eager`.
  * Rakudo can't create a directory _only if nothing has its name_.  So `&with-tempdir` looks before
    it creates the directory, and makes sure afterwards that the directory is its own; and its
    random names aren't made to withstand someone who tries to guess them.  That's enough against
    accidents, and it makes it hard (but not impossible) for another user of a shared directory
    like `/tmp` to slip something of theirs under the name.  Where that matters, pass an `:in` that
    only you can write to.
  * Windows, and file systems that keep no modes (such as FAT), give the directory whatever access
    the directory around it has.
  * While the directory is being removed, nothing else should be changing it: Rakudo can only ask
    whether something is a link and then remove it, in two steps.
  * An exception from the block is caught and thrown again (with its backtrace) once the directory
    is gone, so a handler further out can't `.resume` it.
  * The removal stops at the first thing that it can't remove.  It doesn't stop at a file system
    that's mounted inside the directory: that's emptied like any other directory.
