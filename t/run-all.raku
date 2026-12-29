#| Run every test file, several at a time (needs neither zef nor prove)
sub MAIN(UInt :$jobs = $*KERNEL.cpu-cores,
         Str  :$language = '6.d') {   #= the version of Raku that the tests are written in: 6.d or 6.e.PREVIEW
    my $root   = $?FILE.IO.parent(2);
    my @eval   = '-e', "use v$language; use MONKEY-SEE-NO-EVAL;"
                       ~ 'my $file = @*ARGS.shift; EVAL $file.IO.slurp, filename => $file' if $language ne '6.d';
    my @tests  = test-files($root.add: 't').sort;
    my @failed = @tests.race(:1batch, :degree($jobs max 1)).map: -> $test {
        my $proc   = run $*EXECUTABLE, "-I$root", |@eval, $test, :cwd($root), :out, :merge, :enc<utf8-c8>;
        my $output = $proc.out.slurp: :close;
        # (Not .exitcode, which is 0 if a signal killed the process)
        my $passed = $proc && all-passed($output);
        say "{$passed ?? 'ok    ' !! 'FAILED'} {$test.relative($root)}"
            ~ ("\n$output.indent(4)" if !$passed);
        |($test if !$passed) }

    say "{@tests - @failed} of {+@tests} test files passed";
    exit 1 if @failed or not @tests;
}

#| Whether as many tests ran as were planned, with no failure but those marked TODO.  (The exit status
#| does not tell if something in the file called `exit`.)  Subtests are indented, and count as one test.
sub all-passed(Str $output) {
    my @results = $output.lines.grep(/^ ['not ']? 'ok ' \d/);
    my $planned = $output.match(/^^ '1..' <( \d+ )> [$<skipped>=[\h* '#' \h* :i skip] \N*]? $$/) or return False;
    @results == $planned && ($planned > 0 || $planned<skipped>) && !@results.grep(/^ not <!before .* \h '# TODO'>/)
}

sub test-files(IO::Path $_) { .d ?? .dir.map(&test-files).flat !! |($_ if .extension eq 'rakutest') }
