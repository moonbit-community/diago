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
    Some(CssFamily(@font_css.family_for_face(face, sans~, mono~)))
  }
  @svg_compile.compile_svg(source, fonts~, measurer=Some(measurer), salt?)
}

///|
extern "js" fn parse_font_stack(value : String) -> String =
  #| value => {
  #|   const style = document.createElement("span").style;
  #|   style.fontFamily = value;
  #|   if (style.fontFamily === "") return "";
  #|   // Validate that the family is also usable in a Canvas font shorthand.
  #|   // CSS-wide keywords and unresolved variables cannot set its size.
  #|   style.font = "16px " + style.fontFamily;
  #|   return style.fontSize === "16px" ? style.fontFamily : "";
  #| }

///|
/// Compile inline browser SVG from two resolved CSS font-family values.
/// Load any custom fonts before compiling. The browser parses both lists
/// before Canvas measurement and SVG emission.
pub fn compile_svg_from_css(
  source : String,
  sans~ : String,
  mono~ : String,
  salt? : String,
) -> String raise {
  let sans = parse_font_stack(sans)
  let mono = parse_font_stack(mono)
  guard !sans.is_empty() else {
    raise @canvas.FontFamilyError::InvalidSansFamilies
  }
  guard !mono.is_empty() else {
    raise @canvas.FontFamilyError::InvalidMonoFamilies
  }
  fn family(face) {
    @font_css.family_for_face(face, sans~, mono~)
  }
  let measurer = @canvas.measurer(fn(face, size) {
    @font_css.shorthand(face, size, family(face))
  })
  @svg_compile.compile_svg_with_fonts(
    source,
    fonts=CssStacks(family),
    measurer=Some(measurer),
    salt?,
  )
}
