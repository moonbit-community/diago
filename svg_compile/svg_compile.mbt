///|
#derive(Debug)
pub(all) suberror SvgCompileError {
  CompileError(@compiler.CompileError)
  PipelineError(@pipeline.LibError)
}

///|
/// Compile source to SVG with caller-provided font sources and text metrics.
/// Layout and rendering use the diagram's source configuration.
pub fn compile_svg(
  source : String,
  fonts~ : @fonts.Resolver,
  measurer~ : @fonts.Measurer? = None,
  import_resolver~ : @ir.ImportResolver? = None,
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
    let config = @pipeline.resolve_svg_config(diagram.config, measurer~)
    @pipeline.render_svg(diagram, config, fonts~)
  } catch {
    error => raise PipelineError(error)
  }
}
