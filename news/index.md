# Changelog

## nat.python 0.3.0.9000 (development version)

- [`rids2pyint()`](https://flyconnectome.github.io/nat.python/reference/rids2pyint.md)
  now sends round `numeric` ids such as `100000` or `3e9` correctly. For
  fewer than 10,000 ids they were written in scientific notation, so
  Python received 1 or 3 and any later ids were dropped.
- [`rids2pyint()`](https://flyconnectome.github.io/nat.python/reference/rids2pyint.md)
  now gives an error when an id is missing or cannot be converted
  exactly. Such ids used to be sent as a different id, or dropped along
  with any later ids.
- [`rids2pyint()`](https://flyconnectome.github.io/nat.python/reference/rids2pyint.md)
  now passes through every numpy array. Those made with
  `reticulate::import("numpy")` used to give an empty result.
- [`pandas2df()`](https://flyconnectome.github.io/nat.python/reference/pandas2df.md)
  returns a column of dicts with a single key as a list. It used to give
  the Python text of each dict, e.g. `"{'id': 5}"`.
- [`pandas2df()`](https://flyconnectome.github.io/nat.python/reference/pandas2df.md)
  keeps the value of integers inside list, tuple, dict and array cells.
  Python integers of 2^31 or more were silently cut down to their low 32
  bits (e.g. the id 720575940621039145 became 241759785), those in numpy
  arrays were rounded from 2^53, and those in lists were an error from
  2^63. They now come back as `double`, or as `character` from 2^53.
  This applies to the default in-memory conversion, not to
  `use_arrow = TRUE`.
- [`pandas2df()`](https://flyconnectome.github.io/nat.python/reference/pandas2df.md)
  keeps large ids in columns whose label is a number, such as `0`, or is
  used more than once. They were rounded, or lost if the column had
  blanks. Frames mixing numbers and text as labels could also be an
  error.
- [`pandas2df()`](https://flyconnectome.github.io/nat.python/reference/pandas2df.md)
  keeps large ids in Arrow columns (`int64[pyarrow]`) that have blanks.
  They were rounded.
- [`pandas2df()`](https://flyconnectome.github.io/nat.python/reference/pandas2df.md)
  returns `object` columns of Python `True`/`False` as logical, with
  `NA` for blanks. They used to come back as the text
  `"True"`/`"False"`.

## nat.python 0.3.0

- [`simple_python()`](https://flyconnectome.github.io/nat.python/reference/simple_python.md)
  now pins the managed environment’s Python interpreter to a known-good
  version (new `python_version` argument, default `"3.12"`, overridable
  via `options(nat.python.python_version=)`) instead of letting
  reticulate pick, which on a fresh install can be a bleeding-edge
  Python that key packages do not yet support. An existing environment
  at a different version is kept, with a warning pointing at
  `simple_python("cleanenv")`
  ([\#10](https://github.com/flyconnectome/nat.python/issues/10)).
- [`pandas2df()`](https://flyconnectome.github.io/nat.python/reference/pandas2df.md)
  now converts pandas extension-array columns that reticulate leaves
  unconverted, in particular pandas 3.0’s default Arrow-backed string
  dtype (PDEP-14): string columns become R character vectors and other
  Arrow columns (e.g. `int64[pyarrow]` ids) map to the same R types as
  their native-dtype equivalents
  ([\#9](https://github.com/flyconnectome/nat.python/issues/9)).
- [`simple_python()`](https://flyconnectome.github.io/nat.python/reference/simple_python.md)
  pins the baseline install to `pandas < 3` for now. Although
  [`pandas2df()`](https://flyconnectome.github.io/nat.python/reference/pandas2df.md)
  handles pandas 3.0, the pin is retained as a caution while the wider
  ecosystem settles on pandas 3; lift it (back to `pandas`) once ready.
- CI now provisions Python through
  [`simple_python()`](https://flyconnectome.github.io/nat.python/reference/simple_python.md)
  itself (the end-user path), rather than a bespoke
  [`reticulate::py_install()`](https://rstudio.github.io/reticulate/reference/py_install.html)
  call.
- Testing: added a test-coverage workflow reporting to Codecov
  ([\#5](https://github.com/flyconnectome/nat.python/issues/5)) and
  substantially expanded coverage of previously-untested paths, from 34%
  to 66% ([\#6](https://github.com/flyconnectome/nat.python/issues/6)).

## nat.python 0.2.0

First tagged release. A small shared layer of Python interoperability
and environment management for the natverse, built on reticulate.
fafbseg, bancr and seatabler depend on it for both concerns.

### Python environment management

- [`simple_python()`](https://flyconnectome.github.io/nat.python/reference/simple_python.md)
  provisions and manages a shared miniconda environment, with curated
  bundles for the FlyWire/connectomics ecosystem: `"basic"`
  (cloud-volume + seatable_api + CAVEclient), `"full"` (+ navis +
  fafbseg), `"extra"` (+ skeletonisation tooling), `"minimal"` (just
  pandas, nat.python’s own baseline; numpy rides in with it), and
  `"none"` for an env with no bundle.
- [`check_reticulate()`](https://flyconnectome.github.io/nat.python/reference/check_reticulate.md)
  checks a usable Python is available, guiding users to
  [`simple_python()`](https://flyconnectome.github.io/nat.python/reference/simple_python.md)
  when not.

### Module management

- [`check_module()`](https://flyconnectome.github.io/nat.python/reference/check_module.md)
  — install/load gate that checks whether a module is present (from
  distribution metadata, without importing), imports it, and on absence
  offers to install it or errors with guidance.
- [`module_available()`](https://flyconnectome.github.io/nat.python/reference/module_available.md),
  [`module_version()`](https://flyconnectome.github.io/nat.python/reference/module_version.md)
  /
  [`forget_module_version()`](https://flyconnectome.github.io/nat.python/reference/module_version.md),
  [`py_module_info()`](https://flyconnectome.github.io/nat.python/reference/py_module_info.md)
  for introspecting the environment.

### Data conversion

- [`pandas2df()`](https://flyconnectome.github.io/nat.python/reference/pandas2df.md)
  converts pandas `DataFrame`s to R, recovering 64-bit id columns as
  `bit64`, flattening object/numpy columns and coercing datetimes.
  - Fast-path for pandas nullable `Int64`/`UInt64` extension columns,
    which reticulate otherwise converts cell-by-cell (~24x faster on
    large id-heavy frames; output byte-for-byte identical).
  - A `bigint` argument and unified integer-column classification.
- [`null2na()`](https://flyconnectome.github.io/nat.python/reference/null2na.md)
  helper for `None` → `NA`.

### 64-bit id marshalling

- [`pyids2bit64()`](https://flyconnectome.github.io/nat.python/reference/pyids2bit64.md),
  [`rids2pyint()`](https://flyconnectome.github.io/nat.python/reference/rids2pyint.md),
  [`rids2raw()`](https://flyconnectome.github.io/nat.python/reference/rids2raw.md)
  round-trip large integer identifiers between R (`bit64`), numpy and
  raw bytes without precision loss;
  [`int64_overflows()`](https://flyconnectome.github.io/nat.python/reference/int64_overflows.md)
  flags values that would overflow.

### Datetime

- [`ts2pydatetime()`](https://flyconnectome.github.io/nat.python/reference/ts2pydatetime.md)
  converts R timestamps to Python datetimes.
