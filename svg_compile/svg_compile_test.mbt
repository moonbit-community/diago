///|
test "compile_svg follows the same source configuration as the default compiler" {
  let source =
    #|vars: {
    #|  d2-config: {
    #|    layout-engine: elk
    #|    theme-id: 4
    #|    dark-theme-id: 200
    #|    pad: 23
    #|    scale: 0.75
    #|    no-xml-tag: true
    #|  }
    #|}
    #|direction: right
    #|a: Alpha
    #|a -> b: Message
  assert_eq(
    @svg_compile.compile_svg(source, fonts=@builtin_fonts.resolve),
    @diago.compile(source),
  )
}

///|
test "compile_svg uses the supplied measurer in both layout and rendering" {
  let source =
    #|a: Alpha
    #|a -> b: Message
    #|record: { shape: class; field: string }
  let requests : Array[@fonts.MeasureRequest] = []
  let measurer = @fonts.Measurer::new(fn(request) {
    requests.push(request)
    { width: 400.0, height: 80.0, }
  })
  let options = @diago.CompileOptions::new().with_measurer(Some(measurer))
  let diagram = @diago.compile_diagram(source, options~)
  assert_true(diagram.connections[0].label_box.unwrap().width >= 400.0)
  let layout_requests = requests.length()
  requests.clear()
  let svg = @svg_compile.compile_svg(
    source,
    fonts=fn(_) { Some(CssFamily(["system-ui", "sans-serif"])) },
    measurer=Some(measurer),
  )
  assert_true(requests.length() > layout_requests)
  assert_true(svg.contains("font-family: system-ui, sans-serif;"))
  assert_false(svg.contains("@font-face"))
}

///|
test "compile_svg accepts a caller-provided import resolver" {
  let import_resolver = @ir.ImportResolver::new(fn(path) {
    match path {
      "common" | "common.d2" => Some("a: Imported label")
      _ => None
    }
  })
  let svg = @svg_compile.compile_svg(
    "group: @common",
    fonts=fn(_) { Some(CssFamily(["sans-serif"])) },
    import_resolver=Some(import_resolver),
  )
  assert_true(svg.contains("Imported label"))
}

///|
test "compile_svg preserves the compiler's theme override diagnostics" {
  let source =
    #|vars: {
    #|  d2-config: {
    #|    theme-overrides: {
    #|      ZZ9: red
    #|      B1: definitely-not-a-color
    #|    }
    #|  }
    #|}
    #|a -> b
  let expected = match @compiler.compile_graph("diagram", source) {
    Err(ConfigError(message)) => message
    _ => fail("expected theme override diagnostics from compile_graph")
  }
  assert_true(expected.contains("\"ZZ9\" is not a valid theme code"))
  assert_true(expected.contains("; expected \"B1\" to be a valid named color"))
  try @svg_compile.compile_svg(source, fonts=fn(_) { None }) catch {
    CompileError(ConfigError(message)) => assert_eq(message, expected)
    _ => fail("expected the compiler's configuration error")
  } noraise {
    _ => fail("expected the compiler's configuration error")
  }
}

///|
test "compile_svg reports a pipeline error for an unsupported layout engine" {
  let source =
    #|vars.d2-config.layout-engine: unsupported
    #|a -> b
  try @svg_compile.compile_svg(source, fonts=fn(_) { None }) catch {
    PipelineError(ConfigError(message)) =>
      assert_true(message.contains("unsupported layout engine 'unsupported'"))
    _ => fail("expected the pipeline's configuration error")
  } noraise {
    _ => fail("expected the pipeline's configuration error")
  }
}

///|
fn svg_scope(svg : String) -> String raise {
  guard svg.split_once(" d2-svg\"") is Some((prefix, _)) &&
    prefix.rev_split_once("class=\"") is Some((_, scope)) else {
    fail("expected the inner SVG scope")
  }
  scope.to_owned()
}

///|
test "compile_svg scopes CSS fonts for the same source independently" {
  let source =
    #|a: Label { style.bold: false }
    #|b: |md
    #|  # Heading
    #||
  let first_fonts : @fonts.Resolver = fn(_) { Some(CssFamily(["serif"])) }
  let first = @svg_compile.compile_svg(source, fonts=first_fonts)
  let second = @svg_compile.compile_svg(source, fonts=fn(_) {
    Some(CssFamily(["sans-serif"]))
  })
  let first_scope = svg_scope(first)
  let second_scope = svg_scope(second)
  assert_not_eq(first_scope, second_scope)
  assert_eq(first, @svg_compile.compile_svg(source, fonts=first_fonts))
  assert_true(first.contains(".\{first_scope} .text {\n\tfont-family: serif;"))
  assert_true(
    second.contains(".\{second_scope} .text {\n\tfont-family: sans-serif;"),
  )
  assert_true(first.contains(".\{first_scope} .md"))
  assert_true(second.contains(".\{second_scope} .md"))
  assert_false(first.contains(".\{second_scope} "))
  assert_false(second.contains(".\{first_scope} "))
}

///|
test "compile_svg gives external font faces distinct names" {
  let source = "a: { style.bold: false }"
  let first = @svg_compile.compile_svg(source, fonts=fn(_) {
    Some(Url("https://example.test/first.woff2"))
  })
  let second = @svg_compile.compile_svg(source, fonts=fn(_) {
    Some(Url("https://example.test/second.woff2"))
  })
  let first_scope = svg_scope(first)
  let second_scope = svg_scope(second)
  assert_not_eq(first_scope, second_scope)
  assert_true(
    first.contains("@font-face {\n\tfont-family: \{first_scope}-font-regular;"),
  )
  assert_true(
    second.contains(
      "@font-face {\n\tfont-family: \{second_scope}-font-regular;",
    ),
  )
}

///|
test "compile_svg accepts a salt to distinguish otherwise identical instances" {
  let source =
    #|vars.d2-config.salt: from-source
    #|a: Label
  let fonts : @fonts.Resolver = fn(_) { Some(CssFamily(["system-ui"])) }
  let from_source = @svg_compile.compile_svg(source, fonts~)
  assert_eq(
    from_source,
    @svg_compile.compile_svg(source, fonts~, salt="from-source"),
  )
  let instance = @svg_compile.compile_svg(source, fonts~, salt="instance")
  assert_not_eq(svg_scope(from_source), svg_scope(instance))
}
