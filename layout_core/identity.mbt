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
/// A canonical absolute object identity owned by the layout core.
#derive(Eq, Compare, Hash, Debug)
struct ObjectId {
  value : String
}

///|
/// Create an object identity from a canonical layout-core graph key.
#alias(new, pending_deprecated="Use `ObjectId(...)` instead")
pub fn ObjectId::ObjectId(value : String) -> ObjectId {
  { value, }
}

///|
/// Return the canonical absolute source-syntax key.
pub fn ObjectId::value(self : ObjectId) -> String {
  self.value
}
