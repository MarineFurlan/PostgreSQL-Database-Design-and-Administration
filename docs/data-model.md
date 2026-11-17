**Admin and co-admin roles**
- Maximum one administrator: partial unique index.
- Minimum one administrator: deferred constraint trigger.
- If an admin leave, if possible, a co-admin is promoted admin.
- Between 0 and 10 co-administrators per family tree
- A customer can only have one membership per family tree.

**Parent-child associations**
- 1 parent and its child belong to the same family tree
- 1 individual can't be its own child
- 1 child has a maximum of 1 male parent
- 1 child has a maximum of 1 female parent
- 1 parent can have many children
- father/mother role is determined by the individual's gender