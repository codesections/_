# _::File::Atomic

Provides a `spurt-atomically` function that replaces the contents of a file in a single step.  It's
meant for the files that a program can't afford to find half-written: its configuration, its state,
a cache that another program reads.

[`spurt`](https://docs.raku.org/routine/spurt) writes into the file itself, so a program that reads
the file at the wrong moment, or one that starts after yours was killed in the middle, can find it
empty or cut short.  `spurt-atomically` writes a new file beside the old one and then renames it
over the old one, so every reader gets either the old contents or the new ones.

<!-- doctest hidden => 'my $file = $*TMPDIR.add("lowbar-readme-$*PID.json"); END $file.unlink;' -->
```raku
use _ <&spurt-atomically>;

spurt-atomically $file, '{ "volume": 3 }';
spurt-atomically $file, '{ "volume": 11 }';
say $file.slurp; # OUTPUT: «{ "volume": 11 }»
```

Like `spurt`, it takes a path, a `Str` or a `Blob`, and an optional `:enc` (`utf8` by default; UTF-16
gets no byte-order mark).  It returns `True`.  If anything goes wrong it throws, and the file still
holds what it held before.

The file keeps its permissions, and a symbolic link stays a link: the file that it leads to is the
one that's replaced.  A write-protected file isn't replaced; you get an exception instead.

## Limits

  * **A power cut or a system crash can still cost you the contents.**  Raku can't make the system
    put the data on the disk before the rename, so afterwards the file may hold the old contents, the
    new ones or, on some file systems, nothing.
  * **It isn't a lock.**  If two programs read the file, change something and write it back, one can
    still undo the other's change.
  * **The result is a new file.**  It belongs to whoever runs the program, so its group permissions
    may now apply to a different group.  Access control lists, extended attributes and set-ID bits are
    lost, and other hard links keep the old contents.
  * **It doesn't keep secrets in a directory that others can enter.**  A file that didn't exist yet gets
    the default permissions, which usually let others read it.  A replacement has them too for an
    instant, before it gets the old file's, and whoever opens it then can read what is written to it
    later.
  * **It needs permission to create files in the directory**, even where `spurt` could write to the
    file.  A program that's killed while it writes can leave a `.spurt-atomically-….tmp` file there.
  * **On Windows**, it throws if another program has the file open, and the system doesn't promise
    that a rename is always a single step.
