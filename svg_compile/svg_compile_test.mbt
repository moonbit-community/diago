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
