# Information for AI agents

## Module Organization
- [`src/core/`](src/core/) - `Representation` and its geometric primitives, element colors and radii, surface coloring,
  and the shared display code
- [`src/models/`](src/models/) - One file per representation (ball-and-stick, stick, van der Waals, SAS, SES)
- [`src/compat.jl`](src/compat.jl) - Workarounds for supporting multiple versions of a dependency
- [`typescript/`](typescript/) - TypeScript code for rendering in the browser (Babylon.js and React), and the bundle
  built from it in `typescript/dist/`
- [`assets/`](assets/) - Code of the former three.js viewer, which is no longer used
- [`scripts/`](scripts/) - Playwright driver and notebooks for testing the viewer in JupyterLab
- [`test/`](test/) - Test items
- [`docs/`](docs/) - Documenter setup and manual pages
- [`tutorials/`](tutorials/) - Quarto sources of the tutorials

Molecular data structures, file formats, and algorithms belong in
[BiochemicalAlgorithms.jl](https://github.com/hildebrandtlab/BiochemicalAlgorithms.jl), not in this package.

Only add a new directory at this level once the human user explicitly allows it. If you add one,
describe it in the list above.

All source files are included from [`src/BiochemicalVisualization.jl`](src/BiochemicalVisualization.jl). The order
matters, so add new files at the point where their dependencies are already defined.

## Running Julia

We recommend installing Julia via [juliaup](https://github.com/JuliaLang/juliaup), which keeps a
recent release on your `PATH`. You may use this julia executable for validation. The package supports
Julia 1.10 and later (see [`.github/workflows/`](.github/workflows/) for the versions tested on CI).

To avoid repeated precompilation while iterating, load `Revise` before the package in a long-running session:

```julia
using Revise, BiochemicalVisualization
```

## For all changes

1. Sign off every commit you create with an `Assisted-by: <tool> (<model>)` trailer naming both the
   tool and the model behind it, for example `Assisted-by: Claude Code (Opus 5)`. Name the model,
   not just the harness - it is what tells a later reader what actually produced the work. Do not
   use `Co-authored-by:` for tools, and do not list a tool as an author; this trailer replaces any
   co-author trailer your harness adds by default.
2. Every commit also needs a `Signed-off-by: Name <E-mail>` line, which CI checks. This line certifies
   the [Developer Certificate of Origin](CONTRIBUTING.md) on behalf of a human, so only add it (for
   example with `git commit -s`) when the human user asks you to, and never in the name of an agent.
3. Agents can only open PRs or post comments once the human user gives them explicit permission.
4. Do not commit `Manifest.toml` files; they are ignored on purpose.

## Testing

Tests are written as `@testitem`s and discovered automatically from any `.jl` file under `test/`, so
they do not need to be registered anywhere. To run the whole test suite:

```bash
julia --project=. -e 'using Pkg; Pkg.test()'
```

The test dependencies are not part of a separate `test/Project.toml`. To run a subset of the tests, use
a temporary environment from the repository root and filter by `filename`, `name`, or `tags`. Any package
loaded inside of a test item has to be added to that environment:

```bash
julia -e '
using Pkg
Pkg.activate(temp=true)
Pkg.develop(path=".")
Pkg.add(["TestItemRunner", "Aqua", "BiochemicalAlgorithms", "GeometryBasics", "MsgPack", "Test"])
using TestItemRunner
TestItemRunner.run_tests("."; filter=ti->occursin("aqua", ti.filename), verbose=true)
'
```

When writing tests:

- Each `@testitem` runs in its own module with `BiochemicalVisualization` and `Test` already loaded. Any
  other package, including `BiochemicalAlgorithms`, has to be loaded inside of the test item.
- Cover both `Float32` and `Float64` (`for T in [Float32, Float64]`) when the code is generic over the
  floating-point type.
- Load test structures from BiochemicalAlgorithms.jl with `ball_data_path("../test/data/<file>")`.
- The `prepare_*_model` functions return a plain `Representation` and can be tested without a browser.

The test suite only covers the Julia side, so passing tests do not show that a representation is displayed
correctly. If you change what is rendered, ask the human user to check the result in a browser, unless you
can do so yourself, and state clearly what has not been checked. [`scripts/test_driver.py`](scripts/test_driver.py)
drives the viewer in a JupyterLab session through Playwright; it is not run on CI.

[`test/aqua.jl`](test/aqua.jl) runs the Aqua checks as part of the test suite. Among other things, every new
dependency needs a `[compat]` entry in `Project.toml`.

## Building the documentation

Build the manual locally with:

```bash
julia --project=docs -e 'using Pkg; Pkg.develop(path="."); Pkg.instantiate(); include("docs/make.jl")'
```

Before committing, make sure that any newly added docstrings are listed in the manual and that the
documentation builds successfully.

- Docstrings have to be listed in an `@docs` block to end up in the manual: representations are
  listed in [`docs/src/public/representations.md`](docs/src/public/representations.md).
- `docs/src/index.md` and `docs/src/CONTRIBUTING.md` are symbolic links to the files in the repository root.
  Edit the latter, and do not replace the links with copies.
- When changing a tutorial, edit the `.qmd` source in `tutorials/`. The Markdown files in
  `docs/src/tutorials/` are generated from it, but are also tracked, so regenerate them by running
  `quarto render` in `tutorials/` and commit both. Do not edit the generated file.

## Changing the TypeScript code

The browser code lives in [`typescript/`](typescript/), with [`index.ts`](typescript/index.ts) as its entry point.
Rollup bundles it with its dependencies into `typescript/dist/biochemicalvisualization.js`, which is the file that
is actually served.

- Do not edit the bundle by hand.
- Both the sources and the bundle are tracked. After editing the sources, regenerate the bundle with Node.js 20 or
  later and commit both:

  ```bash
  cd typescript && npm ci && npm run build
  ```

- The bundle is embedded in notebooks, so its size matters. Keep it minified, and avoid adding large dependencies.
- `Representation` objects are sent to the browser through MsgPack. If you change the fields of
  `Representation` or add a primitive type, adapt the `MsgPack.msgpack_type` definitions and
  [`rendering.ts`](typescript/rendering.ts) accordingly. The renderer reads the entries of `meta_data` by
  position, so their order matters.

## Writing code

After writing code, look up the docstring for each function you used. If there
are recommendations or additional considerations that apply to these functions,
make sure to take them into account.

- Keep code generic over the floating-point type (`T <: Real`) rather than hardcoding `Float32` or `Float64`.
  Note that `System()` from BiochemicalAlgorithms.jl defaults to `Float32`.
- List exported names in an `export` block at the top of the file that defines them.
- Prefix internal functions with an underscore (e.g. `_sphere`).
- Write docstrings for new API, following the style of the existing ones.
- Do not explicitly add a module prefix if the code you're adding is in the same module. E.g. do not use
  `BiochemicalVisualization.` for code in BiochemicalVisualization unless required.
- Do not reformat lines you are not otherwise changing: keep their alignment and spacing (e.g. `kw = val`,
  the aligned `ELEMENT_COLORS` table, tabs in `src/core/visualize.jl`) as they are, and do not run a
  formatter over whole files. Match the style of the surrounding code in new lines, and do not leave
  trailing whitespace. Before committing, check that `git diff` and `git diff -w` touch the same lines.

## Commit messages and pull requests

When writing commit messages, follow the format "component: Brief summary" for
the title, where the component is, for example, `Representation`, `Compat`, `README`, `Docs`, or `CI`.
In the body of the commit message, provide a brief prose summary
of the purpose of the changes made. Do not specifically mention added tests, comments,
documentation, etc., unless this is the main purpose of the change. Do not mention
the test plan, unless it differs from what you were instructed to do in AGENTS.md.
If your change fixes one or more issues, use the syntax "Fixes #" at the end of the commit message, but do not include it in the title.

When referencing external GitHub PRs or issues, use proper GitHub interlinking format (e.g., `owner/repo#123` for PRs/issues).
When fixing CI failures, include the link to the specific CI failure in the commit message.
Always quote macro names in backticks in commit messages and PR titles/bodies (e.g. `` `@testitem` ``, not @testitem), so GitHub does not notify the unrelated user with that handle.

When preparing a pull request for the human author to open, draft the body as follows, expecting
them to reword it:
1. If the pull request consists of one commit only, use the body of the commit for the body of the pull request.
2. If there are multiple commits in the pull request, follow the same guidelines for the pull request as for the commit body.
3. Target the `develop` branch, and make sure that the pull request is based on a recent commit of it - if not rebase your changes first.
4. If a separate tool reviews the commit, this is useful to note. Encourage the human to state how carefully they read and understood the content also, for example, by drafting the text to say the human author has *not* read any of it, and expecting they will update that once they read that disclaimer.
