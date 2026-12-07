///|
fn css_family_declaration(
  names : Array[String],
  face : @fonts.Face,
) -> String raise @render_api.RenderError {
  if names.is_empty() || names.any(name => name.is_empty()) {
    raise @render_api.render_failed(
      "empty CSS font family for '\{face.name()}'",
    )
  }
  let families = names
    .map(name => {
      match name.to_lower() {
        "serif"
        | "sans-serif"
        | "monospace"
        | "cursive"
        | "fantasy"
        | "system-ui"
        | "ui-serif"
        | "ui-sans-serif"
        | "ui-monospace"
        | "ui-rounded"
        | "math"
        | "emoji"
        | "fangsong" => name
        _ => "\"\{css_string_content(name, xml_safe=true)}\""
      }
    })
    .join(", ")
  let style = match face {
    SansBold | MonoBold => "font-weight: bold;"
    SansSemibold => "font-weight: 600;"
    SansItalic | MonoItalic => "font-style: italic;"
    _ => ""
  }
  "font-family: \{families};\{style}"
}

///|
fn css_string_content(value : String, xml_safe~ : Bool = false) -> String {
  let output = StringBuilder()
  for char in value {
    match char {
      '\\' => output.write_string("\\\\")
      '"' => output.write_string("\\\"")
      '\n' => output.write_string("\\a ")
      '\r' => output.write_string("\\d ")
      '\u000C' => output.write_string("\\c ")
      '\u0000' => output.write_char('\uFFFD')
      _ if xml_safe && (char < ' ' || char == '<' || char == '>' || char == '&') =>
        output.write_string("\\\{char.to_int().to_string(radix=16)} ")
      _ => output.write_char(char)
    }
  }
  output.to_string()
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
