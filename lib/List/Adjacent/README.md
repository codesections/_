# _::List::Adjacent

Provides a `group-adjacent` function that splits a list into groups of neighboring elements that have
the same key: log lines by day, say, or a sorted list by first letter.

```raku
use _ <&group-adjacent>;

my @log = '09:15 start', '09:40 stop', '10:05 start', '09:59 clock set back';

for group-adjacent(@log, :by(*.substr: 0, 2)) -> (:key($hour), :value(@lines)) {
    say "$hour: @lines.join(', ')" }
# OUTPUT: «09: 09:15 start, 09:40 stop␤10: 10:05 start␤09: 09:59 clock set back»
```

The result is a `Seq` of `Pair`s, each with a key and the `List` of the elements in that group.  Unlike
`.classify`, `&group-adjacent` keeps the groups in order and doesn't join groups that are apart (there
are two for `09` above).  Unlike `.squish`, it keeps every element.

`:by` is called once for each element, in order.  Without it, each element is its own key:

```raku
use _ <&group-adjacent>;

say group-adjacent(<a a b b b a>).map({ .key ~ .value.elems }).join; # OUTPUT: «a2b3a1»
```

## Which keys are the same

Keys are compared with [`eqv`](https://docs.raku.org/routine/eqv), so they're the same if they have the
same type and the same value.  That means that a key can be a list, which lets you group by several
things at once:

```raku
use _ <&group-adjacent>;

my @people = { :name<Ann>, :city<Rome>, :age(30) }, { :name<Bob>, :city<Rome>, :age(30) },
             { :name<Cy>,  :city<Rome>, :age(41) };

say group-adjacent(@people, :by({ .<city>, .<age> })).map(*.value.map(*.<name>));
# OUTPUT: «((Ann Bob) (Cy))»
```

It also means that `1`, `1.0` and `'1'` are three different keys.  If your list mixes types, convert the
key, for example with `:by(+*)` or `:by(~*)`.

## Lazy lists

Groups are made as you ask for them, and an infinite list is fine:

```raku
use _ <&group-adjacent>;

say group-adjacent(1..∞, :by(*.sqrt.Int)).head(3).map(*.value);
# OUTPUT: «((1 2 3) (4 5 6 7 8) (9 10 11 12 13 14 15))»
```

## Good to know

  * A group is returned once it's complete, that is, when the first element of the next group has been
    read (or the list has ended).  A group that never ends is never returned.
  * A key can't be a `Seq`, such as the result of `.map` or `.comb`, because a `Seq` can be read only
    once.  Add `.List`: `:by(*.comb(/\d+/).List)`.
  * The groups hold the elements as they were when the group was made; assigning to an element of the
    array later doesn't change them.
