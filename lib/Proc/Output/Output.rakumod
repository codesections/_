unit module Proc::Output;

#| Error for a command that couldn't be started (its .exitcode is -1), exited non-zero or was killed by a signal
class Failed is Exception {
    has Str @.command;
    has Int $.exitcode;
    has Int $.signal;
    has Str $.err;   # the command's STDERR; if it couldn't be started, the system's reason

    method message {
        my $command = @!command.map({ /^ <[\w . / : = @ % + , \-]>+ $/ ?? $_ !! .raku }).join(' ');
        "The command `$command` " ~ ($!signal        ?? "was killed by signal $!signal" !!
                                     $!exitcode < 0 ?? "couldn't be started"           !! "exited with code $!exitcode")
                                  ~ ($!err.trim      ?? ":\n" ~ $!err.trim-trailing.indent(4) !! '') }
}

our sub output-of(*@command, Str() :$in, IO() :$cwd = $*CWD, :%env = %*ENV --> Str) is export {
    die "output-of needs a command to run" unless @command;
    my Str @words = @command.map(*.Str);
    die "output-of can't pass on an argument that has a NUL character in it" if @words.first(*.contains("\0")).defined;
    my $proc      = Proc::Async.new: @words, :w($in.defined);
    my ($out, $err, $exitcode, $signal) = Buf.new, Buf.new;

    { CATCH { default { die Failed.new: :command(@words), :exitcode(-1), :signal(0), :err(.message) }}
      react { whenever $proc.stdout(:bin) { $out.append: $_ }
              whenever $proc.stderr(:bin) { $err.append: $_ }
              # (If this block's value were the Proc, some Rakudos would sink it, and a failed one would hang the react)
              # (.start replaces a false :ENV, such as an empty one, with %*ENV; and it ignores changes to $*CWD)
              whenever $proc.start(:cwd($cwd.absolute), :ENV(%env but True)) {
                  ($exitcode, $signal) = .exitcode, .signal }
              # Nothing waits for this, and its errors are ignored, because a command needn't read all of its input
              $proc.ready.then({ .result;
                                 try await $proc.write: $in.encode('utf8-c8');
                                 $proc.close-stdin }) if $in.defined }}

    die Failed.new: :command(@words), :$exitcode, :$signal, :err(text $err) if $exitcode || $signal;
    text $out
}

#| The bytes as UTF-8 or, if they aren't valid UTF-8, as utf8-c8 (which can turn any bytes into a Str and back)
sub text(Blob $_) { (try .decode) // .decode('utf8-c8') }
