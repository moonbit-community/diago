///|
// Node has no DOM. Record the font shorthands assigned by the public measurer.
extern "js" fn record_canvas_fonts(run : () -> Unit) -> FixedArray[String] =
  #| run => {
  #|   const hadDocument = Object.hasOwn(globalThis, "document");
  #|   const previous = globalThis.document;
  #|   const fonts = [];
  #|   const context = {
  #|     set font(value) { fonts.push(value); },
  #|     measureText() {
  #|       return {
  #|         width: 0, actualBoundingBoxLeft: 0, actualBoundingBoxRight: 0,
  #|         fontBoundingBoxAscent: 0, fontBoundingBoxDescent: 0,
  #|       };
  #|     },
  #|   };
  #|   globalThis.document = { createElement: (tag) => {
  #|     // Pass through an already valid stack in Node's CSSOM stub.
  #|     if (tag === "span") return { style: { fontSize: "16px" } };
  #|     return { getContext: () => context };
  #|   } };
  #|   try {
  #|     run();
  #|     return fonts;
  #|   } finally {
  #|     if (hadDocument) globalThis.document = previous;
  #|     else delete globalThis.document;
  #|   }
  #| }

///|
test "family lists preserve order, quoting, and face styles" {
  let captured = record_canvas_fonts(fn() {
    let measurer = try! @canvas.measurer_for_families(
      sans=["Example Sans", "Serif"],
      mono=["Example \"Mono\"", "monospace"],
    )
    for
      face in [
        @fonts.Face::SansRegular,
        SansBold,
        SansSemibold,
        SansItalic,
        MonoRegular,
        MonoBold,
        MonoItalic,
      ] {
      ignore(
        measurer.measure({
          text: "Diago",
          font_size: 18,
          face,
          bounds_with_dot: false,
          code_line_height: false,
        }),
      )
    }
  })
  assert_eq(captured, [
    "18px \"Example Sans\", Serif", "bold 18px \"Example Sans\", Serif", "600 18px \"Example Sans\", Serif",
    "italic 18px \"Example Sans\", Serif", "18px \"Example \\\"Mono\\\"\", monospace",
    "bold 18px \"Example \\\"Mono\\\"\", monospace", "italic 18px \"Example \\\"Mono\\\"\", monospace",
  ])
}

///|
test "invalid font family lists are rejected before creating a canvas" {
  try @canvas.measurer_for_families(sans=[], mono=["monospace"]) catch {
    InvalidSansFamilies => ()
    InvalidMonoFamilies => fail("expected an invalid sans family list")
  } noraise {
    _ => fail("expected an invalid sans family list")
  }
  try
    @canvas.measurer_for_families(sans=["sans-serif"], mono=["", "monospace"])
  catch {
    InvalidMonoFamilies => ()
    InvalidSansFamilies => fail("expected an invalid mono family list")
  } noraise {
    _ => fail("expected an invalid mono family list")
  }
}

///|
test "browser compilation uses the same family lists for measurement and SVG" {
  let source =
    #|a: Label { style.bold: false }
    #|b: Code { style.font: mono; style.bold: false }
  let output = StringBuilder()
  let measured = record_canvas_fonts(fn() {
    output.write_string(
      try! @browser.compile_svg(source, sans=["Example Sans", "sans-serif"], mono=[
        "Example Mono", "monospace",
      ]),
    )
  })
  let svg = output.to_string()
  for
    families in ["\"Example Sans\", sans-serif", "\"Example Mono\", monospace"] {
    assert_true(measured.any(font => font.has_suffix("px " + families)))
    assert_true(svg.contains("font-family: " + families + ";"))
  }
  assert_false(svg.contains("@font-face"))
}

///|
test "browser compilation preserves quoted names in CSS font stacks" {
  let source =
    #|a: Label { style.bold: false }
    #|b: Code { style.font: mono; style.bold: false }
  let sans = "\"A, B\", \"serif\", serif"
  let mono = "\"Example Mono\", monospace"
  let output = StringBuilder()
  let measured = record_canvas_fonts(fn() {
    output.write_string(
      try! @browser.compile_svg_from_css(source, sans~, mono~),
    )
  })
  let svg = output.to_string()
  for families in [sans, mono] {
    assert_true(measured.any(font => font.has_suffix("px " + families)))
    assert_true(svg.contains("font-family: " + families + ";"))
  }
  assert_false(svg.contains("@font-face"))
}
