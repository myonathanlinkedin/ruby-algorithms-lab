class ConjugateGradientSolver
  def initialize(matrix, tolerance = 1e-8, max_iter = nil)
    @matrix = matrix
    @tolerance = tolerance
    @max_iter = max_iter || matrix.n_rows * 10
  end

  def solve(b, x0 = nil)
    n = @matrix.n_rows
    raise ArgumentError, 'Dimension mismatch' unless b.size == n
    x = x0 ? x0 : Vector.new(Array.new(n, 0.0))
    r = b - Vector.new(@matrix.multiply_vector(x))
    p = r
    rsold = r.dot(r)
    return x if Math.sqrt(rsold) < @tolerance
    @max_iter.times do
      Ap = Vector.new(@matrix.multiply_vector(p))
      alpha = rsold / p.dot(Ap)
      x = x + p * alpha
      r = r - Ap * alpha
      rsnew = r.dot(r)
      break if Math.sqrt(rsnew) < @tolerance
      p = r + p * (rsnew / rsold)
      rsold = rsnew
    end
    x
  end
end
