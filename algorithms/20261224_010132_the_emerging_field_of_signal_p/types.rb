# Domain models for graph signal processing

class Graph
  attr_reader :num_vertices, :edges, :adjacency

  # edges: array of [u, v, weight] where u and v are integer vertex indices (0‑based)
  def initialize(num_vertices, edges = [])
    @num_vertices = num_vertices
    @edges = edges.map { |e| validate_edge(e) }
    @adjacency = Array.new(num_vertices) { Array.new(num_vertices, 0.0) }
    build_adjacency
  end

  # Returns the degree of each vertex as an array
  def degree_vector
    @adjacency.map { |row| row.reduce(0.0, :+) }
  end

  private

  def validate_edge(edge)
    raise ArgumentError, 'edge must be an array of three elements' unless edge.is_a?(Array) && edge.size == 3
    u, v, w = edge
    raise ArgumentError, 'vertex indices must be integers' unless u.is_a?(Integer) && v.is_a?(Integer)
    raise ArgumentError, 'weight must be numeric' unless w.is_a?(Numeric)
    raise ArgumentError, 'vertex indices out of range' if u < 0 || v < 0 || u >= @num_vertices || v >= @num_vertices
    [u, v, w.to_f]
  end

  def build_adjacency
    @edges.each do |u, v, w|
      @adjacency[u][v] += w
      @adjacency[v][u] += w # undirected graph
    end
  end
end

class Signal
  # signal_values: array of numeric values, length must equal graph.num_vertices
  attr_reader :values

  def initialize(values)
    raise ArgumentError, 'signal must be an array' unless values.is_a?(Array)
    raise ArgumentError, 'signal entries must be numeric' unless values.all? { |x| x.is_a?(Numeric) }
    @values = values.map(&:to_f)
  end
end
