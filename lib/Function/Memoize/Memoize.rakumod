unit module Function::Memoize;

my subset PositiveIntOrInf of Real where { $_ ≥ 1 and $_ ~~ Int | ∞ }

our sub memoize(&fn, PositiveIntOrInf :$max-size = ∞) is export {
    my %cache;   # key => (the objects that the key identifies => result)
    my @oldest-first;
    my $lock = Lock.new;

    sub (|args) {
        my $key = key((args.list, args.hash), :keep-alive(my @objects));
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
# An object's .WHICH can be reused once the object is garbage collected, so @keep-alive collects each one.
sub key(Mu \arg, :@keep-alive! --> Str) {
    my &part  = { key($_, :@keep-alive) }
    my @parts = do given arg {
        # First, since any([1], [2]) ~~ List:D.  .THREAD makes a Junction of keys
        when Junction:D               { .THREAD(&part).raku }
        when Pair:D                   { .kv.map(&part) }
        when Map:D | QuantHash:D      { .pairs.map(&part).sort }
        when List:D | array:D | Buf:D {
            die X::Cannot::Lazy.new(:action('memoize a call with')) if .is-lazy;
            .elems, .?shape.raku, |.map(&part) }   # .elems shows where the added attributes begin
        # Type objects end here too; for some, such as Int:D, even .^does would die
        default                       { @keep-alive.push(arg<>); return arg.WHICH.Str }};

    # The attributes that a subclass or a mixin adds to a core container
    @parts.append: arg.^attributes.grep({ !(.package =:= CORE::{.package.^name}) }).map({ part .get_value(arg) });

    # `f([1, 2])` and `f($[1, 2])` differ for a slurpy &f.  The lengths keep ("a", "b") and ("a,b",) apart
    ((arg.VAR.^name if arg.^does(Iterable)), arg.WHAT.WHICH.Str, |@parts).map({ "{.chars}:$_" }).join
}
