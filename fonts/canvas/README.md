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
