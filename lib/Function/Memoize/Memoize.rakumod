unit module Function::Memoize;

our sub memoize(&fn, Real :$max-size where { $_ ≥ 1 and $_ ~~ Int | ∞ } = ∞) is export {
    my %cache;   # key => (the objects that the key identifies => result)
    my @oldest-first;
    my $lock = Lock.new;

    sub (|args) {
        my $key = key((args.list, args.hash), :seen(my @objects));
        with $lock.protect({ %cache{$key} }) { return .value }

        # The lock is not held here, so &fn can recurse, wait for other threads, or be slow
        my \result = reusable(fn(|args));
        return result if result ~~ Failure;

        $lock.protect({
            without %cache{$key} {   # another thread may have been faster; if so, its result stays
                %cache{@oldest-first.shift}:delete if @oldest-first ≥ $max-size;
                @oldest-first.push($key);
                %cache{$key} = @objects.item => result }
            %cache{$key} }).value }
}

# A Seq, HyperSeq or RaceSeq can be read only once, a List many times
sub reusable(Mu \result) {
    if result !~~ Sequence:D { result<> }
    elsif result.is-lazy { result.cache }
    else                 { result.eager }}

# Containers are identified by type, current contents and added attributes; anything else by .WHICH,
# which includes the type.
# An object's .WHICH can be reused once the object is garbage collected, so @seen keeps each one alive.
sub key(Mu \arg, :@seen! --> Str) {
    my @parts = do given arg {
        # First, since any([1], [2]) ~~ List:D.  This block runs for each value, and makes a Junction of keys
        when Junction:D             { return (-> Any \value { key(value, :@seen) })(arg).raku }
        when Pair:D                 { (.key, .value).map: { key($_, :@seen) } }
        when Map:D | QuantHash:D    { .pairs.map({ key($_, :@seen) }).sort }
        when List:D | array:D | Buf:D { .elems, .?shape.raku, |.map({ key($_, :@seen) }) }
        default                     { @seen.push(arg<>); return arg.WHICH.Str }};

    # The attributes that a subclass or a mixin adds to a core container
    @parts.append: arg.^attributes.grep({ .package !=== CORE::{.package.^name} })
                                  .map({ key(.get_value(arg), :@seen) });

    # `f([1, 2])` and `f($[1, 2])` differ for a slurpy &f.  The lengths keep ("a", "b") and ("a,b",) apart
    (arg.VAR.^name, arg.WHAT.WHICH.Str, |@parts).map({ "{.chars}:$_" }).join
}
