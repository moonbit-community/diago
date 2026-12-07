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
pub(all) enum OutputMode {
  Svg
  Ascii
  Unicode
}

///|
#derive(Debug, Eq)
pub(all) enum LayoutEngine {
  Auto
  Dagre
  Elk
  Railway
}

///|
pub struct DiagramOptions {
  layout_engine : LayoutEngine
  direction : @engine_api.Direction
  target_spec : String?
  theme_name : String?
  layout_plugin : ((
    @graph.GraphInput,
    @engine_api.LayoutConfig,
    @engine_api.Direction,
  ) -> Result[@graph.GraphInput, String])?
  route_plugin : ((@graph.GraphInput) -> Result[@graph.GraphInput, String])?
  measurer : @fonts.Measurer?
}

///|
pub fn DiagramOptions::new() -> DiagramOptions {
  {
    layout_engine: Auto,
    direction: Down,
    target_spec: None,
    theme_name: None,
    layout_plugin: None,
    route_plugin: None,
    measurer: None,
  }
}

///|
pub fn DiagramOptions::with_layout_engine(
  self : DiagramOptions,
  layout_engine : LayoutEngine,
) -> DiagramOptions {
  { ..self, layout_engine, }
}

///|
pub fn DiagramOptions::with_direction(
  self : DiagramOptions,
  direction : @engine_api.Direction,
) -> DiagramOptions {
  { ..self, direction, }
}

///|
pub fn DiagramOptions::with_target_spec(
  self : DiagramOptions,
  target_spec : String?,
) -> DiagramOptions {
  { ..self, target_spec, }
}

///|
pub fn DiagramOptions::with_theme_name(
  self : DiagramOptions,
  theme_name : String?,
) -> DiagramOptions {
  { ..self, theme_name, }
}

///|
pub fn DiagramOptions::with_layout_plugin(
  self : DiagramOptions,
  layout_plugin : ((
    @graph.GraphInput,
    @engine_api.LayoutConfig,
    @engine_api.Direction,
  ) -> Result[@graph.GraphInput, String])?,
) -> DiagramOptions {
  { ..self, layout_plugin, }
}

///|
pub fn DiagramOptions::with_route_plugin(
  self : DiagramOptions,
  route_plugin : ((@graph.GraphInput) -> Result[@graph.GraphInput, String])?,
) -> DiagramOptions {
  { ..self, route_plugin, }
}

///|
pub fn DiagramOptions::with_measurer(
  self : DiagramOptions,
  measurer : @fonts.Measurer?,
) -> DiagramOptions {
  { ..self, measurer, }
}

///|
pub struct RenderOptions {
  output_mode : OutputMode
  theme_name : String?
  dark_theme_id : Int32?
  sketch : Bool?
  pad : Double?
  center : Bool?
  theme_overrides : @diagram.ThemeOverrides?
  dark_theme_overrides : @diagram.ThemeOverrides?
  scale : Double?
  no_xml_tag : Bool?
  salt : String?
  omit_version : Bool?
  measurer : @fonts.Measurer?
}

///|
pub fn RenderOptions::new() -> RenderOptions {
  {
    output_mode: Svg,
    theme_name: None,
    dark_theme_id: None,
    sketch: None,
    pad: None,
    center: None,
    theme_overrides: None,
    dark_theme_overrides: None,
    scale: None,
    no_xml_tag: None,
    salt: None,
    omit_version: None,
    measurer: None,
  }
}

///|
pub fn RenderOptions::with_output_mode(
  self : RenderOptions,
  output_mode : OutputMode,
) -> RenderOptions {
  { ..self, output_mode, }
}

///|
pub fn RenderOptions::with_theme_name(
  self : RenderOptions,
  theme_name : String?,
) -> RenderOptions {
  { ..self, theme_name, }
}

///|
pub fn RenderOptions::with_dark_theme_id(
  self : RenderOptions,
  dark_theme_id : Int32?,
) -> RenderOptions {
  { ..self, dark_theme_id, }
}

///|
pub fn RenderOptions::with_sketch(
  self : RenderOptions,
  sketch : Bool?,
) -> RenderOptions {
  { ..self, sketch, }
}

///|
pub fn RenderOptions::with_pad(
  self : RenderOptions,
  pad : Double?,
) -> RenderOptions {
  { ..self, pad, }
}

///|
pub fn RenderOptions::with_center(
  self : RenderOptions,
  center : Bool?,
) -> RenderOptions {
  { ..self, center, }
}

///|
pub fn RenderOptions::with_theme_overrides(
  self : RenderOptions,
  theme_overrides : @diagram.ThemeOverrides?,
) -> RenderOptions {
  { ..self, theme_overrides, }
}

///|
pub fn RenderOptions::with_dark_theme_overrides(
  self : RenderOptions,
  dark_theme_overrides : @diagram.ThemeOverrides?,
) -> RenderOptions {
  { ..self, dark_theme_overrides, }
}

///|
pub fn RenderOptions::with_scale(
  self : RenderOptions,
  scale : Double?,
) -> RenderOptions {
  { ..self, scale, }
}

///|
pub fn RenderOptions::with_no_xml_tag(
  self : RenderOptions,
  no_xml_tag : Bool?,
) -> RenderOptions {
  { ..self, no_xml_tag, }
}

///|
pub fn RenderOptions::with_salt(
  self : RenderOptions,
  salt : String?,
) -> RenderOptions {
  { ..self, salt, }
}

///|
pub fn RenderOptions::with_omit_version(
  self : RenderOptions,
  omit_version : Bool?,
) -> RenderOptions {
  { ..self, omit_version, }
}

///|
pub fn RenderOptions::with_measurer(
  self : RenderOptions,
  measurer : @fonts.Measurer?,
) -> RenderOptions {
  { ..self, measurer, }
}

///|
#derive(Eq, Debug)
pub(all) enum LibError {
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
  options~ : DiagramOptions = DiagramOptions::new(),
) -> Result[@diagram.Diagram, LibError] {
  if graph_input.uses_latex_labels() {
    return Err(UnsupportedFeature("LaTeX labels are not supported"))
  }
  if graph_input.uses_sketch_styles() ||
    source_config
    .map(fn(config) { config.sketch.unwrap_or(false) })
    .unwrap_or(false) {
    return Err(UnsupportedFeature("sketch rendering is not supported"))
  }
  let effective_layout_engine = match
    resolve_layout_engine(options.layout_engine, source_config) {
    Ok(engine) => engine
    Err(err) => return Err(err)
  }
  let graph_input = match source_config {
    Some(source) => {
      let theme = match options.theme_name {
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
  let config = @engine_api.LayoutConfig::new().with_measurer(options.measurer)
  let laid_out_graph = match options.layout_plugin {
    Some(plugin) =>
      match plugin(graph_input, config, options.direction) {
        Ok(graph) => graph
        Err(e) => return Err(LayoutError("Layout plugin error: \{e}"))
      }
    None =>
      match effective_layout_engine {
        Auto | Dagre =>
          @engine_api.layout_with_engine(
            @engine_dagre.DagreEngine::new(),
            graph_input,
            config,
            options.direction,
          ) catch {
            e => return Err(LayoutError(e.to_string()))
          }
        Elk =>
          @engine_api.layout_with_engine(
            @engine_elk.ElkEngine::new(),
            graph_input,
            config,
            options.direction,
          ) catch {
            e => return Err(LayoutError(e.to_string()))
          }
        Railway =>
          @engine_api.layout_with_engine(
            @engine_railway.RailwayEngine::new(),
            graph_input,
            config,
            options.direction,
          ) catch {
            e => return Err(LayoutError(e.to_string()))
          }
      }
  }
  let routed_graph = match options.route_plugin {
    Some(plugin) =>
      match plugin(laid_out_graph) {
        Ok(graph) => graph
        Err(e) => return Err(LayoutError("Route plugin error: \{e}"))
      }
    None => laid_out_graph
  }
  let diagram = @diagram.from_graph(routed_graph, source_config)
  select_target_board(diagram, options.target_spec)
}

///|
pub fn render(
  diagram : @diagram.Diagram,
  options~ : RenderOptions = RenderOptions::new(),
) -> Result[String, LibError] {
  if options.sketch.unwrap_or(false) {
    return Err(UnsupportedFeature("sketch rendering is not supported"))
  }
  match options.output_mode {
    Svg => render_svg(diagram, options, @renderer_svg.render)
    Ascii =>
      Ok(@renderer_ascii.render(diagram, @renderer_ascii.AsciiConfig::new()))
    Unicode => Ok(@renderer_unicode.render(diagram))
  }
}

///|
fn resolve_layout_engine(
  requested_layout_engine : LayoutEngine,
  source_config : @diagram.Config?,
) -> Result[LayoutEngine, LibError] {
  if requested_layout_engine != Auto {
    return Ok(requested_layout_engine)
  }
  match source_config {
    Some(config) =>
      match config.layout_engine {
        Some(layout_name) =>
          match parse_layout_engine_name(layout_name) {
            Some(engine) => Ok(engine)
            None =>
              Err(
                ConfigError(
                  "unsupported layout engine '\{layout_name}' from vars.d2-config.layout-engine. Expected dagre, elk, or railway.",
                ),
              )
          }
        None => Ok(Dagre)
      }
    None => Ok(Dagre)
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
fn resolve_svg_config(
  options : RenderOptions,
  source_config : @diagram.Config?,
) -> @renderer_svg.SvgConfig {
  let source_theme_id = match source_config {
    Some(config) => config.theme_id
    None => None
  }
  let source_dark_theme_id = match source_config {
    Some(config) => config.dark_theme_id
    None => None
  }
  let effective_dark_theme_id = match options.dark_theme_id {
    Some(v) => Some(v)
    None => source_dark_theme_id
  }
  let effective_sketch = match options.sketch {
    Some(v) => v
    None =>
      match source_config {
        Some(config) => config.sketch.unwrap_or(false)
        None => false
      }
  }
  let mut resolved = match options.theme_name {
    Some(name) => @renderer_svg.SvgConfig::with_theme_name(name)
    None =>
      match source_theme_id {
        Some(theme_id) => @renderer_svg.SvgConfig::with_theme(theme_id)
        None => @renderer_svg.SvgConfig::new()
      }
  }
  let effective_pad = match options.pad {
    Some(v) => Some(v)
    None =>
      match source_config {
        Some(config) => config.pad
        None => None
      }
  }
  match effective_pad {
    Some(pad_value) => resolved = resolved.with_padding(pad_value)
    None => ()
  }
  let source_theme_overrides = match source_config {
    Some(config) => config.theme_overrides
    None => None
  }
  let source_dark_theme_overrides = match source_config {
    Some(config) => config.dark_theme_overrides
    None => None
  }
  let merged_theme_overrides = merge_theme_overrides(
    source_theme_overrides,
    options.theme_overrides,
  )
  let merged_dark_theme_overrides = merge_theme_overrides(
    source_dark_theme_overrides,
    options.dark_theme_overrides,
  )
  let effective_scale = match options.scale {
    Some(v) => Some(v)
    None =>
      match source_config {
        Some(config) => config.scale
        None => None
      }
  }
  let effective_center = match options.center {
    Some(v) => v
    None =>
      match source_config {
        Some(config) => config.center.unwrap_or(false)
        None => false
      }
  }
  let effective_no_xml_tag = match options.no_xml_tag {
    Some(v) => v
    None =>
      match source_config {
        Some(config) => config.no_xml_tag.unwrap_or(false)
        None => false
      }
  }
  let effective_salt = match options.salt {
    Some(v) => Some(v)
    None =>
      match source_config {
        Some(config) => config.salt
        None => None
      }
  }
  let effective_omit_version = match options.omit_version {
    Some(v) => v
    None =>
      match source_config {
        Some(config) => config.omit_version.unwrap_or(false)
        None => false
      }
  }
  resolved
  .with_render_options(
    effective_dark_theme_id, merged_theme_overrides, merged_dark_theme_overrides,
    effective_center, effective_sketch, effective_scale, effective_no_xml_tag, effective_salt,
    effective_omit_version,
  )
  .with_measurer(options.measurer)
}

///|
fn merge_theme_overrides(
  dst : @diagram.ThemeOverrides?,
  src : @diagram.ThemeOverrides?,
) -> @diagram.ThemeOverrides? {
  @diagram.merge_theme_overrides(dst, src)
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
) -> Result[@diagram.Diagram, LibError] {
  match target_spec {
    None => Ok(diagram)
    Some(spec) => {
      let selection = match parse_target_selection(spec) {
        Ok(selection) => selection
        Err(message) => return Err(TargetError(message))
      }
      let target = if selection.path.length() == 0 {
        diagram
      } else {
        match diagram.get_board(selection.path) {
          Some(board) => board
          None => return Err(TargetError("Target board not found: \{spec}"))
        }
      }
      if selection.no_children {
        Ok(target.without_children())
      } else {
        Ok(target)
      }
    }
  }
}

///|
fn parse_target_selection(spec : String) -> Result[TargetSelection, String] {
  if spec == "*" {
    return Ok({ path: [], no_children: false, })
  }
  if spec.length() == 0 {
    return Ok({ path: [], no_children: true, })
  }
  let no_children = !spec.has_suffix(".*")
  let target = if no_children {
    spec
  } else {
    spec[:spec.length() - 2].to_owned()
  }
  if target.length() == 0 {
    return Ok({ path: [], no_children, })
  }
  match @parser.parse_key_path(target) {
    Ok(key_path) => Ok({ path: key_path.to_strings(), no_children, })
    Err(_) => Err("Invalid target: \{spec}")
  }
}

///|
pub fn render_system_svg(
  diagram : @diagram.Diagram,
  options~ : RenderOptions = RenderOptions::new(),
) -> Result[String, LibError] {
  if options.sketch.unwrap_or(false) {
    return Err(UnsupportedFeature("sketch rendering is not supported"))
  }
  render_svg(diagram, options, @svg_core.render_system_svg)
}

///|
fn render_svg(
  diagram : @diagram.Diagram,
  options : RenderOptions,
  renderer : (@diagram.Diagram, @svg_core.SvgConfig) -> String raise @render_api.RenderError,
) -> Result[String, LibError] {
  if diagram.shapes.is_empty() {
    return Ok("")
  }
  let render_config = resolve_svg_config(options, diagram.config)
  let diagram = diagram.with_render_hash_config(
    render_config.theme_id,
    render_config.dark_theme_id,
    render_config.sketch,
  )
  Ok(renderer(diagram, render_config)) catch {
    e => Err(RenderError(e.to_string()))
  }
}
