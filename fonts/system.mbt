///|
/// CSS properties used for a system-font diagram face.
pub struct SystemFont {
  family : String
  weight : Int32
  style : String
}

///|
pub fn Face::system_font(self : Face) -> SystemFont {
  let family = match self {
    MonoRegular | MonoBold | MonoItalic => "ui-monospace, monospace"
    _ => "system-ui, sans-serif"
  }
  let weight = match self {
    SansBold | MonoBold => 700
    SansSemibold => 600
    _ => 400
  }
  let style = match self {
    SansItalic | MonoItalic => "italic"
    _ => "normal"
  }
  { family, weight, style, }
}
