# Core algorithms for graph signal processing

require_relative 'types'

module GraphSignalProcessing
  module_function

  # Compute the combinatorial Laplacian L = D - A
  def laplacian_matrix(graph)
    n = graph.num_vertices
    deg = graph.degree_vector
    l = Array.new(n) { Array.new(n, 0.0) }
    n.times do |i|
      n.times do |j|
        if i == j
          l[i][j] = deg[i] - graph.adjacency[i][j]
        else
          l[i][j] = -graph.adjacency[i][j]
        end
      end
    end
    l
  end

  # Compute the symmetric normalized adjacency:  D^{-1/2} * A * D^{-1/2}
  def normalized_adjacency(graph)
    n = graph.num_vertices
    deg = graph.degree_vector
    inv_sqrt_deg = deg.map { |d| d.zero? ? 0.0 : 1.0 / Math.sqrt(d) }
    a = graph.adjacency
    n.times.map do |i|
      n.times.map do |j|
        a[i][j] * inv_sqrt_deg[i] * inv_sqrt_deg[j]
      end
    end
  end

  # Perform a single diffusion step: y = (I - alpha * L) * x
  # alpha must be in (0, 1] for stability on combinatorial Laplacian
  def diffusion_step(graph, signal, alpha = 0.5)
    raise ArgumentError, 'alpha must be > 0 and <= 1' unless alpha.is_a?(Numeric) && alpha > 0 && alpha <= 1
    l = laplacian_matrix(graph)
    i_minus_alpha_l = matrix_add(identity_matrix(graph.num_vertices), matrix_scalar_mul(l, -alpha))
    matrix_vector_mul(i_minus_alpha_l, signal.values)
  end

  # Apply k diffusion steps iteratively
  def diffusion_filter(graph, signal, alpha = 0.5, steps = 1)
    raise ArgumentError, 'steps must be a non‑negative integer' unless steps.is_a?(Integer) && steps >= 0
    result = signal.values.dup
    steps.times do
      result = diffusion_step(graph, Signal.new(result), alpha)
    end
    result
  end

  # Utility: identity matrix of size n
  def identity_matrix(n)
    Array.new(n) { |i| Array.new(n) { |j| i == j ? 1.0 : 0.0 } }
  end

  # Utility: matrix addition (A + B)
  def matrix_add(a, b)
    n = a.size
    raise ArgumentError, 'matrices must be square and same size' unless n == b.size && a.all? { |row| row.size == n } && b.all? { |row| row.size == n }
    n.times.map { |i| n.times.map { |j| a[i][j] + b[i][j] } }
  end

  # Utility: scalar multiplication of matrix
  def matrix_scalar_mul(m, scalar)
    m.map { |row| row.map { |v| v * scalar } }
  end

  # Utility: matrix‑vector multiplication
  def matrix_vector_mul(m, v)
    n = m.size
    raise ArgumentError, 'dimension mismatch' unless v.size == n
    n.times.map { |i| m[i].each_with_index.reduce(0.0) { |sum, (val, j)| sum + val * v[j] } }
  end
end
