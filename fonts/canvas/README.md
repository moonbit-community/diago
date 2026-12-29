# Browser Canvas text measurement

Use `canvas.measurer_for_families(sans~, mono~)` when the same two CSS family
lists should drive measurement and SVG rendering. List family names in
fallback order without CSS quotes. Both lists must be nonempty and contain
no empty names. The adapter formats each face's weight or style for Canvas.

```moonbit nocheck
let sans = ["Example Sans", "system-ui", "sans-serif"]
let mono = ["Example Mono", "monospace"]
let measurer = @canvas.measurer_for_families(sans~, mono~)
let svg = @svg_compile.compile_svg(
  source,
  fonts=fn(face) {
    match face {
      MonoRegular | MonoBold | MonoItalic => Some(CssFamily(mono))
      _ => Some(CssFamily(sans))
    }
  },
  measurer=Some(measurer),
)
```

Load custom fonts in the browser before compiling. For per-face families or
custom font shorthands, use `canvas.measurer` with a callback that maps each face
role and pixel size to a Canvas CSS font shorthand. With `diago.compile` or
`diago.compile_diagram`, pass either measurer through
`CompileOptions::with_measurer`.

The [browser example](../../examples/browser_canvas/compile.mbt) uses the root
compile API and measures the original Source Sans Pro and Source Code Pro faces
that Diago subsets by default. Run these commands from the repository root:

```sh
moon run --target wasm scripts/export_font_assets.mbtx -- _build/browser_fonts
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
