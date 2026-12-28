unit module List::Adjacent;

our sub group-adjacent(@list, :&by = *.self --> Seq) is export {
    my \groups = gather {
        my $key;
        my @group is default(Nil);           # so that a Nil in the list stays Nil
        for @list -> \value {
            my \next-key = by(value)<>;      # <> because a variable that &by returns may change later
            if @group and next-key !eqv $key {
                take ($key => @group.List);  # .List makes a copy
                @group = () }
            $key := next-key unless @group;
            @group.push: value }
        take ($key => @group.List) if @group }

    groups.lazy-if(@list.is-lazy)   # not always, because a lazy Seq has no .elems
}
