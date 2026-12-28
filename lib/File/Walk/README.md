# _::File::Walk

Provides a `find-files` function that lists the files in a directory and in all the directories
below it.  (Raku's built-in `dir` lists a single directory.)

<!-- doctest hidden => 'my $*CWD = $*TMPDIR.add("lowbar-readme-$*PID-{1e9.rand.Int}"); my @f = <notes/todo.md notes/2026/plan.md notes/2026/plan.pdf notes/.git/draft.md>.map({ $*CWD.add: $_ }); for @f { .parent.mkdir; .spurt("x") }; my @d = <notes/.git notes/2026 notes .>.map({ $*CWD.add: $_ }); END { .unlink for @f; .rmdir for @d };' -->
```raku
use _ <&find-files>;

# notes/ holds todo.md, 2026/plan.md, 2026/plan.pdf and .git/draft.md
say find-files('notes')».basename;
# OUTPUT: «(draft.md plan.md plan.pdf todo.md)»

say find-files('notes', :test(*.extension eq 'md'), :skip(*.basename eq '.git'))».basename;
# OUTPUT: «(plan.md todo.md)»

say find-files('notes', :test(*.d))».basename;
# OUTPUT: «(.git 2026)»
```

The result is a lazy `Seq` of `IO::Path`s.  Each directory is sorted by name, and what's in a
directory comes right after the directory itself.  The paths begin with the directory that you pass
(the current one by default), so they are relative if that is.  That directory isn't itself listed.

## Options

| Option  | Default       | Meaning                                                                    |
|---------|---------------|----------------------------------------------------------------------------|
| `:test` | regular files | which paths to return                                                      |
| `:skip` | nothing       | which paths to leave out; a directory is left out with everything below it |

Each path is smartmatched against them, so they can be a block, a regex (which is matched against
the whole path, not just the name) or a junction.  A string or a list of strings is refused, since
it would be compared with the whole path too: for names, write
`:skip(*.basename eq any <.git target>)`.  A `:test` of your own replaces the default one:
`/draft/` also finds directories, and `{ .f && /draft/ }` only files.

A directory that doesn't match `:test` is still searched; only `:skip` keeps the walk out of it.

## Links and errors

  * **A link to a directory is never entered**, so a link that leads back up can't cause a loop.  The
    link itself is still tested, and `:test(*.l)` finds it.  The exception is the directory that you
    pass: if that's a link, it's followed.
  * **A link to a file** counts as a regular file.
  * **A link to nothing** isn't a regular file, so it's left out by default, but `:test(*.l)` finds it.
    If your `:test` or `:skip` asks for something that such a link doesn't have, like its size (`.s`),
    you'll get an exception; ask for `.f` first.
  * **If the directory that you pass is missing** or isn't a directory, `&find-files` throws an
    `X::IO::Dir` at once.
  * **If a directory can't be read**, an exception is thrown when the walk gets there, after you've
    received the paths before it, and the walk is over.  To go on without that directory, `:skip` it.

## Good to know

  * Because the `Seq` is lazy, the walk sees changes that you make while you read it.  You can delete
    or rename each path as you get it, but files that you add may or may not turn up.  To get the whole
    list before you change anything, add `.eager`.
  * On Unix, a directory can allow its names to be listed but nothing more (it has the `r` permission
    without `x`).  The files in it don't pass `.f`, so they're left out without an error.
  * This is plain Raku, and slower than a program like `find` on a very large tree.
