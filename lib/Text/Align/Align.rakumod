unit module Text::Align;

our proto align-columns(|) is export {*}

multi align-columns(Str:D $text, :$separator, |options) {
    samewith $text.lines.map({ $separator.defined ?? .split($separator)».trim !! .words }), |options
}

multi align-columns(@rows, :$justify = 'left', UInt:D :$gap = 1 --> Str:D) {
    die "Expected a list of cells for each row, not a Str like {@rows.head.Str.raku} (a single row needs a trailing comma)"
        if @rows && all(@rows) ~~ Str;

    my @cells   = @rows.map({ [.list.map(*.Str)] });
    my @widths  = roundrobin(@cells.map(*.list)).map({ .map(&display-length).max });
    my @justify = $justify ~~ Iterable ?? |$justify !! $justify xx (+@widths || 1); # checked without rows, too

    die "Cannot justify a column {.raku} (only 'left', 'right' or 'center')"
        unless $_ ~~ any <left right center> for @justify;
    die "There are {+@widths} columns, but :justify has only {+@justify} values"
        if @justify < @widths;

    @cells.map({ (.list Z @widths Z @justify).map(&justified).join(' ' x $gap).trim-trailing }).join("\n")
}

sub justified(($cell, $width, $justify)) {
    my $space = $width - display-length $cell;
    my $left  = do given $justify { when 'left'   { 0            }
                                    when 'right'  { $space       }
                                    when 'center' { $space div 2 }}
    ' ' x $left ~ $cell ~ ' ' x ($space - $left)
}

#| Estimates a Str's display width (a copy of the private function in Text::Wrap, which explains it)
sub display-length($_) is pure {
   sum .comb.map: { when .ord < 0x1100                         { 1 } # Not needed, but much faster for most text
                    when 0x1160 ≤ .ord ≤ 0x11FF                { 0 } # Hangul Jamo medial vowels
                    when 0x1F1E6 ≤ .ord ≤ 0x1F1FF              { .codes } # A flag is a pair of these
                    when .uniprop('EastAsianWidth') eq 'W'|'F' { 2 }
                    default                                    { 1 }}}
