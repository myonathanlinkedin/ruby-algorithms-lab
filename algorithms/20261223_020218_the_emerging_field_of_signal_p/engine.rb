require_relative 'types'

# Core algorithms for graph signal processing.
class GraphSignalProcessor
  attr_reader :graph

  def initialize(graph)
    raise ArgumentError, 'graph must be a Graph' unless graph.is_a?(Graph)
    @graph = graph
  end

  # Returns the combinatorial Laplacian matrix L = D - A.
  # L is a dense Matrix of size n×n where n = number of nodes.
  def laplacian_matrix
    n = @graph.num_nodes
    l = Array.new(n) { Array.new(n, 0.0) }
    (0...n).each do |i|
      deg = @graph.degree(i)
      l[i][i] = deg.to_f
      @graph.neighbors(i).each do |j|
        l[i][j] -= 1.0
      end
    end
    Matrix.rows(l)
  end

  # Diffusion‑style low‑pass filter.
  #
  # alpha ∈ [0,1] controls the amount of neighbour averaging.
  # iterations ≥ 1 repeats the diffusion step.
  #
  # Returns a new Signal instance; the original signal is left untouched.
  def smooth(signal, alpha: 0.5, iterations: 1)
    validate_signal(signal)
    raise ArgumentError, 'alpha must be between 0 and 1' unless alpha.is_a?(Numeric) && alpha >= 0 && alpha <= 1
    raise ArgumentError, 'iterations must be positive integer' unless iterations.is_a?(Integer) && iterations > 0

    current = signal.to_a
    n = @graph.num_nodes

    iterations.times do
      next_vals = Array.new(n, 0.0)
      (0...n).each do |i|
        deg = @graph.degree(i)
        if deg.zero?
          # Isolated node: keep its own value unchanged.
          neighbor_avg = 0.0
        else
          neighbor_sum = @graph.neighbors(i).sum { |j| current[j] }
          neighbor_avg = neighbor_sum / deg
        end
        next_vals[i] = (1.0 - alpha) * current[i] + alpha * neighbor_avg
      end
      current = next_vals
    end

    signal.with_values(current)
  end

  # High‑pass filter defined as the residual after low‑pass smoothing.
  # Returns a new Signal where each value = original - smoothed.
  def high_pass(original_signal, alpha: 0.5, iterations: 1)
    smoothed = smooth(original_signal, alpha: alpha, iterations: iterations)
    residual_vals = original_signal.to_a.each_with_index.map { |v, i| v - smoothed[i] }
    original_signal.with_values(residual_vals)
  end

  private

  def validate_signal(signal)
    raise ArgumentError, 'signal must be a Signal' unless signal.is_a?(Signal)
    raise ArgumentError, 'signal graph mismatch' unless signal.graph.equal?(@graph)
  end
end
