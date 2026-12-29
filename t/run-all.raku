my %*SUB-MAIN-OPTS = :named-anywhere;

#| Run the test files in t/ and xt/, several at a time (needs neither zef nor prove)
sub MAIN(*@paths,                              #= run only these files, and those in these directories
         UInt :$jobs = $*KERNEL.cpu-cores,     #= how many files to run at a time
         Str  :$language = '6.d') {            #= the version of Raku to run them as: 6.d or 6.e.PREVIEW
    my $root   = $?FILE.IO.parent(2);
    my @tests  = (@paths || <t xt>.map({ $root.add($_) })).map(&test-files).flat.unique(:as(*.Str)).sort;
    my @eval   = '-e', "use v$language; use MONKEY-SEE-NO-EVAL;"
                       ~ 'my $file = @*ARGS.shift; EVAL $file.IO.slurp, filename => $file' if $language ne '6.d';
    my %env    = |%*ENV, LOWBAR_TEST_JOBS => $jobs max 1;   # for a test that itself starts many processes
    # (Not with `run`: each holds a thread while it waits, so many of them can wait for each other)
    my @failed = @tests.race(:1batch, :degree($jobs max 1)).map: -> $test {
        my $child = Proc::Async.new: $*EXECUTABLE, "-I$root", |@eval, $test;
        my ($out, $err) = Buf.new, Buf.new;
        $child.stdout(:bin).tap({ $out.append($_) });
        $child.stderr(:bin).tap({ $err.append($_) });
        my $proc   = await $child.start: :cwd($root), :ENV(%env);
        my @out    = lines-of($out);
        my @faults = faults(@out, $proc);
        say join "\n    ", "FAILED {$test.relative($root)}: @faults.join(', ')", |details(@out, lines-of($err))
            if @faults;
        |($test if @faults) }

    say "{@tests - @failed} of {+@tests} test files passed";
    exit 1 if @failed;
}

#| The test files in a directory and those below it, or the one file.  To find none is an error: a mistyped
#| path must not look like a run in which all went well.
sub test-files(IO() $path) {
    my sub search(IO::Path $_) { .d ?? .dir.map(&search).flat !! |($_ if .extension eq 'rakutest') }
    given $path.e ?? search($path.absolute.IO).List !! () {
        $_ or do { note "No test files: $path"; exit 2 }}}

#| Why a file has not passed: the exit status alone does not tell if something in the file called `exit`
sub faults(@out, Proc $proc) {
    my @results = @out.grep(/^ ['not ']? 'ok ' \d+ [' - ' | \s* $]/);   # (subtests are indented)
    my @numbers = @results.map(*.comb(/\d+/).head.Int);
    my $failed  = +@results.grep(&is-failure);
    my $plan    = @out.map(*.match: /^ '1..' $<count>=\d+ [\h* '#' \h* $<skip>=[:i skip] .*]? \s* $/).first(?*);
    |("killed by signal {$proc.signal}"    if $proc.signal),
    |("$failed of {+@results} failed"      if $failed),
    |("exit status {$proc.exitcode}"       if $proc.exitcode && !$failed),
    |(!$plan                               ?? 'no plan'
      !! "@numbers[]" ne "{1..$plan<count>}" ?? "planned $plan<count>, ran {+@results}"
      !! !@numbers && !$plan<skip>         ?? 'nothing tested' !! Empty)
}

#| (Test writes a # in the name of a test as \#)
sub is-failure(Str $line) { ?$line.match(/^ \h* 'not ok ' \d <!before .* \h '# TODO'>/) }

#| What to show of a file that failed: its failures, or else the end of its output
sub details(@out, @err) {
    my @not-ok = @out.grep(&is-failure);
    my @lines  = @err.grep(/'# Failed test'/) ?? @err                   # Test's diagnostics repeat the names
              !! @not-ok                      ?? (|@not-ok, |@err)
              !!                                 (|@out.tail(10), |@err.tail(20));
    @lines = |@lines.head(40), "[… {@lines - 50} more lines …]", |@lines.tail(10) if @lines > 51;
    @lines.map({ .chars > 400 ?? "{.substr(0, 300)} [… {.chars - 360} more characters …] {.substr(*-60)}" !! $_ })
}

#| (Invalid UTF-8 is kept, as some other characters)
sub lines-of(Blob $_) { ((try .decode) // .decode('utf8-c8')).lines }
