my %*SUB-MAIN-OPTS = :named-anywhere;

#| Run the test files in t/ and xt/, several at a time (needs neither zef nor prove)
sub MAIN(*@paths,                              #= run only these files, and those in these directories
         UInt :$jobs = $*KERNEL.cpu-cores,     #= how many files to run at a time
         UInt :$timeout = 600,                 #= after how many seconds to kill a file, which then has failed
         Str  :$language = '6.d',              #= the version of Raku to run them as: 6.d or 6.e.PREVIEW
        ) {
    my $root  = $?FILE.IO.parent(2);
    my @tests = (@paths || <t xt>.map({ $root.add($_) })).map({
        # A mistyped path must not look like a run in which all went well
        |test-files($_) || do { note "No test files: $_"; exit 2 }}).unique.sort;
    my @raku  = $*EXECUTABLE, "-I$root", |('-e', "use v$language; EVALFILE @*ARGS.shift" if $language ne '6.d');
    %*ENV<LOWBAR_TEST_JOBS> = $jobs;           # for a test that itself starts many processes
    $*OUT.out-buffer = 0;                      # so that a run that is cut short has shown what it found
    $*OUT.encoding('utf8-c8');                 # so that invalid UTF-8 in what a test printed stays as it was

    # A person at a terminal also gets a red FAILED and a line that says how far the run is
    my $live = $*OUT.t && !%*ENV<NO_COLOR> && !$*DISTRO.is-win;
    my ($FAILED, $clear) = $live ?? ("\e[31mFAILED\e[0m", "\r\e[K") !! ('FAILED', '');

    my (%seconds, @passed, %shown);
    for @tests.race(:1batch, :degree($jobs)).map({ $_ => result-of($_, :@raku, :$timeout) })
        -> (:key($test), :value((:$passed, :$ending, :$details, :$seconds))) {
        %seconds{$test} = $seconds;
        print $clear;
        if $passed { @passed.push($test) }
        else {
            say "$FAILED $test: $ending";
            my $first = %shown{$details} //= $test;           # (an error in a module fails all that load it)
            say ($first eq $test ?? $details !! "as in $first").indent(2) if $details }
        # (They start in the order of @tests, so the first one without a result has run the longest)
        my $oldest = @tests.first({ %seconds{$_}:!exists });
        print "{+%seconds} of {+@tests} done, waiting for $oldest" if $live && $oldest }

    my @slowest = %seconds.sort(-*.value).head(3).map({ "{.key} {.value.round} s" });
    say "{+@passed} of {+@tests} test files passed (slowest: @slowest.join(', '))";
    if @tests.grep(none @passed) -> @failed {
        say "Run the failed again: raku $*PROGRAM-NAME --language=$language --timeout=$timeout @failed[]";
        exit 1 }
}

#| The test files in a directory and those below it, or the one file
sub test-files(IO() $_) { .d ?? |.dir.map(&test-files) !! |(.relative if .e && .extension eq 'rakutest') }

#| What came of one test file.  (`run` would hold a thread while it waits, and many can wait for each other)
sub result-of($test, :@raku, :$timeout) {
    my $child = Proc::Async.new: |@raku, $test, :enc<utf8-c8>;
    my ($out, $err, $start, $proc) = '', '', now;
    react { whenever $child.stdout        { $out ~= $_; done if $out.chars > 3_000_000 }
            whenever $child.stderr        { $err ~= $_; done if $err.chars > 3_000_000 }
            whenever $child.start         { $proc = $_; done }
            whenever Promise.in($timeout) { done }}
    $child.kill(9) without $proc;              # (and no waiting: what it started can hold its output open)
    my $seconds = now - $start;
    for $out, $err { $_ = .subst("\r\n", "\n", :g).subst("\r", '', :g) }   # (utf8-c8 can split a \r\n in two)

    # The exit status alone does not tell if something in the file called `exit`.  (Subtests are indented)
    my @out      = $out.lines;
    my @planned  = @out.map({ +$0 if /^ '1..' (\d+) \s* $/ });
    my @ran      = @out.map({ +$0 if /^ ['not ']? 'ok ' (\d+) ' - '/ });
    my @failed   = @out.grep(/^ 'not ok ' <!before .* \h '# TODO'>/);        # (it writes a # in a name as \#)
    my $complete = @ran ?? @planned eqv [+@ran] && @ran eqv [1..+@ran] !! ?@out.grep(/^ '1..0 # Skip'/);

    my $ending = !$proc.defined ?? "stopped after {$seconds.round} s and {$out.chars + $err.chars} characters"
              !! $proc.signal   ?? "killed by signal {$proc.signal}"
              !!                   "exit status {$proc.exitcode}";
    %(:passed($proc && $complete && !@failed), :$seconds, :details(details(@out, $err.lines)),
      :ending("planned {@planned || 'nothing'}, ran {+@ran}, failed {+@failed}, $ending"))
}

#| What to show of a file that failed: its failures, or else the last that it printed, and its errors
sub details(@out, @err) {
    my $errors = @err.join("\n");
    # An error in a module comes inside one for each file that loads it: only the innermost says something
    $errors = $errors.split("\n\nat ").head.split('===SORRY!=== ').tail
        if !@out && $errors.contains('===SORRY!===');
    # The first part is what stands before the first failure.  Each other one begins with "'name'\n# at file
    # line 5", which becomes "file:5: name"
    my @parts   = $errors.split(/^^ \h* '# Failed test '/).map: {
        cut .subst(/^ ["'" (\N*) "'" \n \h* '# ']? 'at ' (\N+) ' line ' (\d+)/, { "$1:$2: {$0 // '(no name)'}" })
            .lines.grep(none /^ \h* [$ | '# You failed ']/, /^ '# You planned '/).map(&shortened), 10 };
    my @printed = @out.grep({ !/^ \h* ['ok ' | '1..' | '# Subtest']/ }).map(&shortened) if @parts == 1;
    my $here = ~$*CWD;                         # (followed by either kind of slash on Windows)
    cut((|cut(@printed, 10), |@parts.map(|*)), 100).join("\n").subst(/$here <[/\\]>/, :g)
}

sub cut(@all, $ends) {
    @all ≤ 2 × $ends + 1 ?? @all !! (|@all.head($ends), "[… {@all - 2 × $ends} more …]", |@all.tail($ends)) }

#| (With its end, since two long values may differ only there)
sub shortened($_) {
    .chars > 400 ?? "{.substr(0, 300)} [… {.chars - 360} more characters …] {.substr(*-60)}" !! $_ }
