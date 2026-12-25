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
/// Layout results represented as an immutable patch.
///
/// Layout engines compute geometry from an immutable graph and return a patch.
/// The patch can then be applied to the graph to produce a new graph.

///|
#derive(Debug)
pub struct FragmentOperandLayout {
  condition : String?
  separator_y : Double
}

///|
#alias(new, pending_deprecated="Use `FragmentOperandLayout(...)` instead")
pub fn FragmentOperandLayout::FragmentOperandLayout(
  condition : String?,
  separator_y : Double,
) -> FragmentOperandLayout {
  { condition, separator_y, }
}

///|
#derive(Debug)
pub struct SequenceFragmentLayout {
  fragment_type : String
  condition : String?
  bbox : Box?
  start_index : Int32
  end_index : Int32
  operands : Array[FragmentOperandLayout]
}

///|
#alias(new, pending_deprecated="Use `SequenceFragmentLayout(...)` instead")
pub fn SequenceFragmentLayout::SequenceFragmentLayout(
  fragment_type : String,
  condition : String?,
  bbox : Box?,
  start_index : Int32,
  end_index : Int32,
  operands : Array[FragmentOperandLayout],
) -> SequenceFragmentLayout {
  { fragment_type, condition, bbox, start_index, end_index, operands, }
}

///|
#derive(Debug)
pub struct LayoutPatch {
  nodes : Map[String, Box]
  node_labels : Map[String, Box]
  edges : Map[Int32, Array[Point]]
  edge_bend_points : Map[Int32, Array[Point]]
  edge_curves : Map[Int32, Bool]
  edge_labels : Map[Int32, Box]
  activation_boxes : Array[(String, Box)]
  sequence_notes : Array[(String, String, Box)]
  sequence_fragments : Array[SequenceFragmentLayout]
}

///|
#alias(new, pending_deprecated="Use `LayoutPatch(...)` instead")
pub fn LayoutPatch::LayoutPatch() -> LayoutPatch {
  {
    nodes: Map([]),
    node_labels: Map([]),
    edges: Map([]),
    edge_bend_points: Map([]),
    edge_curves: Map([]),
    edge_labels: Map([]),
    activation_boxes: [],
    sequence_notes: [],
    sequence_fragments: [],
  }
}
