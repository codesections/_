unit module Text::Paragraphs;

my token bullet       { [ <[- + *]> | \d\d? '.' <!before \d> ] \h* }
my token blank-line   { ^^ \h* [\n | $ ] }
my token rest-of-line {    \N* [\n | $ ] }
my token continuation-line($indent) {
                        ^^ \h ** {$indent} <!before <bullet>> \S <rest-of-line> }

our proto paragraphs(|) is export {*}

multi paragraphs(Str $_, :$chomp=True, :$limit is copy =∞, :(:$pos is copy = 0) --> Seq()) {
    gather until $pos ≥ .chars or $limit ≤ 0 {
        m:p($pos)• <blank-line>* $<ws>=[\h*] <bullet>? •;
        # A bullet's other lines can be indented as far as its text; those of plain text, less than its first line
        my ($ws, $bullet) = ~$<ws>, ~($<bullet> // '');
        my $indent        = $bullet ?? $ws.chars .. "$ws$bullet".chars !! 0 ..^ $ws.chars;

        m:p($pos)• <blank-line>* \h* $<text>=[ <rest-of-line> <continuation-line($indent)>* ] <blank-line>* •;
        $pos = $/.to;
        # Indentation shows how deep a bullet is, but for plain text it only separates paragraphs
        my $paragraph = $chomp ?? (($ws if $bullet) ~ $<text>).trim-trailing !! ~$/;
        if $paragraph { take $paragraph; $limit-- }}
}

multi paragraphs(Cool       $c, :$chomp=True, :$limit=∞)               { $c.Str.&paragraphs: :$chomp:$limit }
multi paragraphs(IO::Path   $p, :$chomp=True, :$limit=∞, :$enc='utf8') {
    $p.slurp(:$enc).&paragraphs: :$chomp:$limit }
multi paragraphs(IO::Handle $h, :$chomp=True, :$limit=∞, :$close=False) {
    $h.slurp(:$close).&paragraphs: :$chomp:$limit }
