# Browser Canvas text measurement

Use `canvas.measurer` to create a `fonts.Measurer` in the browser. The callback
maps each face role and size in pixels to a Canvas CSS font shorthand. Load the
matching font faces before calling `diago.compile` or `diago.compile_diagram`.
Pass the measurer through `CompileOptions::with_measurer`; the same instance is
used by layout and SVG rendering.

The [browser example](../../examples/browser_canvas/compile.mbt) uses the root
compile API and measures the original Source Sans Pro and Source Code Pro faces
that Diago subsets by default. Run these commands from the repository root:

```sh
node scripts/export_font_assets.mjs _build/browser_fonts
moon build examples/browser_canvas --target js --release
python3 -m http.server 8000
```

Open `http://localhost:8000/examples/browser_canvas/`. The page waits for the
font files to load before it compiles the source. The returned SVG still embeds
its own subset fonts through Diago's normal SVG renderer. The subsetter omits
OpenType shaping tables, so widths can differ for text with kerning or ligatures
even when the original and embedded fonts come from the same face.

To use the same font files for measurement and display, call
`diago.compile_diagram` with your measurer, then render the diagram with
[`renderer_svg_core`](../../renderer_svg_core/README.mbt.md). Give its
`SvgConfig` the same measurer and resolve each role to the same font URL
used by the browser. Use monospace variants with the same character advances
for code blocks. Layout measures each code label with one face, and syntax
highlighting can use several faces within a line.

## System fonts

Import `moonbit-community/diago/fonts/canvas` in a browser JS package and
create the measurer after a DOM is available. Reuse it across diagrams.

```moonbit
let options = @diago.CompileOptions::new().with_measurer(Some(@canvas.system_measurer()))
let svg = try! @diago.compile_system_svg("client -> server", options~)
```

Canvas and SVG use the same system font family, weight and style for each
role. Code blocks use the regular monospace advance for line layout. The SVG
uses generic CSS families directly and requires no font URLs or preloading.
Browser text shaping can still give Canvas and SVG different glyph advances.
Outside the browser, pass a host measurer for the same faces, or omit it to
use Diago’s built-in layout metrics.
