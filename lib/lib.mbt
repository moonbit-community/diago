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
pub using @pipeline {type LayoutEngine, type LibError}

///|
#derive(Debug, Eq)
pub(all) enum OutputMode {
  Svg
  Ascii
  Unicode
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
#alias(new, pending_deprecated="Use `DiagramOptions(...)` instead")
pub fn DiagramOptions::DiagramOptions() -> DiagramOptions {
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
#alias(new, pending_deprecated="Use `RenderOptions(...)` instead")
pub fn RenderOptions::RenderOptions() -> RenderOptions {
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
#warnings("-result_error_return")
pub fn compile_diagram(
  graph_input : @graph.GraphInput,
  source_config : @diagram.Config?,
  options~ : DiagramOptions = DiagramOptions::new(),
) -> Result[@diagram.Diagram, LibError] {
  Ok(
    @pipeline.compile_diagram(
      graph_input,
      source_config,
      layout_engine=options.layout_engine,
      direction=options.direction,
      target_spec=options.target_spec,
      theme_name=options.theme_name,
      layout_plugin=options.layout_plugin.map(@pipeline.LayoutPlugin::new),
      route_plugin=options.route_plugin.map(@pipeline.RoutePlugin::new),
      measurer=options.measurer,
    ),
  ) catch {
    err => Err(err)
  }
}

///|
#warnings("-result_error_return")
pub fn render(
  diagram : @diagram.Diagram,
  options~ : RenderOptions = RenderOptions::new(),
) -> Result[String, LibError] {
  Ok(render_output(diagram, options~)) catch {
    err => Err(err)
  }
}

///|
/// Render a diagram in the configured output format.
pub fn render_output(
  diagram : @diagram.Diagram,
  options~ : RenderOptions = RenderOptions::new(),
) -> String raise LibError {
  if options.sketch.unwrap_or(false) {
    raise UnsupportedFeature("sketch rendering is not supported")
  }
  match options.output_mode {
    Svg => {
      let config = @pipeline.resolve_svg_config(
        diagram.config,
        theme_name=options.theme_name,
        dark_theme_id=options.dark_theme_id,
        sketch=options.sketch,
        pad=options.pad,
        center=options.center,
        theme_overrides=options.theme_overrides,
        dark_theme_overrides=options.dark_theme_overrides,
        scale=options.scale,
        no_xml_tag=options.no_xml_tag,
        salt=options.salt,
        omit_version=options.omit_version,
        measurer=options.measurer,
      )
      @pipeline.render_svg(diagram, config, fonts=@builtin_fonts.resolve)
    }
    Ascii => @renderer_ascii.render(diagram, @renderer_ascii.AsciiConfig::new())
    Unicode => @renderer_unicode.render(diagram)
  }
}
