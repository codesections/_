unit module Proc::Output;

#| Error for a command that couldn't be started (its .exitcode is -1), exited non-zero or was killed by a signal
class X::ProcOutput::Failed is Exception is export {
    has Str @.command;
    has Int $.exitcode;
    has Int $.signal;
    has Str $.out;   # what it wrote to STDOUT before it failed
    has Str $.err;   # the command's STDERR; if it couldn't be started, the system's reason

    method message {
        my $command = @!command.map({ /^ <[\w . / : = @ % + , \-]>+ $/ ?? $_ !! .raku }).join(' ');
        my $failure = $!signal       ?? "was killed by signal $!signal"
                   !! $!exitcode < 0 ?? "couldn't be started"
                   !!                   "exited with code $!exitcode";
        my $reason  = $!err.trim     ?? ":\n" ~ $!err.trim-trailing.indent(4) !! '';
        "The command `$command` $failure$reason" }
}

our sub output-of(*@command, Str() :$in, IO() :$cwd = $*CWD, :%env = %*ENV --> Str) is export {
    die "output-of needs a command to run" unless @command;
    # (.self throws the error in a Failure)
    my Str @words = @command.map({ (.self // die "output-of can't pass on an undefined argument ({.raku})").Str });
    die "output-of can't pass on an argument that has a NUL character in it" if any(@words).contains("\0");
    my $proc      = Proc::Async.new: @words, :w($in.defined);
    my ($out, $err, $exitcode, $signal) = Buf.new, Buf.new;

    { CATCH { default {
          die X::ProcOutput::Failed.new: :command(@words), :exitcode(-1), :signal(0), :out(''),
              :err($cwd.d ?? .message !! "There's no directory $cwd") }}   # .message can blame the program instead
      react { whenever $proc.stdout(:bin) { $out.append: $_ }
              whenever $proc.stderr(:bin) { $err.append: $_ }
              # (If this block's value were the Proc, some Rakudos would sink it, and a failed one would hang the react)
              # (.start replaces a false :ENV, such as an empty one, with %*ENV; and it ignores changes to $*CWD)
              whenever $proc.start(:cwd($cwd.absolute), :ENV(%env but True)) {
                  ($exitcode, $signal) = .exitcode, .signal }
              # Nothing waits for this, and its errors are ignored, because a command needn't read all of its input
              $proc.ready.then({ .result;   # throws, so that nothing is written, if the command couldn't be started
                                 try await $proc.write: $in.encode('utf8-c8');
                                 $proc.close-stdin }) if $in.defined }}

    die X::ProcOutput::Failed.new: :command(@words), :$exitcode, :$signal, :out(text $out), :err(text $err)
        if $exitcode || $signal;
    text $out
}

#| The bytes as UTF-8 or, if they aren't valid UTF-8, as utf8-c8 (which can turn any bytes into a Str and back)
sub text(Blob $_) { (try .decode) // .decode('utf8-c8') }
