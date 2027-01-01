# ids in frames whose column labels are not all different strings

skip_if_not_installed("reticulate")

label_frames <- function() {
  skip_if_not(reticulate::py_module_available("pandas"))
  reticulate::py_run_string(local = TRUE, convert = FALSE, "
import pandas as pd
big = 720575940621039145
number = pd.DataFrame({0: [big, big + 1], 1: ['a', 'b'], 'x': [1, 2]})
nullable = pd.DataFrame({0: pd.Series([big, None], dtype='Int64')})
obj = pd.DataFrame({0: pd.Series([big, 2], dtype=object)})
repeated = pd.DataFrame([[big, 1], [big + 1, 2]], columns=['a', 'a'])
same_text = pd.DataFrame([[big, 1], [big + 1, 2]], columns=[0, '0'])
pair = pd.DataFrame({('a', 'b'): [big, 1]})
date = pd.DataFrame({0: pd.to_datetime(['2024-01-01', '2024-01-02'])})
empty = pd.DataFrame({0: pd.Series([], dtype='int64')})
indexed = pd.DataFrame({0: [big]}, index=pd.Index([big + 1]))
")
}
bigids <- c("720575940621039145", "720575940621039146")

test_that("pandas2df keeps large ids in columns with a number as label", {
  py <- label_frames()
  out <- pandas2df(py$number)
  expect_named(out, c("0", "1", "x"))
  expect_s3_class(out[["0"]], "integer64")
  expect_identical(as.character(out[["0"]]), bigids)
  expect_identical(out[["1"]], c("a", "b"))
  expect_identical(out$x, 1:2)
  # the python object keeps its own labels
  expect_identical(reticulate::py_to_r(py$number$columns$tolist()[0]), 0L)

  expect_identical(as.character(pandas2df(py$nullable)[["0"]]), c(bigids[1], NA))
  expect_identical(as.character(pandas2df(py$obj)[["0"]]), c(bigids[1], "2"))
  expect_identical(pandas2df(py$number, bigint = "character")[["0"]], bigids)
  expect_identical(as.character(pandas2df(py$pair)[[1]]), c(bigids[1], "1"))
  expect_s3_class(pandas2df(py$date)[["0"]], "POSIXct")
  expect_identical(dim(pandas2df(py$empty)), 0:1)
})

test_that("pandas2df keeps large ids in columns with the same label", {
  py <- label_frames()
  for (df in list(pandas2df(py$repeated), pandas2df(py$same_text))) {
    expect_identical(as.character(df[[1]]), bigids)
    expect_identical(df[[2]], 1:2)
  }
  expect_named(pandas2df(py$repeated), c("a", "a"))
})

test_that("keep_index works when columns have a number as label", {
  skip_if_not_installed("tibble")
  out <- pandas2df(label_frames()$indexed, keep_index = TRUE, tibble = TRUE)
  expect_named(out, c("index", "0"))
  expect_identical(as.character(out$index), bigids[2])
  expect_identical(as.character(out[["0"]]), bigids[1])
})

test_that("pandas2df keeps large ids in Arrow columns with blanks", {
  skip_if_not(reticulate::py_module_available("pandas"))
  skip_if_not(reticulate::py_module_available("pyarrow"))
  py <- reticulate::py_run_string(local = TRUE, convert = FALSE, "
import pandas as pd
big = 720575940621039145
df = pd.DataFrame({
  'id': pd.Series([big, None, 5], dtype='int64[pyarrow]'),
  'uid': pd.Series([big, None, 5], dtype='uint64[pyarrow]'),
  'full': pd.Series([big, big, 5], dtype='int64[pyarrow]'),
  'small': pd.Series([1, None, 3], dtype='int64[pyarrow]'),
  'none': pd.Series([None, None, None], dtype='int64[pyarrow]')})
")
  out <- pandas2df(py$df)
  expect_named(out, c("id", "uid", "full", "small", "none"))
  expect_s3_class(out$id, "integer64")
  expect_identical(as.character(out$id), c(bigids[1], NA, "5"))
  expect_identical(as.character(out$uid), c(bigids[1], NA, "5"))
  expect_identical(as.character(out$full), c(bigids[1], bigids[1], "5"))
  expect_identical(out$small, c(1L, NA, 3L))
  expect_true(all(is.na(out$none)))
  expect_identical(pandas2df(py$df, bigint = "character")$id,
                   c(bigids[1], NA, "5"))
})
