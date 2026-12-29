my %*SUB-MAIN-OPTS = :named-anywhere;

#| Run the test files in t/ and xt/, several at a time (needs neither zef nor prove)
sub MAIN(*@paths,                              #= run only these files, and those in these directories
         UInt :$jobs = $*KERNEL.cpu-cores,     #= how many files to run at a time
         UInt :$timeout = 600,                 #= after how many seconds to kill a file, which then has failed
         Str  :$language = '6.d',              #= the version of Raku to run them as: 6.d or 6.e.PREVIEW
        ) {
    my $root  = $?FILE.IO.parent(2);
    my @tests = (@paths || <t xt>.map({ $root.add($_) })).map(&test-files).flat.unique(:as(*.Str)).sort;
    my @eval  = '-e', "use v$language; use MONKEY-SEE-NO-EVAL;"
                      ~ 'my $file = @*ARGS.shift; EVAL $file.IO.slurp, filename => $file' if $language ne '6.d';
    my %env   = |%*ENV, LOWBAR_TEST_JOBS => $jobs max 1;    # for a test that itself starts many processes

    # A person at a terminal also gets a red FAILED and a line that says how far the run is
    my $live = $*OUT.t && !%*ENV<NO_COLOR> && !$*DISTRO.is-win;
    my ($red, $plain, $clear) = $live ?? ("\e[31m", "\e[0m", "\r\e[K") !! '' xx 3;
    $*OUT.out-buffer = 0;                      # so that a run that is cut short has shown what it found

    my (%seconds, @failed, %shown);
    for @tests.race(:1batch, :degree($jobs max 1))
              .map({ .relative => result-of($_, :$root, :@eval, :%env, :$timeout) })
        -> (:key($test), :value((:@faults, :$details, :$seconds))) {
        %seconds{$test} = $seconds;
        print $clear;
        if @faults {
            @failed.push($test);
            say "{$red}FAILED$plain $test: @faults.join(', ')";
            say (%shown{$details} ?? "as in %shown{$details}" !! $details).indent(2) if $details;
            %shown{$details} //= $test if $details.starts-with('===SORRY!===') }   # one cause, in what they load
        # (They start in the order of @tests, so the first one without a result has run the longest)
        my $oldest = @tests».relative.first({ %seconds{$_}:!exists });
        print "{+%seconds} of {+@tests} done, waiting for $oldest" if $live && $oldest }

    my $passed  = %seconds - @failed;
    my @slowest = %seconds.sort(-*.value).head(3).map({ "{.key} {.value.round} s" }) if @tests > 3;
    say "$passed of {+@tests} test files passed", |(" (slowest: @slowest.join(', '))" if @slowest);
    if $passed < @tests {
        my @options = |("--language=$language" if @eval), |("--timeout=$timeout" if $timeout ≠ 600);
        say "Run the failed again: raku $*PROGRAM-NAME {(|@options, |@failed.sort).join(' ')}";
        exit 1 }
}

#| The test files in a directory and those below it, or the one file.  To find none is an error: a mistyped
#| path must not look like a run in which all went well.
sub test-files(IO() $path) {
    my sub search(IO::Path $_) { .d ?? .dir.map(&search).flat !! |($_ if .extension eq 'rakutest') }
    given $path.e ?? search($path.absolute.IO).List !! () {
        $_ or do { note "No test files: $path"; exit 2 }}}

#| What came of one test file.  (Not with `run`, which holds a thread while it waits: many can wait for each other)
sub result-of(IO::Path $test, :$root, :@eval, :%env, :$timeout) {
    my $child = Proc::Async.new: $*EXECUTABLE, "-I$root", |@eval, $test;
    my ($out, $err, $too-much) = Buf.new, Buf.new, Promise.new;
    # (To go on reading and drop the rest would not do: that too takes gigabytes of memory in a minute)
    my sub collect($part, :$in) { if $in.bytes < 3_000_000 { $in.append($part) } else { try $too-much.keep }}
    $child.stdout(:bin).tap({ collect $_, :in($out) });
    $child.stderr(:bin).tap({ collect $_, :in($err) });
    my ($start, $end) = now, $child.start(:cwd($root), :ENV(%env));
    await Promise.anyof($end, $too-much, Promise.in($timeout));
    my $proc = $end ?? $end.result !! Nil;
    $child.kill(9) without $proc;              # (and no waiting: what it started can hold its output open)
    my @out    = lines-of($out);
    my @faults = faults(@out, $proc, :too-much(?$too-much));
    %(:@faults, :details(@faults ?? details(@out, lines-of($err)) !! ''), :seconds(now - $start))
}

#| Why a file has not passed: the exit status alone does not tell if something in the file called `exit`
sub faults(@out, $proc, :$too-much) {
    my @results = @out.grep(/^ ['not ']? 'ok ' \d+ [' - ' | \s* $]/);   # (subtests are indented)
    my @numbers = @results.map(*.comb(/\d+/).head.Int);
    my $failed  = +@results.grep(&is-failure);
    my $plan    = @out.map(*.match: /^ '1..' $<count>=\d+ [\h* '#' \h* $<skip>=[:i skip] .*]? \s* $/).first(?*);
    |($too-much                            ?? 'stopped, since it printed more than 3 MB'
      !! !$proc.defined                    ?? 'still running at the --timeout'
      !! $proc.signal                      ?? "killed by signal {$proc.signal}"
      !! $proc.exitcode && !$failed        ?? "exit status {$proc.exitcode}" !! Empty),
    |("$failed of {+@results} failed"      if $failed),
    |(!$plan                               ?? 'no plan'
      !! "@numbers[]" ne "{1..$plan<count>}" ?? "planned $plan<count>, ran {+@results}"
      !! !@numbers && !$plan<skip>         ?? 'nothing tested' !! Empty)
}

#| (Test writes a # in the name of a test as \#)
sub is-failure(Str $line) { ?$line.match(/^ \h* 'not ok ' \d <!before .* \h '# TODO'>/) }

#| What to show of a file that failed: its failures, or else the error that kept it from compiling, or else
#| the end of its output
sub details(@out, @err) {
    my @lines  = @err.map(&shortened).grep: none /^ \h* '# You failed ' \d/,             # (a subtest says so)
                                                 /^ \h* '#'? \h+ 'in ' .* 'core' . 'sources'/;   # Rakudo's own
    my @starts = @lines.grep(/^ \h* '# Failed test '/, :k);
    my $sorry  = @lines.first(*.starts-with('===SORRY!==='), :k, :end);    # the innermost of nested errors
    my @shown  = do if @starts { failures(@lines, @starts) }
                 elsif @out.grep(&is-failure) -> @not-ok { cut (|@not-ok.map(&shortened), |@lines), 25 }
                 elsif !@out && $sorry.defined { @lines[$sorry .. *].join("\n").split(/\n\n 'at '/).head }
                 else { |@out.tail(10).map(&shortened), |@lines.tail(20) }
    @shown.join("\n").trim-trailing.subst($*CWD ~ $*SPEC.dir-sep, :g)
}

#| Each failure as "file:line: name", with what Test says below that; of all but the first ten only the name.
#| The last is whole again, since the file may have died after it.  (A subtest follows the tests in it)
sub failures(@lines, @starts) {
    my @parts = (0, |@starts, +@lines).rotor(2 => -1).map: -> ($from, $to) {
        cut(@lines[$from ..^ $to], 12).join("\n").subst:
            /^ (\h*) "# Failed test " ["'" (\N*) "'" \n \h* '# ']? 'at ' (\N+) ' line ' (\d+)/,
            { "$0$2:$3: {$1 // '(no name)'}" } };
    cut @parts.kv.map(-> $i, $_ { $i ≤ 10 || $i == @parts.end ?? $_ !! .lines.head }).grep(?*), 50
}

sub cut(@all, $ends) {
    @all ≤ 2 × $ends + 1 ?? @all !! (|@all.head($ends), "[… {@all - 2 × $ends} more …]", |@all.tail($ends)) }

sub shortened($_) {
    .chars > 400 ?? "{.substr(0, 300)} [… {.chars - 360} more characters …] {.substr(*-60)}" !! $_ }

#| (Invalid UTF-8 is kept, as some other characters)
sub lines-of(Blob $_) { ((try .decode) // .decode('utf8-c8')).lines }
