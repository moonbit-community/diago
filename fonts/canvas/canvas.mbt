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
  make_measurer(fn(request) { font(request.face, request.font_size) })
}

///|
/// Measure a system-font diagram with the same CSS faces used in its SVG.
pub fn system_measurer() -> @fonts.Measurer {
  make_measurer(fn(request) {
    // Syntax-highlighted code uses the regular monospace advance.
    let face = if request.code_line_height {
      @fonts.Face::MonoRegular
    } else {
      request.face
    }
    let css = face.system_font()
    "\{css.style} \{css.weight} \{request.font_size}px \{css.family}"
  })
}

///|
fn make_measurer(font : (@fonts.MeasureRequest) -> String) -> @fonts.Measurer {
  let context = new_context()
  @fonts.Measurer::new(fn(request) {
    let dimensions = context.measure(
      font(request),
      request.text,
      request.font_size,
      request.bounds_with_dot,
      request.code_line_height,
    )
    { width: dimensions.width(), height: dimensions.height(), }
  })
}
