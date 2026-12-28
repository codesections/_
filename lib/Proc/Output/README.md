# _::Proc::Output

Provides an `output-of` function that runs a command and returns what it prints, or throws an
exception that says what went wrong.

```raku
use _ <&output-of>;

sub commits-since($tag) { output-of('git', 'log', '--oneline', "$tag..").lines }
```

With the core's `run(…, :out).out.slurp`, a command that fails looks just like one that printed
nothing.  And if you capture STDERR too, reading one stream and then the other can hang.
`&output-of` always notices a failure and can't hang that way.

Pass the program and its arguments as separate values or as a list
(`output-of <git status --short>`).  There's no shell, so spaces, quotes, `*` and `$` in an argument
have no special meaning.  The output keeps its final newline; use `.chomp` or `.lines` to get rid of
it.

## When the command fails

`&output-of` throws an `X::ProcOutput::Failed` if the command can't be started, exits with a code
other than 0 or is killed by a signal.  The message shows the command and what it wrote to STDERR:

```raku
use _ <&output-of>;

try output-of $*EXECUTABLE, '-e', 'note "disk on fire"; exit 3';
say $!.message.lines.tail; # OUTPUT: «    disk on fire»
say $!.exitcode;           # OUTPUT: «3»
```

The exception also has the `.command`, the `.signal`, and what the command wrote, as `.out` and
`.err`.  The `.exitcode` is `-1` if the command couldn't be started and `0` if a signal killed it.
If the command succeeds, what it wrote to STDERR is dropped.

## Options

| Option | Default | Meaning                                                               |
|--------|---------|-----------------------------------------------------------------------|
| `:in`  |         | text for the command's STDIN; without it, the command shares yours    |
| `:cwd` | `$*CWD` | the directory to run the command in                                   |
| `:env` | `%*ENV` | the command's environment, which _replaces_ yours                     |

To add to your environment instead of replacing it, include `%*ENV`:

```raku
use _ <&output-of>;

say output-of $*EXECUTABLE, '-e', 'print %*ENV<COLOR>', :env(%(|%*ENV, COLOR => 'never'));
# OUTPUT: «never»
```

## Limits

  * **The exception's message shows every argument**, including any passwords.
  * There's no time limit.  If the command leaves a program running in the background that shares
    its output, `&output-of` waits for that program too.
  * You get the output only when the command has ended, and all of it is kept in memory.  To read it
    as it comes, use [`Proc::Async`](https://docs.raku.org/type/Proc/Async).
  * **Don't use it to copy files or other exact bytes.**  Every Raku `Str` is
    [normalized](https://docs.raku.org/language/unicode#Normalization), so an accented letter can
    come back as different bytes, and a byte order mark is dropped.  For the same reason, a file
    name with accents, as printed by one command, may not be found when you pass it to another
    (mostly on macOS).
  * Output that isn't valid UTF-8 is decoded as
    [`utf8-c8`](https://docs.raku.org/language/unicode#UTF8-C8), so `.encode('utf8-c8')` gives back
    the original bytes.
