unit module File::Walk;

our sub find-files(IO() $dir = '.', Mu :$test = *.f, Mu :$skip = any() --> Seq) is export {
    # The current entry is taken before the walk looks inside it, so a caller may delete or rename it first
    sub walk($dir) {
        for $dir.dir.sort(*.basename) {
            next     if $_ ~~ $skip;
            .take    if $_ ~~ $test;
            walk($_) if .d && !.l }}   # .d is also true of a link to a directory

    # Checked here because the gather runs only when the Seq is read.  (.WHAT, since ~~ threads over a junction)
    for :$test, :$skip { die "find-files: :{.key}({.value.raku}) is compared with each whole path, not with its name.  "
                           ~ "Write :{.key}(*.basename eq …)" if .value.WHAT ~~ Str|List|Setty }
    $dir.d or die X::IO::Dir.new: :path($dir.absolute), :os-error($dir.e ?? 'not a directory' !! 'no such directory');
    gather walk($dir)
}
