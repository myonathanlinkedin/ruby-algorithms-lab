# Domain models for graph based CSPs (e.g., Max‑Cut)

class Graph
  attr_reader :size, :weights

  # weights is a symmetric n×n matrix of non‑negative Floats.
  # Diagonal entries are ignored (treated as zero).
  def initialize(size, weights = nil)
    @size = size
    @weights = Array.new(size) { Array.new(size, 0.0) }
    if weights
      raise ArgumentError, 'weights must be square' unless weights.size == size && weights.all? { |row| row.size == size }
      (0...size).each do |i|
        (0...size).each do |j|
          @weights[i][j] = weights[i][j].to_f
        end
      end
    end
  end

  # Convenience constructor from edge list: edges = [[i, j, w], ...]
  def self.from_edges(size, edges)
    g = new(size)
    edges.each do |i, j, w|
      raise ArgumentError, 'vertex index out of range' unless i.between?(0, size - 1) && j.between?(0, size - 1)
      g.weights[i][j] = w.to_f
      g.weights[j][i] = w.to_f
    end
    g
  end
end
