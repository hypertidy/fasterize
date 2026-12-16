# row window must be inside the grid

    Code
      burn_rows(input, grid, row = 0L, nrows = 10L)
    Condition
      Error:
      ! row window is outside the grid

---

    Code
      burn_rows(input, grid, row = 115L, nrows = 10L)
    Condition
      Error:
      ! row window is outside the grid

---

    Code
      burn_rows(input, grid, row = 1L, nrows = 0L)
    Condition
      Error:
      ! row window is outside the grid

