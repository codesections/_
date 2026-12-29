unit module Test::Doctest::Markdown;
use Test;

my grammar Markdown {
    token TOP     { [<example> || <.other> || <stray> || \N* \n]* }
    token example { [<comment> [\h* \n]*]? <open> \h* [:i raku] » \N* \n {}
                    $<code>=[[<!close($<open>)> \N* \n]*] [<.close($<open>)> || $] }    # the last can lack its end
    # Stops at any mark: if that has an info string (```raku), <open> was no fence, or was never closed
    token other   { <open> \N* \n {} [<!mark($<open>)> \N* \n]* <.close($<open>)> }
    token stray   { <.margin> ‘<!--’ \h* ‘doctest’ » \N* \n }                           # not part of an example
    token comment { <.margin> ‘<!--’ \h* ‘doctest’ » $<config>=[[<!before ‘-->’ \h* \n> .]*] ‘-->’ \h* \n }
    token open    { <margin> $<fence>=[‘`’ ** 3..* <!before <-[`\n]>* ‘`’> || ‘~’ ** 3..*] }
    token margin  { [\h || ‘>’ || <[-+*]> \h || \d+ <[.)]> \h]* }                       # of lists and quotations
    token close($open) { <.mark($open)> \h* \n }
    token mark($open) { $<in>=[<[\h>]>*] $<fence>=[‘`’+ || ‘~’+]
                        <?{ $<fence>.starts-with($open<fence>) && $<in>.chars ≤ $open<margin>.chars + 3 }> }
}

#| Test every block of Raku in a Markdown file, each as a program of its own
our proto doctest(|) is export {*}
multi doctest(IO::Path $file) is test-assertion { doctest($file.slurp, :file-name($file.relative)) }

multi doctest(Str $markdown, :$file-name = ‘<anon>’) is test-assertion {
    my $parsed = Markdown.parse(“$markdown\n”);
    flunk “$file-name has a block of Raku to test”
        or diag ‘(A Str is taken as Markdown; to test a file, pass an IO::Path)’ if !$parsed<example>;
    for $parsed<example>.kv -> $i, (:$code, :$open, :$comment = %(), *%) {
        my $block    = “code block {$i + 1} from $file-name, line {1 + $code.prematch.comb(/\n/)}”;
        CATCH { default { die “Can't test $block: {.message}” } }   # such as a misspelt option
        my $dedented = $code.subst(/^^ <[\h>]> ** {0..$open<margin>.chars}/, ‘’, :g);
        my @expected = $code.comb(/‘# OUTPUT: «’ <( <-[»]>* )> ‘»’/)».trans(‘␤’ => “\n”);
        my $readable = @expected == $code.comb(/:i ‘#’ <[|=]>? \h* ‘output’ s? \h* <[:«]>/);   # also if not quite right
        my (:$status, :$printed, :$finished) := ran($dedented, |Map.new(($comment<config> // ‘’).Str.EVAL // ()));

        ok $status == 0 && $finished && $readable && in-order($printed.lines, @expected),
           “{@expected ?? ‘Output matches’ !! ‘No exceptions thrown in’} $block”
        or diag join “\n”, (“expected: @expected.join(‘ … ’)” if @expected),
                          (‘an OUTPUT comment is not of the form # OUTPUT: «…»’ if !$readable),
                          “printed:  $printed”, “status:   {$status}{‘, before the end of the block’ if !$finished}”
    }
    flunk “The doctest comment in $file-name, line {1 + .prematch.comb(/\n/)}, ends in --> before a block of Raku”
        for $parsed<stray>.list;
}

#| Whether the expected texts are whole lines of the printed ones, in order, with none printed where one is empty
sub in-order(@printed, @expected) {
    my @ends   = 0;                  # after how many lines the text before can end
    my @starts = 0 .. @printed;      # … and this one can start
    for @expected».lines -> @text {  # (a regex could take forever: it tries every combination of equal lines)
        @ends   = @starts.grep({ @printed[$_ ..^ $_ + @text] ~~ @text }).map(* + @text) if @text;
        @starts = @text && @ends ?? @ends[0] .. @printed !! @ends;
    }
    @printed.elems ∈ @starts
}

#| What the code prints, its exit status, and whether it ran to its end.  It is run as a program of its
#| own, which finds the modules that this one finds.  A MAIN in it is not called, so an example can show one.
sub ran(Str $code, Str :$hidden = ‘’) {
    my @parts   = ($hidden.chomp, $code).grep(?*);
    # EVAL cannot raise the language version, so it goes outside
    my $version = @parts.reverse.map(*.match(/^ [\s | ‘#’ \N* \n]* <( ‘use v6’ <-[;\n]>* ‘;’ )>/)).first(?*) // ‘’;
    my $program = @parts».subst($version, ‘’).join(“\n”);
    my @lib     = $*REPO.repo-chain.grep(CompUnit::Repository::FileSystem).map({ “-I{.prefix}” });
    my $end     = “[end of block {(^10¹⁵).pick}]”;
    my $proc    = run $*EXECUTABLE, |@lib, ‘-e’, $version ~ “\@*ARGS.shift.EVAL; print '$end'”, $program,
                      :merge, :bin;
    # (utf8-c8 can split the \r\n of Windows in two; and after a \r\n, &diag wouldn't put a # before the next line)
    my $printed = ((try .decode) // .decode(‘utf8-c8’)).subst(“\r\n”, “\n”, :g) given $proc.out.slurp(:close);
    %(:printed($printed.subst($end, ‘’)), :finished($printed.contains($end)), :status($proc.exitcode || $proc.signal))
}
