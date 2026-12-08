///|
#external
priv type Context

///|
#external
priv type Dimensions

///|
extern "js" fn new_context() -> Context =
  #| () => {
  #|   const context = document.createElement("canvas").getContext("2d");
  #|   if (!context) throw new Error("Diago text measurement requires a Canvas 2D context");
  #|   context.textAlign = "left";
  #|   context.textBaseline = "alphabetic";
  #|   return context;
  #| }

///|
extern "js" fn Context::measure(
  self : Context,
  font : String,
  text : String,
  size : Int32,
  bounds_with_dot : Bool,
  code_line_height : Bool,
) -> Dimensions =
  #| (context, font, text, size, boundsWithDot, codeLineHeight) => {
  #|   context.font = font;
  #|   const lines = text.split("\n");
  #|   let width = 0;
  #|   let firstContent = -1;
  #|   let lastContent = -1;
  #|   for (const [index, line] of lines.entries()) {
  #|     if (line.trim()) {
  #|       if (firstContent < 0) firstContent = index;
  #|       lastContent = index;
  #|     }
  #|     // Match the whitespace that SVG emits for code labels.
  #|     const run = codeLineHeight ? line.replaceAll(" ", "\u00a0").replaceAll("\t", "\u00a0".repeat(4)) : line;
  #|     const metrics = context.measureText(run);
  #|     const left = -metrics.actualBoundingBoxLeft;
  #|     const right = metrics.actualBoundingBoxRight;
  #|     const lineWidth = boundsWithDot
  #|       ? Math.max(right, metrics.width) - Math.min(left, 0)
  #|       : right - left;
  #|     width = Math.max(width, lineWidth);
  #|   }
  #|   const fontBounds = context.measureText("");
  #|   const fontHeight = fontBounds.fontBoundingBoxAscent + fontBounds.fontBoundingBoxDescent;
  #|   if (codeLineHeight) {
  #|     // Keep Diago's code baseline spacing and blank-line padding with the
  #|     // selected font's bounds for the first line.
  #|     const leading = firstContent > 0 ? size : 0;
  #|     const trailing = lines.length - 1 - lastContent;
  #|     return { width, height: fontHeight + leading + (lines.length - 1 + trailing) * size * 1.3 };
  #|   }
  #|   const height = firstContent < 0 ? 0 : fontHeight + (lastContent - firstContent) * size;
  #|   return { width, height };
  #| }

///|
extern "js" fn Dimensions::width(self : Dimensions) -> Double =
  #| dimensions => dimensions.width

///|
extern "js" fn Dimensions::height(self : Dimensions) -> Double =
  #| dimensions => dimensions.height

///|
/// Create a browser Canvas 2D text measurer. Map each face and pixel size to
/// a valid CSS font shorthand and load the corresponding fonts before measuring.
pub fn measurer(font : (@fonts.Face, Int32) -> String) -> @fonts.Measurer {
  let context = new_context()
  @fonts.Measurer::new(fn(request) {
    let dimensions = context.measure(
      font(request.face, request.font_size),
      request.text,
      request.font_size,
      request.bounds_with_dot,
      request.code_line_height,
    )
    { width: dimensions.width(), height: dimensions.height(), }
  })
}

///|
#derive(Debug)
pub(all) suberror FontFamilyError {
  InvalidSansFamilies
  InvalidMonoFamilies
}

///|
/// Create a Canvas measurer from CSS font family names in fallback order.
/// Both lists must contain nonempty, unquoted names. Load any custom fonts
/// before measuring. The requested face determines the weight and style.
pub fn measurer_for_families(
  sans~ : ArrayView[String],
  mono~ : ArrayView[String],
) -> @fonts.Measurer raise FontFamilyError {
  guard @font_css.family_list(sans) is Some(sans) else {
    raise InvalidSansFamilies
  }
  guard @font_css.family_list(mono) is Some(mono) else {
    raise InvalidMonoFamilies
  }
  measurer(fn(face, size) {
    let (style, family) = match face {
      SansRegular => ("", sans)
      SansBold => ("bold ", sans)
      SansSemibold => ("600 ", sans)
      SansItalic => ("italic ", sans)
      MonoRegular => ("", mono)
      MonoBold => ("bold ", mono)
      MonoItalic => ("italic ", mono)
    }
    "\{style}\{size}px \{family}"
  })
}
