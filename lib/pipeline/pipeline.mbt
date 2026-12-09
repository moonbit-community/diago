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
/// Library-layer orchestration for layout and rendering.

///|
#derive(Debug, Eq)
pub(all) enum LayoutEngine {
  Auto
  Dagre
  Elk
  Railway
}

///|
#derive(Eq, Debug)
pub(all) suberror LibError {
  LayoutError(String)
  RenderError(String)
  ConfigError(String)
  TargetError(String)
  UnsupportedFeature(String)
}

///|
pub fn compile_diagram(
  graph_input : @graph.GraphInput,
  source_config : @diagram.Config?,
  layout_engine~ : LayoutEngine = Auto,
  direction~ : @engine_api.Direction = Down,
  target_spec~ : String? = None,
  theme_name~ : String? = None,
  layout_plugin~ : LayoutPlugin? = None,
  route_plugin~ : RoutePlugin? = None,
  measurer~ : @fonts.Measurer? = None,
) -> @diagram.Diagram raise LibError {
  if graph_input.uses_latex_labels() {
    raise UnsupportedFeature("LaTeX labels are not supported")
  }
  if graph_input.uses_sketch_styles() ||
    source_config
    .map(fn(config) { config.sketch.unwrap_or(false) })
    .unwrap_or(false) {
    raise UnsupportedFeature("sketch rendering is not supported")
  }
  let effective_layout_engine = resolve_layout_engine(
    layout_engine, source_config,
  )
  let graph_input = match source_config {
    Some(source) => {
      let theme = match theme_name {
        Some(theme_name) => Some(@themes.get_theme_by_name(theme_name))
        None =>
          match source.theme_id {
            Some(theme_id) => Some(@themes.get_theme(theme_id))
            None => None
          }
      }
      let graph_input = match theme {
        Some(value) if value.rules.mono => graph_input.with_default_font("mono")
        _ if source.sketch.unwrap_or(false) =>
          graph_input.with_default_font("hand-drawn")
        _ => graph_input
      }
      match theme {
        Some(value) if value.rules.caps_lock => graph_input.with_caps_lock()
        _ => graph_input
      }
    }
    None => graph_input
  }
  let config = @engine_api.LayoutConfig::new().with_measurer(measurer)
  let laid_out_graph = match layout_plugin {
    Some(plugin) =>
      match plugin.run(graph_input, config, direction) {
        Ok(graph) => graph
        Err(e) => raise LayoutError("Layout plugin error: \{e}")
      }
    None =>
      match effective_layout_engine {
        Auto | Dagre =>
          @engine_api.layout_with_engine(
            @engine_dagre.DagreEngine::new(),
            graph_input,
            config,
            direction,
          ) catch {
            e => raise LayoutError(e.to_string())
          }
        Elk =>
          @engine_api.layout_with_engine(
            @engine_elk.ElkEngine::new(),
            graph_input,
            config,
            direction,
          ) catch {
            e => raise LayoutError(e.to_string())
          }
        Railway =>
          @engine_api.layout_with_engine(
            @engine_railway.RailwayEngine::new(),
            graph_input,
            config,
            direction,
          ) catch {
            e => raise LayoutError(e.to_string())
          }
      }
  }
  let routed_graph = match route_plugin {
    Some(plugin) =>
      match plugin.run(laid_out_graph) {
        Ok(graph) => graph
        Err(e) => raise LayoutError("Route plugin error: \{e}")
      }
    None => laid_out_graph
  }
  let diagram = @diagram.from_graph(routed_graph, source_config)
  select_target_board(diagram, target_spec)
}

///|
pub fn render_svg(
  diagram : @diagram.Diagram,
  render_config : @renderer_svg_core.SvgConfig,
  fonts~ : @fonts.Resolver,
) -> String raise LibError {
  render_svg_with_fonts(diagram, render_config, fonts=Sources(fonts))
}

///|
#internal(diago)
pub fn render_svg_with_fonts(
  diagram : @diagram.Diagram,
  render_config : @renderer_svg_core.SvgConfig,
  fonts~ : @font_css.Resolver,
) -> String raise LibError {
  if diagram.shapes.is_empty() {
    return ""
  }
  let diagram = diagram.with_render_hash_config(
    render_config.theme_id,
    render_config.dark_theme_id,
    render_config.sketch,
  )
  @renderer_svg_core.render_svg_with_fonts(diagram, render_config, fonts~) catch {
    e => raise RenderError(e.to_string())
  }
}

///|
fn resolve_layout_engine(
  requested_layout_engine : LayoutEngine,
  source_config : @diagram.Config?,
) -> LayoutEngine raise LibError {
  if requested_layout_engine != Auto {
    return requested_layout_engine
  }
  match source_config {
    Some(config) =>
      match config.layout_engine {
        Some(layout_name) =>
          match parse_layout_engine_name(layout_name) {
            Some(engine) => engine
            None =>
              raise ConfigError(
                "unsupported layout engine '\{layout_name}' from vars.d2-config.layout-engine. Expected dagre, elk, or railway.",
              )
          }
        None => Dagre
      }
    None => Dagre
  }
}

///|
fn parse_layout_engine_name(name : String) -> LayoutEngine? {
  match name.to_lower() {
    "auto" => Some(Auto)
    "dagre" => Some(Dagre)
    "elk" => Some(Elk)
    "railway" => Some(Railway)
    _ => None
  }
}

///|
pub fn resolve_svg_config(
  source_config : @diagram.Config?,
  theme_name~ : String? = None,
  dark_theme_id~ : Int32? = None,
  sketch~ : Bool? = None,
  pad~ : Double? = None,
  center~ : Bool? = None,
  theme_overrides~ : @diagram.ThemeOverrides? = None,
  dark_theme_overrides~ : @diagram.ThemeOverrides? = None,
  scale~ : Double? = None,
  no_xml_tag~ : Bool? = None,
  salt~ : String? = None,
  omit_version~ : Bool? = None,
  measurer~ : @fonts.Measurer? = None,
) -> @renderer_svg_core.SvgConfig {
  let source = source_config.unwrap_or_else(() => @diagram.Config::new())
  let mut resolved = match (theme_name, source.theme_id) {
    (Some(name), _) => @renderer_svg_core.SvgConfig::with_theme_name(name)
    (None, Some(id)) => @renderer_svg_core.SvgConfig::with_theme(id)
    (None, None) => @renderer_svg_core.SvgConfig::new()
  }
  if prefer_override(pad, source.pad) is Some(value) {
    resolved = resolved.with_padding(value)
  }
  resolved
  .with_render_options(
    prefer_override(dark_theme_id, source.dark_theme_id),
    @diagram.merge_theme_overrides(source.theme_overrides, theme_overrides),
    @diagram.merge_theme_overrides(
      source.dark_theme_overrides,
      dark_theme_overrides,
    ),
    center.unwrap_or(source.center.unwrap_or(false)),
    sketch.unwrap_or(source.sketch.unwrap_or(false)),
    prefer_override(scale, source.scale),
    no_xml_tag.unwrap_or(source.no_xml_tag.unwrap_or(false)),
    prefer_override(salt, source.salt),
    omit_version.unwrap_or(source.omit_version.unwrap_or(false)),
  )
  .with_measurer(measurer)
}

///|
fn[T] prefer_override(override_value : T?, source_value : T?) -> T? {
  match override_value {
    Some(_) => override_value
    None => source_value
  }
}

///|
priv struct TargetSelection {
  path : Array[String]
  no_children : Bool
}

///|
fn select_target_board(
  diagram : @diagram.Diagram,
  target_spec : String?,
) -> @diagram.Diagram raise LibError {
  match target_spec {
    None => diagram
    Some(spec) => {
      let selection = parse_target_selection(spec)
      let target = if selection.path.length() == 0 {
        diagram
      } else {
        match diagram.get_board(selection.path) {
          Some(board) => board
          None => raise TargetError("Target board not found: \{spec}")
        }
      }
      if selection.no_children {
        target.without_children()
      } else {
        target
      }
    }
  }
}

///|
fn parse_target_selection(spec : String) -> TargetSelection raise LibError {
  if spec == "*" {
    return { path: [], no_children: false, }
  }
  if spec.length() == 0 {
    return { path: [], no_children: true, }
  }
  let no_children = !spec.has_suffix(".*")
  let target = if no_children {
    spec
  } else {
    spec[:spec.length() - 2].to_owned()
  }
  if target.length() == 0 {
    return { path: [], no_children, }
  }
  match @parser.parse_key_path(target) {
    Ok(key_path) => { path: key_path.to_strings(), no_children, }
    Err(_) => raise TargetError("Invalid target: \{spec}")
  }
}
