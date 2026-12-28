unit module Hash::Layers;

# The ** keeps each hash whole: a single * would flatten %a into its pairs
our sub merge-hashes(**@hashes --> Hash) is export {
    for @hashes.grep(Failure:D) { .so; .exception.throw }   # .so marks it as handled
    with @hashes.first(* !~~ Map:D, :k) {
        die "merge-hashes takes only hashes, but argument {$_ + 1} is of type @hashes[$_].^name()" }

    my %merged;
    for @hashes».pairs.flat -> (:$key, :$value) {
        %merged{$key} = $value       !~~ Map:D ?? $value
                     !! %merged{$key} ~~ Map:D ?? merge-hashes(%merged{$key}, $value)
                     !!                           merge-hashes($value) }   # a copy
    %merged
}
