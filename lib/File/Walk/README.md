# _::File::Walk

Provides a `find-files` function that lists the files in a directory and in all the directories
below it.  (Raku's built-in [`dir`](https://docs.raku.org/routine/dir) lists a single directory.)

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

The result is a lazy `Seq` of `IO::Path`s, with each directory sorted by name.  The paths are relative
if the directory that you pass is; if you pass none, you get the files in the current one.  Hidden
files are included.

## Options

`:test` says which paths to return.  The default is `*.f`, regular files, and a `:test` of your own
replaces it: `:test(/draft/)` also finds directories, and `:test({ .f && /draft/ })` only files.

`:skip` says which paths to leave out.  A directory that you skip is left out with everything below
it, whereas one that merely fails `:test` is still searched.

Both are smartmatched against the whole path (`notes/.git`), not just the name.  A string would thus
hardly ever match, so `:skip('.git')` is refused.  To skip by name, ask for the `.basename`:

<!-- doctest hidden => 'my $*CWD = $*TMPDIR.add("lowbar-readme-$*PID-{1e9.rand.Int}"); my @f = <notes/todo.md notes/2026/plan.md notes/2026/plan.pdf notes/.git/draft.md>.map({ $*CWD.add: $_ }); for @f { .parent.mkdir; .spurt("x") }; my @d = <notes/.git notes/2026 notes .>.map({ $*CWD.add: $_ }); END { .unlink for @f; .rmdir for @d };' -->
```raku
use _ <&find-files>;

say find-files('notes', :skip(*.basename eq any <.git 2026>))».basename; # OUTPUT: «(todo.md)»
```

Two mistakes are **not** caught:

  * A junction of strings, such as `:skip(any <.git target>)`, is compared with the whole path too, so
    it usually skips nothing, and a `Set` of strings never skips anything.  Take care if you're about
    to delete what you find!
  * A regex also sees the directory that you passed: `find-files('notes', :skip(/notes/))` finds
    nothing at all.  Write `:skip({ .basename ~~ /notes/ })`.

## Good to know

  * A link to a directory is never entered, so links can't cause a loop.  (If the directory that you
    pass is itself a link, it's followed.)  `:test(*.l)` finds the links.  A link that leads
    nowhere has no size, so `:test(*.s > 1000)` throws when it meets one; write
    `:test({ .f && .s > 1000 })`.
  * If a directory can't be read, you get an exception when the walk reaches it, and the walk is over.
    To go on without that directory, `:skip` it.
  * You can delete or rename each file as you get it, but if you rename a directory, the walk won't
    enter it.  Files that you add may or may not turn up.  To get the whole list before you change
    anything, add `.eager`.
