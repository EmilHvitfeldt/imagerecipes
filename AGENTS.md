# NA

## This package

imagerecipes is an extension package for
[recipes](https://github.com/tidymodels/recipes) with preprocessing
steps for images. It is a standalone package and does not depend on, or
refer to, any other recipes extension package in its code or
documentation.

### The `image` class

Images live in a data frame column of class `imagerecipes_image`, a
vctrs list vector. Each element is either a reference (a file path,
nothing decoded) or pixels (an array with dim
`height x width x channels` at its native depth: `raw` for 8-bit,
`integer` for 16-bit, `double` only for float sources). `NULL` is the
missing element, so [`is.na()`](https://rdrr.io/r/base/NA.html) works on
the column.

- [`step_image_read()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_read.md)
  makes references and does not decode pixels.
- The first transform step decodes one image at a time and stores
  pixels. Extraction steps decode for the duration of the step and drop
  the pixels again.
- Decode through `image_decode_one()` only, so every step sees the same
  representation.
- No `magick` object is ever stored in a column or a recipe, because it
  is an external pointer. Convert at the step boundary.
- Steps do arithmetic on unit-range doubles (`pixels_as_double()`) and
  convert back.

### Reference packages

When you are unsure how to write a step, a
`prep()`/`bake()`/`tidy()`/[`print()`](https://rdrr.io/r/base/print.html)
method, a tunable method, an input check, or a test, look at how recipes
does it first. Prefer a local copy of the source if one is available
(for example a sibling directory or a cloned checkout), and otherwise
read it on GitHub.

The other recipes extension packages are also useful for conventions and
worked examples. The same applies: use a local copy if available,
otherwise GitHub.

- [textrecipes](https://github.com/tidymodels/textrecipes): steps for
  text data.
- [embed](https://github.com/tidymodels/embed): steps for embeddings and
  encodings.
- [themis](https://github.com/tidymodels/themis): steps for class
  imbalance. Its `R/misc.R` and `R/tunable.R` are good references for
  shared checks and tunable methods.
- [extrasteps](https://github.com/EmilHvitfeldt/extrasteps):
  miscellaneous steps that don’t fit elsewhere.

### Step constructor conventions

Constructors and `step_*_new()` functions follow the argument order used
by recipes, embed and textrecipes:
`recipe, ..., role, trained = FALSE, <step arguments>, <state placeholders = NULL>, columns = NULL, keep_original_cols, skip = FALSE, id = rand_id("<subclass>")`.

- Step arguments go after `role` and `trained`, never before them. The
  exception is a step that selects columns by bare name, which come
  right after `recipe`.
- Constructors only capture arguments. The exceptions are
  [`rlang::check_required()`](https://rlang.r-lib.org/reference/check_required.html)
  for required arguments, which can’t be stored when missing, and
  [`rlang::arg_match()`](https://rlang.r-lib.org/reference/arg_match.html)
  for arguments with a vector of choices as default. A single-choice
  argument is matched once, in the constructor, and `prep()` does not
  match it again. All other argument checks and any conversion before
  storing happen in `prep()`, with an explicit `arg` name. Untrained
  steps therefore hold the raw argument, so
  [`print()`](https://rdrr.io/r/base/print.html) and `tidy()` must
  convert it before use.
- Argument checks and helpers handle optional (`NULL`) arguments
  themselves, so `prep()` calls them unconditionally instead of wrapping
  them in `if (!is.null(...))`.
- `role` is `NA` for steps that modify columns in place (transforms,
  augmentation) and `"predictor"` for steps that create columns
  (extraction). Only column-creating steps have `keep_original_cols`,
  defaulting to `FALSE`.
- `step_*_new()` has no defaults, lists its arguments in the same order
  as the constructor, and passes every field to
  [`step()`](https://rdrr.io/r/stats/step.html) by name. `prep()` ends
  with a full `step_*_new()` call in that order too.
- A step never errors on a missing or unreadable image. It gives `NA`
  features or a missing image for that row, and its documentation says
  which.
- Augmentation steps default to `skip = TRUE`.

### Infrastructure test section

Each step test file ends with a `# Infrastructure ---` section. It
contains only generic boilerplate tests that apply to every step equally
(e.g. empty selection, printing, missing role columns). Tests that are
specific to the behavior of a particular step, such as tunable parameter
integration or edge cases in the step’s logic, must go above the
Infrastructure line.

### Figures

Every step has a pre-rendered figure at `man/figures/<step>.png` (kebab
case), built by `data-raw/figures.R` in the same PR that adds the step.
The script documents the style: a strip of one photo, original first,
then one cell for each variant worth comparing. Add a function for the
step to `figures` and include the figure in the step documentation with
`\if{html}{\figure{<step>.png}{options: alt='...'}}`. A step whose
effect can’t be seen (for example an extraction step) gets an entry with
a reason in `no_figure` instead. `tests/testthat/test-figures.R` fails
for a step with neither.

## Package development

### Key commands

(All these functions have been optimized for agentic use, so they can be
called directly without other arguments.)

``` r

# Executing code
devtools::load_all()
code

# Tests
devtools::test() # all tests
devtools::test(filter = "^{name}") # tests for files starting with {name}
devtools::test_active_file("R/{name}.R") # tests for R/{name}.R
devtools::test_active_file("R/{name}.R", desc = 'blah') # single test with exact description "blah" (no regexp)

# Test coverage
devtools::test_coverage() # all files
devtools::test_coverage_active_file("R/{name}.R") # coverage for R/{name}.R from tests in tests/testthat/test-{name}.R

# Documentation
devtools::document() # redocument package
pkgdown::check_pkgdown() # check website

# Run complete R CMD check
devtools::check()
```

### Running R

There are three possible ways to run code, listed in rough order of
desirability:

- If you’re running inside Posit Assistant or otherwise have an
  `executeCode()` tool available, use it to run code in a session that
  the user can also interact with.

- Otherwise, if an R REPL (e.g. `mcp__r__repl` or `btw::run_r`) is
  available, use that. Note that `mcp__r__repl` uses a sandbox that
  blocks network requests and reads/writes outside of the current
  directory.

- Otherwise, use `Rscript -e "code"`. On Windows, `Rscript -e` can
  segfault on multiline or complex code; in that case, write it to a
  temporary `.R` file and run `Rscript path/to/file.R`.

### Code style

- Follow the tidyverse style guide
- Always run `air format .` after generating code. (air is bundled with
  Positron so look there if you can’t otherwise find it.)
- Use the base pipe operator (`|>`), not the magrittr pipe (`%>%`).
- Use `\() ...` for single-line anonymous functions. For all other
  cases, use `function() {...}`.

### Test style

- Tests for `R/{name}.R` go in `tests/testthat/test-{name}.R`.
- All new code should have an accompanying test.
- If there are existing tests, place new tests next to similar existing
  tests.
- Strive to keep your tests minimal.
- Never put code in a `test-{name}.R` file outside of a `test_that()`
  block. Instead, use `tests/testthat/helper.R` or
  `tests/testthat/helper-{name}.R`.
- Always use `expect_identical()` over `expect_equal()`. Only fall back
  to `expect_equal()` with an explicit `tolerance` when exact comparison
  is genuinely impossible.
- Avoid `expect_true()` and `expect_false()` in favor of a specific
  expectation with a better failure message. A few expectations in newer
  releases that you might not know about are `expect_all_true()`,
  `expect_all_equal()`, and `expect_r6_class()`.
- When testing errors and warnings:
  - Only use `expect_error()` or `expect_warning()` if the error or
    warning has a known class.
  - Generally, prefer `expect_snapshot(error = TRUE)` for errors and
    `expect_snapshot()` for warnings because these allow the user to
    review the full text of the output.
- Avoid the `.package` argument to `local_mocked_bindings()`; this
  modifies the namespace of another package, which is not good practice.
  Instead create a mockable version of the function in the current
  package. See `?local_mocked_bindings` for more details.
- Tests use small synthetic images built in `helper.R`, never files from
  the network. The example data in `inst/extdata` is only used in
  `test-example-data.R`, in one end-to-end test in
  `test-recipe-integration.R`, and in examples, not in the unit tests of
  steps.

### Documentation

- Every user-facing function should be exported and have roxygen2
  documentation.
- Internal functions should not have roxygen documentation.
- Wrap roxygen2 comments to 80 characters.
- Keep the first paragraph of a step’s documentation (the description)
  to what the step computes or changes. Statements about the kind of
  step, such as “it is an extraction step”, that the new columns are
  predictors, or that pixels are not stored, go in a later paragraph.
- Whenever you add a new (non-internal) documentation topic, also add
  the topic to `_pkgdown.yml`.
- Always re-document the package after changing a roxygen2 comment.
- Use
  [`pkgdown::check_pkgdown()`](https://pkgdown.r-lib.org/reference/check_pkgdown.html)
  to check that all topics are included in the reference index.

### `NEWS.md`

- Every user-facing change should be given a bullet in `NEWS.md`.
- Changes that shouldn’t get a bullet:
  - Small documentation changes.
  - Internal refactorings.
  - Fixes to bugs introduced in the current dev version.
- Each bullet should briefly describe the change to the end user and
  mention the related issue in parentheses.
- A bullet can consist of multiple sentences but should not contain any
  newlines (i.e. DO NOT line wrap).
- If the change is related to a function, put the name of the function
  early in the bullet.
- If the change is related to an issue, include the issue number in
  parentheses.
- Only include a GitHub username if the PR was created by someone who
  isn’t an author.
- Order bullets alphabetically by function name. Put all bullets that
  don’t mention function names at the beginning.

## Continuous integration

`R-CMD-check` runs on macOS, Windows, and Ubuntu with R devel, release,
and oldrel-1 to oldrel-4. This follows the tidyverse policy of
supporting the last five R releases, so `oldrel-4` stays until the
minimum supported R version moves past it.

Record a note here for each backend, as each extra package is added.

- magick (ImageMagick): No install step is needed.
  `setup-r-dependencies` reads the system requirements of `magick` and
  installs `libmagick++-dev` and `gsfonts` with apt on Ubuntu. macOS and
  Windows use the binary builds of `magick`, which bundle ImageMagick.

## Specialized skills

- Do you need to deprecate a function or argument? Read
  `usethis::learn_tidy_skill("deprecate")`.
- Are you adding input checking to an existing function or writing a new
  exported function? Read `usethis::learn_tidy_skill("arg-checking")`.
- Are you creating a new package? Read
  `usethis::learn_tidy_skill("package-setup")`.

## Git

- If the user asks you to commit, use markdown in the commit message,
  and don’t line wrap.
- If the commit fixes an issue, include `Fixes #num.` on its own line.
- Only push when the user explicitly requests it.

## Comments

Do not write comments in code. The only exceptions are roxygen2
documentation on exported functions, the `# Infrastructure ---` line
that ends each step test file, and directives that tools read (such as
`# nolint`, `# air-skip` or `## usethis namespace: start`).

This is not “write fewer comments”, it is “write none”. Do not explain
what the code does, justify a choice, label a section, flag a tricky
line, or summarize a block. Not even one short line. If you think a
comment is the exception because it explains something genuinely
non-obvious, it is not.

Comments already in the code stay. Leave them exactly as they are, and
do not add new ones next to them.

If something needs explaining, say it in the pull request or in your
response, not in the source.

## Writing

- Use sentence case for headings.
- Use US English.

### Proofreading

If the user asks you to proofread a file, act as an expert proofreader
and editor with a deep understanding of clear, engaging, and
well-structured writing.

Work paragraph by paragraph, always starting by making a TODO list that
includes individual items for each top-level section.

Fix spelling, grammar, and other minor problems without asking the user.
Label any unclear, confusing, or ambiguous sentences with a FIXME
comment.

Only report what you have changed.
