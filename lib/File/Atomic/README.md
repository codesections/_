# _::File::Atomic

Provides a `spurt-atomically` function that replaces what a file holds in a single step.  It's meant
for the files that a program can't afford to find half-written: its configuration, its state, a
cache that another program reads.

`spurt` writes into the file itself, so a program that reads the file at the wrong moment, or one
that starts after yours was killed in the middle, can find it empty or cut short.
`spurt-atomically` writes a new file beside the old one and then renames it over the old one, which
the operating system does in one step: every reader gets either the old contents or the new ones,
and all of them.

<!-- doctest hidden => 'my $file = $*TMPDIR.add("lowbar-readme-$*PID.json"); END $file.unlink;' -->
```raku
use _ <&spurt-atomically>;

spurt-atomically $file, '{ "volume": 3 }';
spurt-atomically $file, '{ "volume": 11 }';
say $file.slurp; # OUTPUT: «{ "volume": 11 }»
```

`&spurt-atomically` takes a path (an `IO::Path` or a `Str`) and the contents (a `Str` or a `Blob`).
It returns `True`.  If anything goes wrong, it throws the error (it never returns a `Failure`), the
file still holds what it held before, and the new file is removed again.

A `Str` is written as the bytes of `$contents.encode($enc)`, and `:enc` is `utf8` unless you say
otherwise.  Nothing is added or translated: unlike `spurt`, it puts no byte-order mark before
UTF-16, and a `\n` stays a `\n` on Windows too.

<!-- doctest hidden => 'my $file = $*TMPDIR.add("lowbar-readme-$*PID.txt"); END $file.unlink;' -->
```raku
use _ <&spurt-atomically>;

spurt-atomically $file, "Zoë\n", :enc<latin1>;
say $file.slurp(:bin); # OUTPUT: «Buf[uint8]:0x<5A 6F EB 0A>»
```

## What it does for you

  * **The file keeps its mode.**  The new file gets the old file's permissions before any contents
    are written to it, so the contents of a private file aren't readable to others in between.  A
    file that didn't exist yet gets the mode that `spurt` would give it.
  * **A link stays a link.**  If the path is a symbolic link, the file that it leads to is replaced.
  * **A file that you may not write to isn't replaced.**  A rename only needs permission for the
    directory, so `&spurt-atomically` checks the file itself, and throws if it's write-protected.
  * **Nothing is left lying around.**  The new file has a name like
    `.spurt-atomically-k2j4h6g8d0s1a3f5.tmp`, with 16 random characters, and is made only if nothing
    has that name.  After a failure it's removed.  Only a program that's killed while it writes
    leaves one behind.

## What it doesn't promise

  * **Not that the contents survive a power cut.**  The promise is about readers and about a program
    that crashes or is killed.  Raku can't ask the system to put the data on the disk before the
    rename, so after a power cut or a crash of the whole system, the file may hold the old contents,
    the new ones, or (on some file systems) nothing.
  * **Not the rest of what the old file had.**  The new file is a new file.  It belongs to the user
    who runs the program (and to that user's group, or the directory's), so if the old file had
    another owner or group, the mode now grants its rights to other people than before.  Access
    control lists, extended attributes and the set-user-ID, set-group-ID and sticky bits are gone.
    If the old file had other names (hard links), those names still lead to the old contents.
  * **Not that two writers see each other.**  When two programs replace the same file at once, the
    one that renames last wins, with its contents whole.  A program that reads the file, changes
    something and writes it back can still undo another program's change.
  * **Not that it works where `spurt` works.**  It needs permission to create a file in the
    directory, and room for the old contents and the new ones side by side.  It refuses a link that
    leads to no file, and a device, a pipe or a socket.
  * **Not secrecy in a directory that others can read.**  For an instant the new file is empty and
    has the default mode.  Someone who opens it right then can read what is written to it later.
    Keep a file with secrets in a directory that only you can enter.
  * **On Windows**, a file can't be replaced while another program has it open (then
    `&spurt-atomically` throws, and [`retry`](https://github.com/codesections/_/blob/main/lib/Control/Retry/README.md) can help), and Windows
    doesn't promise that a rename is one step in every case.
