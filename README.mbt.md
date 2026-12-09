# Diago

Diago is a diagram toolkit for MoonBit.
It supports a D2-compatible text format and renders diagrams through multiple layout engines.

## Overview

This repository contains:

- A backend-independent library facade (`moonbit-community/diago`) for parsing, layout, and rendering
- A native filesystem adapter (`moonbit-community/diago/fs`) for file loading and relative imports
- A CLI (`cmd/diago`) with explicit subcommands (`render`, `fmt`, `validate`, `layout`, `themes`, `version`)
- A WASM-based playground (`web/`) deployed via GitHub Pages
- A Node.js Markdown package (`markdown/`) for markdown-it, remark, and VitePress
- Multiple layout engines: `dagre`, `elk`, and `railway`

## Installation

Add the community-maintained module to your project:

```bash
moon add moonbit-community/diago@0.6.5
```

This replaces `Milky2018/diago`. Existing users should update their dependency
and import paths to `moonbit-community/diago`; the package layout is unchanged.

To build this repository:

```bash
moon update
moon build
```

## Quick Start

```bash
moon run cmd/diago -- render diagram.txt
```

## Library API

The root package is supported on all MoonBit targets. It accepts source text and never reads the local filesystem implicitly:

```moonbit check
///|
test {
  let ascii = @diago.compile(
    "a -> b",
    options=@diago.CompileOptions::new().with_output_mode(Ascii),
  )
  inspect(
    ascii,
    content=(
      #|+----+
      #|| a  |
      #||    |
      #|+----+
      #|   |  
      #|+----+
      #|| b  |
      #||    |
      #|+----+
      #|
    ),
  )
}
```

Imports are explicit and backend-independent through `ParseOptions::with_import_resolver`.
Editors can call `get_syntax_tokens` on every target to obtain error-tolerant
Unicode code-point ranges for comments, strings, literals, keywords,
identifiers, operators, and punctuation.

SVG canvases are transparent by default. Set the root `style.fill` to
choose a background, for example `style.fill: white`.

### Browser text measurement

Use `CompileOptions::with_measurer` to supply text metrics for one compile
call. The [optional Canvas adapter](fonts/canvas/README.md) includes a
source-to-SVG example that loads matching fonts before layout.

### Browser SVG with CSS font stacks

Import `moonbit-community/diago/svg_compile/browser` to compile source for
inline display in a browser. Pass two resolved `font-family` values, such as
the value of `getComputedStyle(element).fontFamily`. The browser parses the
stacks and Diago uses them for both Canvas measurement and SVG rendering.

```moonbit nocheck
///|
let svg = @browser.compile_svg_from_css(
  source,
  sans="Inter, system-ui, sans-serif",
  mono="\"JetBrains Mono\", monospace",
)
```

Load any custom fonts before compiling. Use `@browser.compile_svg` if you
already have ordered arrays of unquoted family names. Both entry points
accept `salt="instance-id"` to distinguish otherwise identical SVGs and
reference host fonts without embedding font files.

### SVG with caller-provided fonts

Import `moonbit-community/diago/svg_compile` to compile source with your
own SVG fonts. Pass a `fonts.Resolver` as `fonts~` and, when using different
font metrics, supply the corresponding `fonts.Measurer` as `measurer~`.

```moonbit nocheck
///|
let svg = @svg_compile.compile_svg(
  source,
  fonts=fn(face) {
    match face {
      MonoRegular | MonoBold | MonoItalic =>
        Some(CssFamily(["ui-monospace", "monospace"]))
      _ => Some(CssFamily(["system-ui", "sans-serif"]))
    }
  },
  measurer=Some(measurer),
)
```

The compiler uses the layout engine and SVG settings specified in the source.
Diago includes the fonts used by each render in its CSS scope, so inline SVGs
from the same source can use different fonts on one page. Pass `salt="instance-id"`
to distinguish otherwise identical instances and override the source salt.
This entry point contains no bundled TTF assets.

### Lightweight packages

Applications that only need text output can import
`moonbit-community/diago/text`. It compiles ASCII or Unicode diagrams using
Dagre without importing SVG rendering, embedded TTF fonts, font subsetting, or
ELK. `text.compile_with_engine` accepts another layout engine explicitly. See
[`text/README.mbt.md`](text/README.mbt.md) for examples.

For SVG with host-managed fonts, import
`moonbit-community/diago/renderer_svg_core` and supply a `fonts.Resolver`.
Use `fonts.Source::CssFamily(["system-ui", "sans-serif"])` to select host fonts
by CSS family name. Pass matching font metrics for layout.
`fonts.Source::Ttf` accepts loaded TrueType bytes and embeds a subset in the
result. `fonts.Source::Url` references an externally hosted font. The core
performs no filesystem or network I/O and contains no bundled TTF payloads.
See [`renderer_svg_core/README.mbt.md`](renderer_svg_core/README.mbt.md).

The package split is:

| Package | Responsibility |
| --- | --- |
| `text` | Source to ASCII/Unicode, with Dagre by default |
| `fonts` | Font roles, sources, resolver, and custom measurement interface; no assets |
| `fonts/builtin` | Optional bundled Source Sans Pro and Source Code Pro assets |
| `svg_compile` | Source to SVG with caller-provided fonts |
| `renderer_svg_core` | SVG rendering with caller-provided font sources |
| `renderer_svg` | Existing SVG interface with bundled fonts |

The root facade and `renderer_svg` retain their existing output and bundled-font
defaults. Import `text` for a text-only build; selecting ASCII in the full
facade still imports the full renderer stack. Font measurements remain in
lightweight builds because they determine node geometry and routing. Arbitrary
typefaces are supported through `fonts.Measurer`: pass matching measurements
to both `LayoutConfig.with_measurer` and `SvgConfig.with_measurer`. A resolver
can also map all roles to a single font source. Without a custom measurer,
the existing Source Sans Pro / Source Code Pro measurement tables apply.
`text.compile` and `text.compile_with_engine` accept the same `measurer`
option for text output.

To verify the split and compare complete, text-only, and external-font SVG
consumers on JS and Wasm:

```bash
npm ci --prefix web
node scripts/check_slim_builds.mjs
```

The check validates link dependencies, checks the generated artifacts for the
seven bundled font payloads, and compares text output with the full facade.
It writes byte counts to `_build/slim-sizes.json`. The probes expose a minimal
render function for size comparisons; they are not the playground's Wasm ABI.

### Unsupported D2 features

Diago does not currently support LaTeX labels (`|tex` or `|latex`) or sketch
rendering (`style.sketch`, `vars.d2-config.sketch`, or the `sketch` render
option). These inputs return `UnsupportedFeature` instead of silently falling
back to plain text or ordinary SVG rendering. They can be reconsidered when
backend-independent community implementations are available for all MoonBit
targets.

Native applications can opt into local file access through the filesystem adapter:

```moonbit nocheck
///|
async fn main {
  let svg = @diago_fs.compile_file("diagram.d2")
}
```

`compile_file` and `parse_file` use `moonbitlang/core/async/fs`, resolve imports
relative to the input file, and preserve a custom resolver supplied by the
caller.

## Markdown package

The `diago` npm package renders exact lowercase `diago` fences to inline SVG at
build time. It is Node.js 20+ and ESM-only and bundles the matching Diago Wasm:

```js
import MarkdownIt from 'markdown-it'
import diago from 'diago/markdown-it'

const md = new MarkdownIt().use(diago)
const html = md.render('```diago\na -> b\n```', {
  path: 'docs/example.md',
})
```

The package also exports `diago/remark` and `diago/vitepress`. Failed diagrams
remain code fences and produce structured diagnostics. File imports, sketch,
and LaTeX are not supported in Markdown fences. Only use the adapters with
trusted project-authored Markdown: generated inline SVG is active HTML and is
not sanitized by the package. See [`markdown/README.md`](markdown/README.md) for
the complete interface and CSP notes.

## CLI

Show help:

```bash
moon run cmd/diago -- --help
```

Common usage:

```bash
# Render SVG (default output: input.svg)
moon run cmd/diago -- render diagram.txt
moon run cmd/diago -- render diagram.txt diagram.svg
moon run cmd/diago -- render diagram.txt --output diagram.svg

# Choose layout engine
moon run cmd/diago -- render --layout elk diagram.txt diagram.svg
moon run cmd/diago -- render -l dagre diagram.txt diagram.svg

# ASCII / Unicode text
moon run cmd/diago -- render --format ascii diagram.txt --output diagram.ascii.txt
moon run cmd/diago -- render --format unicode diagram.txt --output diagram.unicode.txt

# Format / validate
moon run cmd/diago -- fmt diagram.txt
moon run cmd/diago -- fmt --check diagram.txt
moon run cmd/diago -- validate diagram.txt

# Watch mode (rebuilds output on file changes)
moon run cmd/diago -- render --watch diagram.txt

# Introspection
moon run cmd/diago -- layout
moon run cmd/diago -- layout elk
moon run cmd/diago -- themes
moon run cmd/diago -- version
```

## Example

Create a file `example.txt`:

```text
server: Web Server
database: Database {
  shape: cylinder
}
cache: Cache {
  shape: oval
}

server -> database: queries
server -> cache: reads
cache -> database: fallback
```

Compile it:

```bash
moon run cmd/diago -- render example.txt example.svg
```

## Pipeline

At a high level:

```
Source → Lexer → Parser → AST → IR → Graph → Layout (dagre/elk/railway) → Render (SVG/ASCII/Unicode)
```

## Tests

```bash
moon check --target all --deny-warn
moon test --target all
moon build cmd/diago --target native --release
moon build cmd/wasm --target wasm --release
node scripts/wasm_smoke.mjs _build/wasm/release/build/cmd/wasm/wasm.wasm
npm ci --prefix web
npm test --prefix web
npm ci --prefix markdown
npm test --prefix markdown
npm run test:corpus --prefix markdown
npm run test:package --prefix markdown
```

## License

Apache-2.0 (see `LICENSE`).
