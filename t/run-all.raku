#| Run every test file, several at a time (needs neither zef nor prove)
sub MAIN(UInt :$jobs = $*KERNEL.cpu-cores) {
    my $root   = $?FILE.IO.parent(2);
    my @tests  = test-files($root.add: 't').sort;
    my @failed = @tests.race(:1batch, :degree($jobs max 1)).map: -> $test {
        my $proc   = run $*EXECUTABLE, "-I$root", $test, :cwd($root), :out, :merge;
        my $output = $proc.out.slurp: :close;
        say "{$proc.exitcode == 0 ?? 'ok    ' !! 'FAILED'} {$test.relative($root)}"
            ~ ("\n$output.indent(4)" if $proc.exitcode ≠ 0);
        |($test if $proc.exitcode ≠ 0) }

    say "{@tests - @failed} of {+@tests} test files passed";
    exit 1 if @failed or not @tests;
}

sub test-files(IO::Path $_) { .d ?? .dir.map(&test-files).flat !! |($_ if .extension eq 'rakutest') }
