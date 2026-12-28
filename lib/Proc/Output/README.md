# _::Proc::Output

Provides an `output-of` function that runs a command and returns what it prints, or throws an
exception that says what went wrong.

```raku
use _ <&output-of>;

my $raku = $*EXECUTABLE;   # any program will do; this one is sure to be installed
say output-of($raku, '-e', 'say 6 * 7').chomp; # OUTPUT: «42»
```

The same thing with the core's `run` has two traps: a command that fails looks like one that printed
nothing, and reading STDOUT and then STDERR hangs if the command writes a lot to STDERR.
`&output-of` always notices a failure, and it doesn't hang however much the command writes to either.

The command is a program and its arguments, as separate values or as a list.  There's no shell, so
spaces, quotes, `*` and `$` in an argument have no special meaning.  (It also means that something
that's part of a shell, like `dir` on Windows, isn't a command that `&output-of` can run.)

The output is returned with every newline that the command wrote, including the one that most
commands print at the end; use `.chomp` to drop that, or `.lines` to get a list of lines.

## When the command fails

`&output-of` throws an `X::ProcOutput::Failed` if the command can't be started, exits with a code other
than 0 or is killed by a signal.  Its message shows the command and what that wrote to STDERR:

```raku
use _ <&output-of>;

my $raku = $*EXECUTABLE;
try output-of $raku, '-e', '$*ERR.print("disk on fire"); exit 3';
say $!.message.lines.tail; # OUTPUT: «    disk on fire»
say $!.exitcode;           # OUTPUT: «3»

{ output-of 'no-such-program', '--version';
  CATCH { when X::ProcOutput::Failed { say .message.lines.head }}}
# OUTPUT: «The command `no-such-program --version` couldn't be started:»
```

| Method      | Value                                                                              |
|-------------|------------------------------------------------------------------------------------|
| `.command`  | the program and its arguments                                                      |
| `.exitcode` | the exit code: `-1` if the command couldn't be started, `0` if a signal killed it  |
| `.signal`   | the number of the signal that killed it, or `0`                                    |
| `.out`      | what it wrote to STDOUT before it failed                                           |
| `.err`      | what it wrote to STDERR or, if it couldn't be started, the system's reason         |

If the command succeeds, what it wrote to STDERR is dropped.  Calling `&output-of` without a command
is an error too, and so is an argument that's undefined or that has a NUL character (`"\0"`) in it
(no operating system can pass that on); but none of these is an `X::ProcOutput::Failed`.

## Options

| Option | Default | Meaning                                                              |
|--------|---------|----------------------------------------------------------------------|
| `:in`  |         | text for the command's STDIN; without it, the command shares yours   |
| `:cwd` | `$*CWD` | the directory to run the command in; a relative one is in `$*CWD`    |
| `:env` | `%*ENV` | the command's _whole_ environment; add to `%*ENV` to keep the rest   |

```raku
use _ <&output-of>;

my $raku = $*EXECUTABLE;
say output-of $raku, '-e', 'print $*IN.slurp.uc', :in('some text'); # OUTPUT: «SOME TEXT»
say output-of $raku, '-e', 'print %*ENV<COLOR>', :env(%(|%*ENV, COLOR => 'never')); # OUTPUT: «never»
```

The command doesn't have to read its `:in`.

## Good to know

  * Output is decoded as UTF-8.  If it isn't valid UTF-8, all of it is decoded as
    [`utf8-c8`](https://docs.raku.org/language/unicode#UTF8-C8) instead, which turns each invalid byte
    into a few odd characters.  `.encode('utf8-c8')` then gives you the original bytes, and so does
    passing the output to another command's `:in`.  `.err` works in the same way.
  * As in any `Str`, a letter followed by a separate accent becomes one character (in Unicode's terms,
    text is normalized to NFC), so its bytes can change.  A file whose name has such an accent, as is
    common on macOS, may not be found if you pass its name from one command's output to another.
  * A byte order mark at the start of the output is dropped.
  * All the output is kept in memory, and you get it only when the command has ended.  For a command
    that prints without end, or to see its output as it comes, use
    [`Proc::Async`](https://docs.raku.org/type/Proc/Async).
  * There's no time limit.  If the command starts another program that keeps running and shares its
    output, `&output-of` waits for that program too.
  * The message shows every argument, so be careful with passwords.
