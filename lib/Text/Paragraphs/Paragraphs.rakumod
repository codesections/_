unit module Text::Paragraphs;

my token bullet       { [ <[- + *]> | \d\d? '.' <!before \d> ] \h* }
my token blank-line   { ^^ \h* [\n | $ ] }
my token rest-of-line {    \N* [\n | $ ] }
my token continuation-line($indent) {
                        ^^ \h ** {$indent} <!before <bullet>> \S <rest-of-line> }
my token paragraph {
    :my $indent;
    <blank-line>* $<ws>=[\h*] <bullet>?
    # A bullet's other lines can be indented as far as its text; those of plain text, less than its first line
    { $indent = $<bullet> ?? $<ws>.chars .. "$<ws>$<bullet>".chars !! 0 ..^ $<ws>.chars }
    $<text>=[ <rest-of-line> <continuation-line($indent)>* ] <blank-line>* }

our proto paragraphs(|) is export {*}

multi paragraphs(Str:D $_, :$chomp=True, Real:D :$limit is copy =∞ --> Seq()) {
    my $pos = 0;
    gather until $pos ≥ .chars or $limit ≤ 0 {
        $pos = .match(&paragraph, :$pos).to;
        # Indentation shows how deep a bullet is, but for plain text it only separates paragraphs
        my $paragraph = $chomp ?? ($<bullet> ?? "$<ws>$<bullet>$<text>" !! ~$<text>).trim-trailing !! ~$/;
        if $paragraph { take $paragraph; $limit-- }}
}

multi paragraphs(Cool:D       $c, :$chomp=True, Real:D :$limit=∞) { $c.Str.&paragraphs: :$chomp:$limit }
multi paragraphs(IO::Path:D   $p, :$chomp=True, Real:D :$limit=∞, :$enc='utf8') {
    $p.slurp(:$enc).&paragraphs: :$chomp:$limit }
multi paragraphs(IO::Handle:D $h, :$chomp=True, Real:D :$limit=∞, :$close=False) {
    $h.slurp(:$close).&paragraphs: :$chomp:$limit }
