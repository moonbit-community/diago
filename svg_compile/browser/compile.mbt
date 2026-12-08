///|
/// Compile source to SVG with the browser's fonts. Both lists contain unquoted
/// CSS family names in fallback order. Load any custom fonts before compiling.
/// The same lists drive Canvas measurement and the SVG font declarations.
/// Pass salt to distinguish otherwise identical inline SVG instances.
pub fn compile_svg(
  source : String,
  sans~ : Array[String],
  mono~ : Array[String],
  salt? : String,
) -> String raise {
  let measurer = @canvas.measurer_for_families(sans~, mono~)
  let fonts : @fonts.Resolver = face => {
    let families = match face {
      SansRegular | SansBold | SansSemibold | SansItalic => sans
      MonoRegular | MonoBold | MonoItalic => mono
    }
    Some(CssFamily(families))
  }
  @svg_compile.compile_svg(source, fonts~, measurer=Some(measurer), salt?)
}
