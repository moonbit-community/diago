///|
pub struct LayoutPlugin(
  (@graph.GraphInput, @engine_api.LayoutConfig, @engine_api.Direction) -> Result[
    @graph.GraphInput,
    String,
  ],
)

///|
pub fn LayoutPlugin::new(
  f : (@graph.GraphInput, @engine_api.LayoutConfig, @engine_api.Direction) -> Result[
    @graph.GraphInput,
    String,
  ],
) -> LayoutPlugin {
  LayoutPlugin(f)
}

///|
pub fn LayoutPlugin::run(
  self : LayoutPlugin,
  graph : @graph.GraphInput,
  config : @engine_api.LayoutConfig,
  direction : @engine_api.Direction,
) -> Result[@graph.GraphInput, String] {
  let LayoutPlugin(f) = self
  f(graph, config, direction)
}

///|
pub struct RoutePlugin((@graph.GraphInput) -> Result[@graph.GraphInput, String])

///|
pub fn RoutePlugin::new(
  f : (@graph.GraphInput) -> Result[@graph.GraphInput, String],
) -> RoutePlugin {
  RoutePlugin(f)
}

///|
pub fn RoutePlugin::run(
  self : RoutePlugin,
  graph : @graph.GraphInput,
) -> Result[@graph.GraphInput, String] {
  let RoutePlugin(f) = self
  f(graph)
}
