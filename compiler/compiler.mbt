// Copyright 2025 International Digital Economy Academy
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

///|
/// Compiler-layer API for source parsing and graph compilation.

///|
pub struct ParseOptions {
  import_resolver : @ir.ImportResolver?
}

///|
#alias(new, pending_deprecated="Use `ParseOptions(...)` instead")
pub fn ParseOptions::ParseOptions() -> ParseOptions {
  { import_resolver: None, }
}

///|
pub fn ParseOptions::with_import_resolver(
  self : ParseOptions,
  import_resolver : @ir.ImportResolver?,
) -> ParseOptions {
  ignore(self)
  { import_resolver, }
}

///|
#derive(Eq, Debug)
pub(all) suberror CompileError {
  ParseError(String)
  IOError(String)
  IrError(String)
  GraphError(String)
  ConfigError(String)
}

///|
pub struct CompileResult {
  ir_map : @ir.Map
  graph_input : @graph.GraphInput
  source_config : @diagram.Config?
}

///|
pub fn CompileResult::ir_map(self : CompileResult) -> @ir.Map {
  self.ir_map
}

///|
pub fn CompileResult::graph_input(self : CompileResult) -> @graph.GraphInput {
  self.graph_input
}

///|
pub fn CompileResult::source_config(self : CompileResult) -> @diagram.Config? {
  self.source_config
}

///|
pub fn parse(source : String) -> (@ast.Map, @parser.ParseErrors) {
  @parser.parse(source)
}

///|
#warnings("-result_error_return")
pub fn compile_ir(
  source : String,
  options~ : ParseOptions = ParseOptions::new(),
) -> Result[@ir.Map, CompileError] {
  Ok(compile_ir_with_imports(source, import_resolver=options.import_resolver)) catch {
    err => Err(err)
  }
}

///|
pub fn compile_ir_with_imports(
  source : String,
  import_resolver~ : @ir.ImportResolver? = None,
) -> @ir.Map raise CompileError {
  let (ast, errors) = parse(source)
  if !errors.is_empty() {
    raise ParseError("Parse errors: \{errors}")
  }
  let resolver = import_resolver.unwrap_or(
    @ir.ImportResolver::new(fn(_) { None }),
  )
  @ir.compile_with_imports(ast, resolver) catch {
    e => raise IrError(e.to_string())
  }
}

///|
#warnings("-result_error_return")
pub fn compile_graph(
  name : String,
  source : String,
  options~ : ParseOptions = ParseOptions::new(),
) -> Result[CompileResult, CompileError] {
  Ok(
    compile_graph_with_imports(
      name,
      source,
      import_resolver=options.import_resolver,
    ),
  ) catch {
    err => Err(err)
  }
}

///|
pub fn compile_graph_with_imports(
  name : String,
  source : String,
  import_resolver~ : @ir.ImportResolver? = None,
) -> CompileResult raise CompileError {
  let ir_map = compile_ir_with_imports(source, import_resolver~)
  let source_config = extract_source_config(ir_map)
  let base_graph_input = @exporter.to_graph(name, ir_map) catch {
    e => raise GraphError(e.to_string())
  }
  let graph_input = @graph.GraphInput::from_parts(
    base_graph_input.name,
    base_graph_input.root,
    base_graph_input.objects,
    base_graph_input.edges,
    base_graph_input.sequence_fragments,
    base_graph_input.activation_boxes,
    base_graph_input.sequence_notes,
    base_graph_input.sequence_fragments_layout,
    base_graph_input.layers,
    base_graph_input.scenarios,
    base_graph_input.steps,
    base_graph_input.legend,
    is_folder_only=base_graph_input.is_folder_only,
    data=graph_data_from_source_config(source_config),
  )
  { ir_map, graph_input, source_config, }
}
