unit module Test::Doctest::Markdown;
use Test;

my grammar Markdown {
    token TOP     { [<example> || \N* \n]* \N* }
    regex example { [‘<!--’ \h* ‘doctest’ $<config>=[\N*?] ‘-->’ \h* \n]?
                    $<fence>=[‘`’ ** 3..* | ‘~’ ** 3..*] \h* ‘raku’ » \N* \n
                    $<code>=[.*?] ^^ {} $($<fence>) \h* $$ }
}

#| Test every block of Raku in a Markdown file, each as a program of its own
our proto doctest(|)  {*}
multi doctest(IO::Path $file) { doctest($file.slurp, :file-name($file.basename)) }

multi doctest(Str $markdown, :$file-name = ‘<anon>’) {
    for Markdown.parse($markdown)<example>.kv -> $i, (:$code, :$config = ‘’, *%) {
        my $line     = 1 + $code.prematch.comb(/\n/);
        my @expected = $code.comb(/‘# OUTPUT: «’ <(.+?)> ‘»’/)».trans(‘␤’ => “\n”);
        my $in-order = @expected».raku.join(‘ .* ’) || ‘<?>’;
        my (:$status, :$printed) := ran(~$code, |Map.new($config.Str.EVAL // ()));

        ok $status == 0 && $printed ~~ /<$in-order>/,
           “{@expected ?? ‘Output matches’ !! ‘No exceptions thrown in’} code block {$i + 1} ”
           ~ “from $file-name, line $line”
        or diag join “\n”, (“expected: @expected.join(‘ … ’)” if @expected),
                          “printed:  $printed”, “status:   $status”
    }
}

#| What the code prints, and its exit status.  It is run as a program of its own, which finds the
#| modules that this one finds.  A MAIN in it is not called, so that an example can show one.
sub ran(Str $code, Str :$hidden = ‘’) {
    my $version = $code.match(/^ \s* <( ‘use v6’ <-[;\n]>* ‘;’ )>/) // ‘’;   # EVAL cannot raise it
    my @lib     = $*REPO.repo-chain.grep(CompUnit::Repository::FileSystem).map({ “-I{.prefix}” });
    my $proc    = run $*EXECUTABLE, |@lib, ‘-e’, $version ~ ‘@*ARGS[0].EVAL’, “$hidden $code”, :merge;
    my $printed = $proc.out.slurp(:close);
    %(:$printed, :status($proc.exitcode || $proc.signal))
}
