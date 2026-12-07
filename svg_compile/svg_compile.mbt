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
  parse_options~ : @compiler.ParseOptions = @compiler.ParseOptions::new(),
) -> String raise SvgCompileError {
  let compiled = match
    @compiler.compile_graph("diagram", source, options=parse_options) {
    Ok(compiled) => compiled
    Err(error) => raise CompileError(error)
  }
  let diagram = match
    @pipeline.compile_diagram(
      compiled.graph_input(),
      compiled.source_config(),
      options=@pipeline.DiagramOptions::new().with_measurer(measurer),
    ) {
    Ok(diagram) => diagram
    Err(error) => raise PipelineError(error)
  }
  match
    @pipeline.render_svg(
      diagram,
      fonts~,
      options=@pipeline.RenderOptions::new().with_measurer(measurer),
    ) {
    Ok(svg) => svg
    Err(error) => raise PipelineError(error)
  }
}
