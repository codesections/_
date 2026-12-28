# _::Hash::Layers

Provides a `merge-hashes` function that merges nested hashes.  It's meant for settings that come in
layers: the defaults, then a configuration file, then the command line.

```raku
use _ <&merge-hashes>;

my %defaults = server => { host => 'localhost', port => 80 }, colors => <red blue>;
my %config   = server => { port => 8080 },                    colors => ('green',);

my %settings = merge-hashes %defaults, %config;
say %settings<server><host>; # OUTPUT: «localhost»
say %settings<server><port>; # OUTPUT: «8080»
say %settings<colors>;       # OUTPUT: «(green)»
```

(With `%(|%defaults, |%config)`, the second `server` would replace the first, and the host would be
lost.)

There's one rule: hashes are merged from left to right and, where both sides have a hash for the same
key, those two are merged in the same way; otherwise, the later value wins.  So a list replaces a list
(nothing is joined), and an undefined value replaces a defined one.

`&merge-hashes` takes any number of hashes.  If you have them in an array, slip them in:

```raku
use _ <&merge-hashes>;

my @layers = { :1a }, { b => { :2c } }, { b => { :3d } };
say merge-hashes(|@layers).raku; # OUTPUT: «{:a(1), :b(${:c(2), :d(3)})}»
```

Anything that isn't a hash is an error, including a list of pairs:

```raku
use _ <&merge-hashes>;

my %config = :1a;
try merge-hashes %config, %config.pairs;
say $!.message; # OUTPUT: «merge-hashes takes only hashes, but argument 2 is of type Seq»
```

If an argument is a `Failure`, because the call that loads the configuration failed, `&merge-hashes`
throws the error in it.

## Good to know

  * The result is a new `Hash`, and so is every hash nested in it, so you can change them without
    changing the hashes that you passed (which `&merge-hashes` doesn't change either).
  * Other values are _not_ copied.  An array in the result is the same array as in the input, and so are
    any hashes inside that array.
  * A `Map` counts as a hash, and so does an object of a class that inherits from `Map` or `Hash`; both
    become a plain `Hash` in the result.  A `Set`, `Bag`, `Mix` or `Pair` is a value like any other.
  * The keys of the result are strings, even if you pass a hash with keys of another type.
  * A pair written directly in the call (`merge-hashes %config, port => 80`) is a named argument to Raku,
    and an error here.  Write `{ port => 80 }`.
