///|
/// Format a CSS family fallback list from unquoted names.
pub fn family_list(names : ArrayView[String]) -> String? {
  if names.is_empty() || names.any(name => name.is_empty()) {
    return None
  }
  Some(
    names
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
        _ => "\"\{string_content(name, xml_safe=true)}\""
      }
    })
    .join(", "),
  )
}

///|
pub fn string_content(value : String, xml_safe~ : Bool = false) -> String {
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
pub(all) enum Resolver {
  Sources(@fonts.Resolver)
  CssStacks((@fonts.Face) -> String)
}

///|
pub fn[T] family_for_face(face : @fonts.Face, sans~ : T, mono~ : T) -> T {
  match face {
    SansRegular | SansBold | SansSemibold | SansItalic => sans
    MonoRegular | MonoBold | MonoItalic => mono
  }
}

///|
pub fn shorthand(face : @fonts.Face, size : Int32, family : String) -> String {
  let style = match face {
    SansRegular | MonoRegular => ""
    SansBold | MonoBold => "bold "
    SansSemibold => "600 "
    SansItalic | MonoItalic => "italic "
  }
  "\{style}\{size}px \{family}"
}
