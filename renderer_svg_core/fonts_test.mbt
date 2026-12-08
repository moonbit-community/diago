///|
fn diagram_from_source(source : String) -> @diagram.Diagram raise {
  let compiled = @compiler.compile_graph("external-fonts", source).unwrap()
  let graph = @engine_api.layout_with_engine(
    @engine_dagre.DagreEngine::new(),
    compiled.graph_input(),
    @engine_api.LayoutConfig::new(),
    Down,
  )
  @diagram.from_graph(graph, compiled.source_config())
}

///|
test "URL fonts are resolved on demand without bundled assets" {
  let label = "animated-connection animated-shape text-link text-underline appendix-icon"
  let diagram = diagram_from_source("a: \"\{label}\" { style.bold: false }")
  let requested : Array[@fonts.Face] = []
  let svg = @renderer_svg_core.render(
    diagram,
    @renderer_svg_core.SvgConfig::new(),
    fonts=fn(face) {
      requested.push(face)
      match face {
        SansRegular => Some(Url("https://example.test/fonts/regular.woff2"))
        _ => None
      }
    },
  )
  inspect(requested.length(), content="1")
  assert_true(requested[0] == SansRegular)
  assert_true(svg.contains("url(\"https://example.test/fonts/regular.woff2\")"))
  assert_false(svg.contains("data:application/font-woff"))
  assert_true(svg.contains(label))
  for
    rule in [
      "@keyframes dashdraw", "@keyframes shapeappear", ".text-link {", ".text-underline {",
      ".appendix-icon {",
    ] {
    assert_false(svg.contains(rule), msg=rule)
  }
}

///|
test "injected TTF sources preserve every bundled font role" {
  let source =
    #|regular: { style.bold: false }
    #|bold: { style.bold: true }
    #|italic: { style.bold: false; style.italic: true }
    #|mono: { style.font: mono; style.bold: false }
    #|mono_bold: { style.font: mono; style.bold: true }
    #|mono_italic: { style.font: mono; style.bold: false; style.italic: true }
    #|markdown: |md
    #|  # Heading
    #|  Text **bold** <dfn>italic</dfn> `code`
    #||
    #|code: |js
    #|  // comment
    #|  function f() { return 1 + 2; }
    #||
  let diagram = diagram_from_source(source)
  let config = @renderer_svg_core.SvgConfig::new()
  let seen : Map[@fonts.Face, Bool] = Map([])
  let external = @renderer_svg_core.render(diagram, config, fonts=fn(face) {
    seen[face] = true
    @builtin_fonts.resolve(face)
  })
  assert_true(external.contains("<strong>bold</strong> <dfn>italic</dfn>"))
  assert_eq(external, @bundled_svg.render(diagram, config))
  for
    face in [
      @fonts.Face::SansRegular,
      SansBold,
      SansSemibold,
      SansItalic,
      MonoRegular,
      MonoBold,
      MonoItalic,
    ] {
    assert_true(seen.contains(face), msg=face.name())
  }
}

///|
test "missing and invalid external fonts report rendering errors" {
  let diagram = diagram_from_source("a: { style.bold: false }")
  let missing = try
    @renderer_svg_core.render(diagram, @renderer_svg_core.SvgConfig::new(), fonts=fn(
      _,
    ) {
      None
    })
  catch {
    error => error.to_string()
  } noraise {
    _ => "unexpected success"
  }
  assert_true(missing.contains("missing font 'sans-regular'"))
  let invalid = try
    @renderer_svg_core.render(diagram, @renderer_svg_core.SvgConfig::new(), fonts=fn(
      _,
    ) {
      Some(Ttf(b"invalid font"))
    })
  catch {
    error => error.to_string()
  } noraise {
    _ => "unexpected success"
  }
  assert_true(invalid.contains("failed to subset embedded font"))
}

///|
test "external font URLs are escaped as CSS strings" {
  let diagram = diagram_from_source("a: { style.bold: false }")
  let svg = @renderer_svg_core.render(
    diagram,
    @renderer_svg_core.SvgConfig::new(),
    fonts=fn(_) { Some(Url("https://example.test/a\"b\\c\nd.woff2")) },
  )
  assert_true(
    svg.contains("url(\"https://example.test/a\\\"b\\\\c\\a d.woff2\")"),
  )
}

///|
test "CSS families select host fonts for diagram, code and Markdown labels" {
  let diagram = diagram_from_source(
    (
      #|title: 标题
      #|body: |md
      #|  # Heading
      #|  **Bold** and `code`
      #||
      #|source: |js
      #|  // comment
      #||
    ),
  )
  let svg = @renderer_svg_core.render(
    diagram,
    @renderer_svg_core.SvgConfig::new(),
    fonts=fn(face) {
      match face {
        MonoRegular | MonoItalic | MonoBold =>
          Some(CssFamily(["Example Mono", "ui-monospace", "monospace"]))
        _ => Some(CssFamily(["Example Sans", "system-ui", "sans-serif"]))
      }
    },
  )
  let sans = "font-family: \"Example Sans\", system-ui, sans-serif;"
  let mono = "font-family: \"Example Mono\", ui-monospace, monospace;"
  assert_true(svg.contains(sans + "font-weight: bold;"))
  assert_true(svg.contains(sans + "font-weight: 600;"))
  assert_true(svg.contains(mono + "font-style: italic;"))
  assert_false(svg.contains("@font-face"))
}

///|
test "CSS family names remain single CSS strings in XML and can mix with URL roles" {
  let diagram = diagram_from_source("a: { style.bold: false }\na -> b")
  let svg = @renderer_svg_core.render(
    diagram,
    @renderer_svg_core.SvgConfig::new(),
    fonts=fn(face) {
      match face {
        SansRegular => Some(CssFamily(["A, B \"C\" & <D>", "serif"]))
        _ => Some(Url("https://example.test/bold.woff2"))
      }
    },
  )
  assert_true(
    svg.contains("font-family: \"A, B \\\"C\\\" \\26  \\3c D\\3e \", serif;"),
  )
  assert_true(svg.contains("url(\"https://example.test/bold.woff2\")"))
}

///|
test "Markdown preserves a body font named after the heading placeholder" {
  let diagram = diagram_from_source("body: |md\n  # Heading\n  Paragraph\n|")
  let svg = @renderer_svg_core.render(
    diagram,
    @renderer_svg_core.SvgConfig::new(),
    fonts=fn(face) {
      match face {
        SansRegular => Some(CssFamily(["font-semibold"]))
        SansSemibold => Some(CssFamily(["Heading Face"]))
        _ => None
      }
    },
  )
  assert_true(
    svg.contains("font-family: \"font-semibold\";\n  font-size: 16px;"),
  )
  assert_true(
    svg.contains(
      "line-height: 1.25;\n  font-family: \"Heading Face\";font-weight: 600;",
    ),
  )
}

///|
test "nested Markdown font roles set their own weight across font sources" {
  let diagram = diagram_from_source(
    "body: |md\n  # Title `code` *italic* **bold**\n|",
  )
  let css = @fonts.Source::CssFamily(["Example Face"])
  let mono = @builtin_fonts.resolve(MonoRegular).unwrap()
  let heading = @builtin_fonts.resolve(SansSemibold).unwrap()
  for
    (heading_source, code_source) in [
      (css, css),
      (css, mono),
      (css, Url("code.woff")),
      (heading, css),
      (Url("heading.woff"), css),
    ] {
    let svg = @renderer_svg_core.render(
      diagram,
      @renderer_svg_core.SvgConfig::new(),
      fonts=fn(face) {
        match face {
          MonoRegular => Some(code_source)
          SansSemibold => Some(heading_source)
          _ => @builtin_fonts.resolve(face)
        }
      },
    )
    let code_rule = ":is(code, kbd, pre, samp) { font-weight: 400; font-style: normal; }"
    if code_source is CssFamily(_) {
      assert_true(svg.contains(" .md " + code_rule))
    } else {
      assert_true(
        svg.contains(" .md :is(h1, h2, h3, h4, h5, h6, dt, th) " + code_rule),
      )
    }
  }
}

///|
test "a CSS family for a JS comment preserves the Markdown stylesheet" {
  let diagram = diagram_from_source(
    (
      #|body: |md
      #|  ***Both***
      #||
      #|example: |js
      #|  // comment
      #||
    ),
  )
  let config = @renderer_svg_core.SvgConfig::new()
  let baseline = @bundled_svg.render(diagram, config)
  let mixed = @renderer_svg_core.render(diagram, config, fonts=fn(face) {
    match face {
      MonoItalic => Some(CssFamily(["Comment Face"]))
      _ => @builtin_fonts.resolve(face)
    }
  })
  assert_true(
    mixed.contains("font-family: \"Comment Face\";font-style: italic;"),
  )
  assert_true(mixed.contains("<em><strong>Both</strong></em>"))
  fn markdown_sheet(svg : String) -> String {
    let (prefix, _) = svg.split_once(" d2-svg\"").unwrap()
    let (_, scope) = prefix.rev_split_once("class=\"").unwrap()
    let (_, styles) = svg.split_once("<style type=\"text/css\">.").unwrap()
    styles.split_once("</style>").unwrap().0
    .to_owned()
    .replace_all(old=scope, new="d2-SCOPE")
  }
  assert_eq(markdown_sheet(mixed), markdown_sheet(baseline))
}
