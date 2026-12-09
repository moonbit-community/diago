///|
#derive(Debug)
pub(all) suberror SvgCompileError {
  CompileError(@compiler.CompileError)
  PipelineError(@pipeline.LibError)
}

///|
/// Compile source to SVG with caller-provided font sources and text metrics.
/// The CSS scope includes the font sources used by this render. Pass salt to
/// distinguish otherwise identical instances and override the source salt.
pub fn compile_svg(
  source : String,
  fonts~ : @fonts.Resolver,
  measurer~ : @fonts.Measurer? = None,
  import_resolver~ : @ir.ImportResolver? = None,
  salt? : String,
) -> String raise SvgCompileError {
  compile_svg_with_fonts(
    source,
    fonts=Sources(fonts),
    measurer~,
    import_resolver~,
    salt?,
  )
}

///|
#internal(diago)
pub fn compile_svg_with_fonts(
  source : String,
  fonts~ : @font_css.Resolver,
  measurer~ : @fonts.Measurer? = None,
  import_resolver~ : @ir.ImportResolver? = None,
  salt? : String,
) -> String raise SvgCompileError {
  let compiled = @compiler.compile_graph_with_imports(
    "diagram",
    source,
    import_resolver~,
  ) catch {
    error => raise CompileError(error)
  }
  try {
    let diagram = @pipeline.compile_diagram(
      compiled.graph_input(),
      compiled.source_config(),
      measurer~,
    )
    let config = @pipeline.resolve_svg_config(diagram.config, measurer~, salt~)
    @pipeline.render_svg_with_fonts(diagram, config, fonts~)
  } catch {
    error => raise PipelineError(error)
  }
}
