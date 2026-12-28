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

    # Not always lazy, because a lazy Seq has no .elems.  (@list.is-lazy would read all of a gather)
    groups.lazy-if(@list.iterator.is-lazy)
}
