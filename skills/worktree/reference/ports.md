# Ports

Only when `portBase` is set. The slot is the lowest number from 0 that no dialed branch holds,
checked in every repository of the workspace. Record it on the branch, the same slot in each repository:

```sh
git config --get-regexp '^branch\..*\.dialedslot$'
git config branch.<branch>.dialedslot <slot>
```

An empty list means slot 0. The block is `portBase + slot * portStep` to that plus `portStep - 1`.
Tell the user the range, and, when the project's docs name the variable its ports come from (such as
`PORT` in `.env.example`), how to set it there. Write no env file yourself.
