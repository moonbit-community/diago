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
/// Railway engine implementation for diagram layout.
/// This engine uses a railway-inspired layout algorithm.

///|
#derive(Debug)
pub struct RailwayEngine {
  _marker : Unit
}

///|
#alias(new, pending_deprecated="Use `RailwayEngine(...)` instead")
pub fn RailwayEngine::RailwayEngine() -> RailwayEngine {
  { _marker: (), }
}

///|
pub impl @engine_api.LayoutEngine for RailwayEngine with fn layout(
  _self,
  graph,
  config,
  direction,
) -> @graph.LayoutPatch raise @engine_api.LayoutError {
  layout_graph(graph, config, direction)
}

///|
pub impl @engine_api.LayoutEngine for RailwayEngine with fn engine_name(_self) -> String {
  "railway"
}

///|
pub impl @engine_api.LayoutEngine for RailwayEngine with fn features(_self) -> Array[
  @engine_api.LayoutFeature,
] {
  [ContainerDimensions, DescendantEdges]
}
