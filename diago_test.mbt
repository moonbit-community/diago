// Copyright 2025 International Digital Economy Academy
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

///|
test "compile default returns svg" {
  let source =
    #|a -> b
  let svg = @diago.compile(source)
  assert_true(svg.contains("<svg"))
}

///|
test "SVG canvas defaults to transparent and honors a root fill" {
  for
    (source, fill) in [
      ("a -> b", "transparent"),
      ("style.fill: white\na -> b", "white"),
    ] {
    let svg = @diago.compile(source)
    let canvas = svg.split("<rect ").collect()[1].split(">").collect()[0]
    assert_true(canvas.contains("fill=\"\{fill}\""), msg=canvas.to_owned())
  }
}

///|
test "compile uses the per-call measurer for layout and SVG rendering" {
  let source =
    #|a: Alpha
    #|a -> b: Message
    #|record: { shape: class; field: string }
  let default_svg = @diago.compile(source)
  let requests : Array[@fonts.MeasureRequest] = []
  let measurer = @fonts.Measurer::new(fn(request) {
    requests.push(request)
    { width: 400.0, height: 80.0, }
  })
  let options = @diago.CompileOptions::new().with_measurer(Some(measurer))
  let diagram = @diago.compile_diagram(source, options~)
  assert_true(diagram.connections[0].label_box.unwrap().width >= 400.0)
  let layout_requests = requests.length()
  assert_true(layout_requests > 0)
  requests.clear()
  let svg = @diago.compile(source, options~)
  assert_true(requests.length() > layout_requests)
  assert_true(svg.contains("data:application/font-woff"))
  requests.clear()
  let system_svg = @diago.compile_system_svg(source, options~)
  assert_true(requests.length() > layout_requests)
  assert_false(system_svg.contains("@font-face"))
  assert_eq(@diago.compile(source), default_svg)
  assert_eq(
    @diago.compile(source, options=options.with_measurer(None)),
    default_svg,
  )
}

///|
test "user root node keeps its identity and connections" {
  let source = "root: Entry { child }\nroot.child -> exit\nroot -> peer"
  for engine in [@diago.LayoutEngine::Dagre, Elk, Railway] {
    let options = @diago.CompileOptions::new().with_layout_engine(engine)
    let diagram = @diago.compile_diagram(source, options~)
    let root_node = diagram.find_object("root").unwrap()
    assert_eq(root_node.label, "Entry")
    assert_true(root_node.get_box() is Some(_))
    assert_true(diagram.find_object("root.child") is Some(_))
    let edges = diagram.get_edges()
    assert_eq(edges.length(), 2)
    assert_eq(edges[0].src_id, "root.child")
    assert_eq(edges[0].dst_id, "exit")
    assert_eq(edges[1].src_id, "root")
    assert_eq(edges[1].dst_id, "peer")
    for edge in edges {
      assert_true(edge.route.length() >= 2)
    }
  }
}

///|
test "auto layout honors vars config layout-engine" {
  let source =
    #|vars: {
    #|  d2-config: {
    #|    layout-engine: dagre
    #|  }
    #|}
    #|a -> b
    #|a -> c
    #|b -> d
    #|c -> d
  let auto_svg = @diago.compile(source)
  let dagre_svg = @diago.compile(
    source,
    options=@diago.CompileOptions::new().with_layout_engine(Dagre),
  )
  assert_eq(auto_svg, dagre_svg)
}

///|
test "elk layout can be selected from options and vars config" {
  let source =
    #|vars: {
    #|  d2-config: {
    #|    layout-engine: elk
    #|  }
    #|}
    #|a -> b
  let auto_svg = @diago.compile(source)
  let elk_svg = @diago.compile(
    source,
    options=@diago.CompileOptions::new().with_layout_engine(Elk),
  )
  assert_true(auto_svg.contains("<svg"))
  assert_eq(auto_svg, elk_svg)
}

///|
test "parse supports custom import resolver hook" {
  let source = "common: @common"
  let resolver = @ir.ImportResolver::new(fn(path) {
    if path == "common" || path == "common.d2" {
      Some("server\ndatabase")
    } else {
      None
    }
  })
  let ir_map = @diago.parse(
    source,
    options=@diago.ParseOptions::new().with_import_resolver(Some(resolver)),
  )
  guard ir_map.get_field("common") is Some(common) else {
    fail("no common field")
  }
  guard common.composite is Some(Map(common_map)) else {
    fail("common field has no map")
  }
  assert_true(common_map.has_field("server"))
  assert_true(common_map.has_field("database"))
}

///|
test "compile_diagram supports board target selection" {
  let source =
    #|layers: {
    #|  core: {
    #|    a -> b
    #|    scenarios: {
    #|      variant: {
    #|        c -> d
    #|      }
    #|    }
    #|  }
    #|  extra: {
    #|    e -> f
    #|  }
    #|}
  let diagram = @diago.compile_diagram(
    source,
    options=@diago.CompileOptions::new().with_target_spec(Some("layers.core")),
  )
  assert_true(diagram.find_object("a") is Some(_))
  assert_true(diagram.find_object("e") is None)
  assert_eq(diagram.scenarios.length(), 0)
}

///|
test "compile_diagram target star keeps child boards while empty target trims root children" {
  let source =
    #|layers: {
    #|  core: {
    #|    a -> b
    #|    scenarios: {
    #|      variant: {
    #|        c -> d
    #|      }
    #|    }
    #|  }
    #|}
  let board = @diago.compile_diagram(
    source,
    options=@diago.CompileOptions::new().with_target_spec(Some("layers.core.*")),
  )
  let root_only = @diago.compile_diagram(
    source,
    options=@diago.CompileOptions::new().with_target_spec(Some("")),
  )
  assert_eq(board.scenarios.length(), 1)
  assert_eq(root_only.layers.length(), 0)
}

///|
test "compile_diagram target selection is quote-aware" {
  let source =
    #|layers: {
    #|  "cat.go": {
    #|    a -> b
    #|  }
    #|}
  let diagram = @diago.compile_diagram(
    source,
    options=@diago.CompileOptions::new().with_target_spec(
      Some("layers.\"cat.go\".*"),
    ),
  )
  assert_true(diagram.find_object("a") is Some(_))
  assert_true(diagram.find_object("b") is Some(_))
}

///|
test "compile_diagram reports invalid target syntax" {
  let source =
    #|layers: {
    #|  core: {
    #|    a -> b
    #|  }
    #|}
  try
    @diago.compile_diagram(
      source,
      options=@diago.CompileOptions::new().with_target_spec(
        Some("layers.\"core"),
      ),
    )
  catch {
    TargetError(message) => assert_true(message.contains("Invalid target"))
    _ => fail("expected invalid target error")
  } noraise {
    _ => fail("expected invalid target error")
  }
}

///|
test "compile supports custom layout plugin hook" {
  let source =
    #|a -> b
  let layout_plugin = @diago.LayoutPlugin::new(fn(_graph, _config, _direction) {
    Err("layout-plugin-failed")
  })
  try
    @diago.compile(
      source,
      options=@diago.CompileOptions::new().with_layout_plugin(
        Some(layout_plugin),
      ),
    )
  catch {
    LayoutError(msg) =>
      assert_true(msg.contains("Layout plugin error: layout-plugin-failed"))
    _ => fail("expected LayoutError from custom layout plugin")
  } noraise {
    _ => fail("expected LayoutError from custom layout plugin")
  }
}

///|
test "compile supports custom route plugin hook" {
  let source =
    #|a -> b
  let route_plugin = @diago.RoutePlugin::new(fn(_graph) {
    Err("route-plugin-failed")
  })
  try
    @diago.compile(
      source,
      options=@diago.CompileOptions::new().with_route_plugin(Some(route_plugin)),
    )
  catch {
    LayoutError(msg) =>
      assert_true(msg.contains("Route plugin error: route-plugin-failed"))
    _ => fail("expected LayoutError from custom route plugin")
  } noraise {
    _ => fail("expected LayoutError from custom route plugin")
  }
}

///|
test "vars config invalid theme-overrides key raises ConfigError" {
  let source =
    #|vars: {
    #|  d2-config: {
    #|    theme-overrides: {
    #|      ZZ9: red
    #|    }
    #|  }
    #|}
    #|a -> b
  try @diago.compile(source) catch {
    ConfigError(msg) =>
      assert_true(msg.contains("\"ZZ9\" is not a valid theme code"))
    _ => fail("expected ConfigError for invalid theme override key")
  } noraise {
    _ => fail("expected ConfigError for invalid theme override key")
  }
}

///|
test "vars config invalid theme-overrides color raises ConfigError" {
  let source =
    #|vars: {
    #|  d2-config: {
    #|    theme-overrides: {
    #|      B1: definitely-not-a-color
    #|    }
    #|  }
    #|}
    #|a -> b
  try @diago.compile(source) catch {
    ConfigError(msg) =>
      assert_true(
        msg.contains(
          "expected \"B1\" to be a valid named color (\"orange\") or a hex code (\"#f0ff3a\")",
        ),
      )
    _ => fail("expected ConfigError for invalid theme override color")
  } noraise {
    _ => fail("expected ConfigError for invalid theme override color")
  }
}

///|
test "dark-theme-id alone does not replace base light theme" {
  let source =
    #|vars: {
    #|  d2-config: {
    #|    dark-theme-id: 300
    #|  }
    #|}
    #|a -> b
  let svg = @diago.compile(source)
  assert_true(!svg.contains("text-mono"))
}

///|
test "vars config pad is preserved in diagram config" {
  let source =
    #|vars: {
    #|  d2-config: {
    #|    pad: 16
    #|  }
    #|}
    #|a -> b
  let diagram = @diago.compile_diagram(source)
  match diagram.config {
    Some(config) => assert_eq(config.pad, Some(16.0))
    None => fail("expected diagram config")
  }
}

///|
test "dark-theme-id enables css media theme variables" {
  let source =
    #|vars: {
    #|  d2-config: {
    #|    dark-theme-id: 200
    #|  }
    #|}
    #|a -> b
  let svg = @diago.compile(source)
  assert_true(svg.contains("@media screen and (prefers-color-scheme:dark)"))
  assert_true(svg.contains(".fill-N7{fill:#1E1E2E;}"))
}

///|
test "without dark-theme-id svg keeps static theme colors" {
  let source =
    #|a -> b
  let svg = @diago.compile(source)
  assert_true(!svg.contains("@media screen and (prefers-color-scheme: dark)"))
}

///|
test "LaTeX labels report an unsupported feature" {
  let source =
    #|formula: |tex
    #|  x^2
    #||
  try @diago.compile(source) catch {
    UnsupportedFeature(message) =>
      assert_eq(message, "LaTeX labels are not supported")
    _ => fail("expected unsupported LaTeX error")
  } noraise {
    _ => fail("expected unsupported LaTeX error")
  }
}

///|
test "source sketch config reports an unsupported feature" {
  let source =
    #|vars: {
    #|  d2-config: {
    #|    sketch: true
    #|  }
    #|}
    #|a -> b
  try @diago.compile(source) catch {
    UnsupportedFeature(message) =>
      assert_eq(message, "sketch rendering is not supported")
    _ => fail("expected unsupported sketch error")
  } noraise {
    _ => fail("expected unsupported sketch error")
  }
}

///|
test "sketch style reports an unsupported feature" {
  let source =
    #|a: {
    #|  style.sketch: true
    #|}
  try @diago.compile(source) catch {
    UnsupportedFeature(message) =>
      assert_eq(message, "sketch rendering is not supported")
    _ => fail("expected unsupported sketch error")
  } noraise {
    _ => fail("expected unsupported sketch error")
  }
}

///|
test "sketch compile option reports an unsupported feature" {
  try
    @diago.compile(
      "a -> b",
      options=@diago.CompileOptions::new().with_sketch(Some(true)),
    )
  catch {
    UnsupportedFeature(message) =>
      assert_eq(message, "sketch rendering is not supported")
    _ => fail("expected unsupported sketch error")
  } noraise {
    _ => fail("expected unsupported sketch error")
  }
}

///|
test "system SVG uses system faces for labels, code and Markdown" {
  let source =
    #|a: 工作区
    #|b: |md
    #|  # Heading
    #|  **Bold** and `code`
    #||
    #|c: |js
    #|  // comment
    #||
    #|a -> b -> c
  let svg = @diago.compile_system_svg(source)
  assert_true(svg.contains("工作区"))
  assert_true(svg.contains("<strong>Bold</strong>"))
  assert_true(svg.contains("system-ui, sans-serif"))
  assert_true(svg.contains("ui-monospace, monospace"))
  assert_true(svg.contains("font-weight:600"))
  assert_false(svg.contains("@font-face"))
  assert_false(svg.contains("data:application/font"))
  assert_eq(@diago.compile_system_svg(""), "")
}
