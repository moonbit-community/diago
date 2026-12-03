///|
#export_name("compile_svg")
pub fn compile_svg(source : String) -> String {
  let measurer = @canvas.measurer(fn(face, size) {
    "\{size}px 'Diago Canvas \{face.name()}'"
  })
  try! @diago.compile(
    source,
    options=@diago.CompileOptions::new().with_measurer(Some(measurer)),
  )
}
