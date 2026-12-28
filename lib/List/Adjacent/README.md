# _::List::Adjacent

Provides a `group-adjacent` function that splits a list into groups of neighboring elements that
have the same key: log lines by level, say, or a sorted list by first letter.

```raku
use _ <&group-adjacent>;

my @log = 'INFO start', 'ERROR disk full', 'ERROR disk on fire', 'INFO stop';

for group-adjacent(@log, :by(*.words.head)) -> (:key($level), :value(@lines)) {
    say "$level: {+@lines}" }
# OUTPUT: «INFO: 1␤ERROR: 2␤INFO: 1»
```

The result is a `Seq` of `Pair`s, each with a key and the `List` of the elements in that group.
Unlike `.classify`, `&group-adjacent` keeps the groups in order and doesn't join groups that are
apart, such as the two for `INFO`.  Unlike `.squish`, it keeps every element.

`:by` takes any `Callable` that returns the key of an element.  Without it, each element is its own
key:

```raku
use _ <&group-adjacent>;

say group-adjacent(<a a b b b a>).map({ .key ~ .value.elems }).join; # OUTPUT: «a2b3a1»
```

## Which keys are the same

Keys are compared with [`eqv`](https://docs.raku.org/routine/eqv), so they need the same type and
the same value: `1`, `1.0` and `'1'` are three different keys.  If your list mixes types, convert
the key, for example with `:by(~*)`.

A key can also be a list, which lets you group by several things at once:

```raku
use _ <&group-adjacent>;

my @people = { :name<Ann>, :city<Rome>, :age(30) }, { :name<Bob>, :city<Rome>, :age(30) },
             { :name<Cy>,  :city<Rome>, :age(41) };

say group-adjacent(@people, :by({ .<city>, .<age> })).map(*.value.map(*.<name>));
# OUTPUT: «((Ann Bob) (Cy))»
```

But it can't be a `Seq`, such as the result of `.comb`; add `.List`.

## Lazy lists

Groups are made as you ask for them, so an infinite list is fine:

```raku
use _ <&group-adjacent>;

say group-adjacent(1..∞, :by(*.sqrt.Int)).head(3).map(*.value);
# OUTPUT: «((1 2 3) (4 5 6 7 8) (9 10 11 12 13 14 15))»
```

With live input, you get a group only when the first element of the next one arrives.
