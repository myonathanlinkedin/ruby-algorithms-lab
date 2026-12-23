require 'matrix'

# Immutable representation of an undirected simple graph.
class Graph
  attr_reader :num_nodes, :edges, :adjacency_list

  # edges: array of two‑element arrays [u, v] with 0‑based node indices.
  def initialize(num_nodes, edges)
    raise ArgumentError, 'num_nodes must be non‑negative integer' unless num_nodes.is_a?(Integer) && num_nodes >= 0
    @num_nodes = num_nodes
    @edges = edges.map do |e|
      raise ArgumentError, 'each edge must be an array of two integers' unless e.is_a?(Array) && e.size == 2
      u, v = e
      raise ArgumentError, 'node indices must be integers' unless u.is_a?(Integer) && v.is_a?(Integer)
      raise ArgumentError, 'node indices out of range' unless (0...num_nodes).cover?(u) && (0...num_nodes).cover?(v)
      raise ArgumentError, 'self‑loops are not allowed' if u == v
      [u, v]
    end
    build_adjacency_list
    freeze
  end

  # Returns an array of neighbor indices for the given node.
  def neighbors(node)
    raise ArgumentError, 'node index out of range' unless (0...@num_nodes).cover?(node)
    @adjacency_list[node]
  end

  # Returns the degree (number of incident edges) of the node.
  def degree(node)
    neighbors(node).size
  end

  private

  def build_adjacency_list
    @adjacency_list = Array.new(@num_nodes) { [] }
    @edges.each do |u, v|
      @adjacency_list[u] << v
      @adjacency_list[v] << u
    end
    @adjacency_list.each(&:freeze)
    @adjacency_list.freeze
  end
end

# Immutable container for a graph signal (scalar value per node).
class Signal
  attr_reader :graph, :values

  # values: hash mapping node index => numeric value (Float or Integer)
  def initialize(graph, values)
    raise ArgumentError, 'graph must be a Graph' unless graph.is_a?(Graph)
    @graph = graph
    @values = Array.new(@graph.num_nodes, 0.0)
    values.each do |node, val|
      raise ArgumentError, 'node index out of range' unless (0...@graph.num_nodes).cover?(node)
      raise ArgumentError, 'value must be numeric' unless val.is_a?(Numeric)
      @values[node] = val.to_f
    end
    freeze
  end

  # Returns the value at the given node.
  def [](node)
    raise ArgumentError, 'node index out of range' unless (0...@graph.num_nodes).cover?(node)
    @values[node]
  end

  # Returns a new Signal with the supplied array of values.
  def with_values(new_vals)
    raise ArgumentError, 'array length mismatch' unless new_vals.size == @graph.num_nodes
    Signal.new(@graph, new_vals.each_with_index.map { |v, i| [i, v] }.to_h)
  end

  # Returns a copy of the internal values as a plain Ruby array.
  def to_a
    @values.dup
  end
end
