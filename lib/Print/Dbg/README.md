# _::Print::Dbg

Provides the `dbg` function, an alternative to `say .raku` or Rakudo's
[`&dd`](https://docs.raku.org/programs/01-debugging#index-entry-dd).  `&dbg` accepts one or more Raku
expressions and prints the value of those expressions and the line on which it was called:

<!--doctest hidden => "use _;\n#line 1 example.raku\n" -->
```raku
# In file `example.raku` with this as line 1
dbg(42, 5, 'foo'.uc, 1+1);
# OUTPUT: «[example.raku: 2] (42, 5, "FOO", 2)␤»
```

When passed variables, `&dbg` also prints their types and names (an anonymous variable is just `$`):

<!--doctest hidden => "use _;\n#line 1 example.raku\n" -->
```raku
my $i = 42;
my @a = <a b c>;
dbg($i);      # OUTPUT: «[example.raku: 3] Int $i = 42␤»
dbg($i, @a);  # OUTPUT: «[example.raku: 4] (Int $i=42, Array @a=["a", "b", "c"])␤»
```

The output goes to standard error.  Called without arguments, `&dbg` prints `()`, which still shows
that the line was reached.

The biggest difference between `&dbg` and `&dd` is that `&dbg` returns the value(s) it was called
with, which lets you print an expression without preventing other parts of the code from using that
expression.  For example, you can use `&dbg` to see the value of `$arg2` in the expression below
without interfering with the call to `&some-function`:

<!--doctest hidden => "use _; sub some-function(*@a) \{ say @a.sum }; my (\$arg1, \$arg2, \$arg3) = 1, 2, 3;\n#line 1 example.raku\n" -->
```raku
some-function($arg1, dbg($arg2), $arg3);
# OUTPUT: «[example.raku: 1] Int $arg2 = 2␤»
```
