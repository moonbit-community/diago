///|
fn css_family_declaration(
  names : Array[String],
  face : @fonts.Face,
) -> String raise @render_api.RenderError {
  guard @font_css.family_list(names) is Some(families) else {
    raise @render_api.render_failed(
      "empty CSS font family for '\{face.name()}'",
    )
  }
  css_family_style(families, face)
}

///|
fn css_family_style(families : String, face : @fonts.Face) -> String {
  let style = match face {
    SansBold | MonoBold => "font-weight: bold;"
    SansSemibold => "font-weight: 600;"
    SansItalic | MonoItalic => "font-style: italic;"
    _ => ""
  }
  "font-family: \{families};\{style}"
}

///|
/// Render without bundled font assets. The caller supplies sources for the
/// requested font roles, for example loaded TTF bytes or external font URLs.
pub fn render(
  diagram : @diagram.Diagram,
  config : SvgConfig,
  fonts~ : @fonts.Resolver,
) -> String raise @render_api.RenderError {
  render_svg(diagram, config, fonts~)
}
