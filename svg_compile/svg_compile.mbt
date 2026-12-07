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
  let compiled = match
    @compiler.compile_graph_with_imports("diagram", source, import_resolver~) {
    Ok(compiled) => compiled
    Err(error) => raise CompileError(error)
  }
  let diagram = match
    @pipeline.compile_diagram(
      compiled.graph_input(),
      compiled.source_config(),
      measurer~,
    ) {
    Ok(diagram) => diagram
    Err(error) => raise PipelineError(error)
  }
  let config = @pipeline.resolve_svg_config(diagram.config, measurer~)
  match @pipeline.render_svg(diagram, config, fonts~) {
    Ok(svg) => svg
    Err(error) => raise PipelineError(error)
  }
}
