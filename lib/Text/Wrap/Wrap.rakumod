use Text::Paragraphs:ver<0.0.3+>:auth<zef:codesections>;
unit module Text::Wrap;

our proto wrap-words(|) is export  {*}
multi wrap-words( Str $_, Int :length($max-len)=80, Int :$indent=0, Str :$prefix=' 'x $indent,
                  Bool :$keep-paragraphs=False, Bool :$reflow-all=False, Bool :$keep-newlines=False
                  --> Str:D) {
    PRE { only_one_mode_allowed:               $keep-newlines + $keep-paragraphs + $reflow-all ≤ 1 }
    PRE { cannot_set_both_indent_and_prefix:   $indent == 0 or ' 'x $indent eq $prefix             }

    my $text = .subst: /^ [\h* \n]+/;   # leading blank lines; the first paragraph keeps its indentation
    join '', map {.&wrap-paragraph(:$max-len:$prefix)},
        do if $keep-newlines { $text.lines(:!chomp) }
        elsif $reflow-all    { $text.trim-leading.subst: /\n <( \h+/, '', :g }
        else                 { $text.&paragraphs(:!chomp) }   # the same as :keep-paragraphs
}

#| Greedily fills lines with the words of a Str that begins with (at most) one line's indentation
sub wrap-paragraph(Str $_, :$max-len, :$prefix) {
    # (A single regex for all three parts would be very slow for a long run of whitespace)
    my $indent  = ~.match: /^ \h*/;
    my $body    = .substr($indent.chars).trim-trailing;
    my $postfix = .substr: $indent.chars + $body.chars;
    return $_ unless $body;

    # After the first line, use the indentation that the second line had (if there was one)
    my $next-indent = $prefix ~ ($body ~~ / \n <( \h* / // $indent);
    my @lines       = $prefix ~ $indent;
    my $line-len    = display-length @lines.tail;

    for $body.match(/$<ws>=[\s*] $<word>=[\S+]/, :g) -> (:ws($space), :$word) {
        my $ws        = $space eq ' ' || $space ~~ /\n/ ?? ' ' !! ~$space;
        my $added-len = display-length $ws~$word;
        if $ws eq '' || $line-len + $added-len ≤ $max-len { @lines.tail ~= $ws~$word;
                                                       $line-len   += $added-len }
        else                                         { @lines.push: $next-indent~$word;
                                                       $line-len = display-length @lines.tail }}
    @lines.join("\n") ~ $postfix
}

#| Estimates a Str's display width.  This is in theory impossible (it depends on the font) but in practice
#| it typically works (most fonts behave reasonably).  See https://stackoverflow.com/questions/3634627
#| Note: Raku removes many 0-width codepoints for us by combining them during the NFC normalization
sub display-length($_) is pure {
   sum .comb.map: { when .ord < 0x1100                         { 1 } # Not needed, but much faster for most text
                    when 0x1160 ≤ .ord ≤ 0x11FF                { 0 } # Hangul Jamo medial vowels
                    when 0x1F1E6 ≤ .ord ≤ 0x1F1FF              { .codes } # A flag is a pair of these
                    when .uniprop('EastAsianWidth') eq 'W'|'F' { 2 }
                    default                                    { 1 }}}
