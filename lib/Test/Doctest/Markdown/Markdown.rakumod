unit module Test::Doctest::Markdown;
use Test;

my grammar Markdown {
    token TOP     { [<example> || <.other> || <stray=.comment> || \N* \n]* }
    regex example { [<comment> [\h* \n]*]? <open> \h* [:i raku] » \N* \n
                    $<code>=[.*?] {} [^^ <.mark($<open>)> \h* \n || $] }                # the last can lack its end
    token other   { <open> \N* \n {} [<!mark($<open>)> \N* \n]* <.mark($<open>)> \h* \n }
    token comment { <.margin> ‘<!--’ \h* ‘doctest’ » $<config>=[[<!before ‘-->’ \h* \n> .]*] ‘-->’ \h* \n }
    token open    { <margin> $<fence>=[‘`’ ** 3..* <!before \N* ‘`’> || ‘~’ ** 3..*] }
    token margin  { [\h || ‘>’ || <[-+*]> \h || \d+ <[.)]> \h]* }                       # of lists and quotations
    token mark($open) { $<in>=[<[\h>]>*] $<fence>=[‘`’+ || ‘~’+]
                        <?{ $<fence>.starts-with($open<fence>) && $<in>.chars ≤ $open<margin>.chars + 3 }> }
}

#| Test every block of Raku in a Markdown file, each as a program of its own
our proto doctest(|)  {*}
multi doctest(IO::Path $file) { doctest($file.slurp, :file-name($file.basename)) }

multi doctest(Str $markdown, :$file-name = ‘<anon>’) {
    my $parsed = Markdown.parse(“$markdown\n”);
    for $parsed<example>.kv -> $i, (:$code, :$open, :$comment = %(), *%) {
        my $line     = 1 + $code.prematch.comb(/\n/);
        my $dedented = $code.subst(/^^ <[\h>]> ** {0..$open<margin>.chars}/, ‘’, :g);
        my @expected = $code.comb(/‘# OUTPUT: «’ <( <-[»]>* )> ‘»’/)».trans(‘␤’ => “\n”);
        my $readable = @expected == $code.comb(/‘#’ \h* ‘OUTPUT:’/);
        my (:$status, :$printed, :$finished) := ran($dedented, |Map.new(($comment<config> // ‘’).Str.EVAL // ()));

        ok $status == 0 && $finished && $readable && in-order($printed, @expected),
           “{@expected ?? ‘Output matches’ !! ‘No exceptions thrown in’} code block {$i + 1} ”
           ~ “from $file-name, line $line”
        or diag join “\n”, (“expected: @expected.join(‘ … ’)” if @expected),
                          (‘an OUTPUT comment is not of the form # OUTPUT: «…»’ if !$readable),
                          “printed:  $printed”, “status:   {$status}{‘, before the end of the block’ if !$finished}”
    }
    flunk “The doctest comment in $file-name, line {1 + .prematch.comb(/\n/)}, has a block of Raku after it”
        for $parsed<stray>.list;
}

#| Whether the expected texts are whole lines of what was printed, with any lines between them, but
#| with none before or after an empty text
sub in-order(Str $printed, @expected) {
    my sub whole-lines($_) { .lines.map({ “$_\n” }).join }
    my @parts   = @expected.map({ $_ && “^^ {whole-lines($_).raku}” });
    my $pattern = (‘^’, |@parts, ‘$’).rotor(2 => -1).map(-> ($a, $b) { ‘.*’ x ?($a && $b), $b }).flat.join(‘ ’);
    whole-lines($printed) ~~ /^ <$pattern>/
}

#| What the code prints, its exit status, and whether it ran to its end.  It is run as a program of its
#| own, which finds the modules that this one finds.  A MAIN in it is not called, so an example can show one.
sub ran(Str $code, Str :$hidden = ‘’) {
    # EVAL cannot raise the language version
    my $version = ($code, $hidden).map(*.match(/^ [\s | ‘#’ \N* \n]* <( ‘use v6’ <-[;\n]>* ‘;’ )>/)).first(?*) // ‘’;
    my $program = (|(“$hidden.chomp()\n” if $hidden), $code)».subst($version, ‘’).join;
    my @lib     = $*REPO.repo-chain.grep(CompUnit::Repository::FileSystem).map({ “-I{.prefix}” });
    my $end     = “[end of block {(^10¹⁵).pick}]”;
    my $proc    = run $*EXECUTABLE, |@lib, ‘-e’, $version ~ “\@*ARGS[0].EVAL; print '$end'”, $program,
                      :merge, :bin;
    my $bytes   = $proc.out.slurp(:close);
    my $printed = (try $bytes.decode) // $bytes.decode(‘utf8-c8’);   # (which can split the \r\n of Windows in two)
    %(:printed($printed.subst($end, ‘’)), :finished($printed.contains($end)), :status($proc.exitcode || $proc.signal))
}
