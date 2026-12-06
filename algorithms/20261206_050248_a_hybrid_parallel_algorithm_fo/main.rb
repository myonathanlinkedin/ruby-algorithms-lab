require_relative 'types'
require_relative 'engine'
require 'minitest/autorun'

class TestSparseMatrix < Minitest::Test
  def test_identity_multiplication
    n = 5
    triplets = (0...n).flat_map { |i| [[i, i, 1.0]] }
    mat = SparseMatrix.from_triplets(n, n, triplets)
    vec = Vector.new([1, 2, 3, 4, 5])
    result = mat.multiply_vector(vec)
    assert_equal vec.to_a, result
  end

  def test_zero_matrix
    n = 4
    triplets = []
    mat = SparseMatrix.from_triplets(n, n, triplets)
    vec = Vector.new([1, 2, 3, 4])
    result = mat.multiply_vector(vec)
    assert_equal [0.0, 0.0, 0.0, 0.0], result
  end
end

class TestVector < Minitest::Test
  def test_dot_product
    v1 = Vector.new([1, 2, 3])
    v2 = Vector.new([4, 5, 6])
    assert_in_delta 32.0, v1.dot(v2), 1e-12
  end

  def test_parallel_dot_product_consistency
    v1 = Vector.new(Array.new(1000) { rand })
    v2 = Vector.new(Array.new(1000) { rand })
    dot1 = v1.dot(v2)
    dot2 = v1.dot(v2)
    assert_in_delta dot1, dot2, 1e-12
  end
end

class TestConjugateGradientSolver < Minitest::Test
  def setup
    @n = 5
    # SPD matrix: A = I + 0.1*J where J is all-ones matrix
    triplets = []
    @n.times do |i|
      @n.times do |j|
        val = (i == j ? 1.0 : 0.0) + 0.1
        triplets << [i, j, val]
      end
    end
    @mat = SparseMatrix.from_triplets(@n, @n, triplets)
    @solver = ConjugateGradientSolver.new(@mat, 1e-10, 1000)
  end

  def test_identity_solution
    b = Vector.new([1, 2, 3, 4, 5])
    x = @solver.solve(b)
    assert_in_delta 1.0, x[0], 1e-8
    assert_in_delta 2.0, x[1], 1e-8
    assert_in_delta 3.0, x[2], 1e-8
    assert_in_delta 4.0, x[3], 1e-8
    assert_in_delta 5.0, x[4], 1e-8
  end

  def test_random_spd_matrix
    n = 10
    rand = Random.new(42)
    m_triplets = []
    n.times do |i|
      n.times do |j|
        val = rand.rand
        m_triplets << [i, j, val]
      end
    end
    m = SparseMatrix.from_triplets(n, n, m_triplets)
    # Compute A = M^T * M + 0.01*I
    a_triplets = []
    n.times do |i|
      n.times do |j|
        sum = 0.0
        n.times do |k|
          sum += m_triplets.find { |r, c, v| r == k && c == i }&.last.to_f || 0.0
          sum += m_triplets.find { |r, c, v| r == k && c == j }&.last.to_f || 0.0
        end
        val = sum + 0.01
        a_triplets << [i, j, val]
      end
    end
    a = SparseMatrix.from_triplets(n, n, a_triplets)
    solver = ConjugateGradientSolver.new(a, 1e-8, 2000)
    b = Vector.new(Array.new(n) { rand.rand })
    x = solver.solve(b)
    # Verify residual
    res = b - Vector.new(a.multiply_vector(x))
    assert_in_delta 0.0, res.sqrt, 1e-6
  end

  def test_zero_matrix_convergence
    n = 3
    mat = SparseMatrix.from_triplets(n, n, [])
    solver = ConjugateGradientSolver.new(mat, 1e-8, 10)
    b = Vector.new([1, 2, 3])
    x = solver.solve(b)
    assert_in_delta 0.0, x[0], 1e-12
    assert_in_delta 0.0, x[1], 1e-12
    assert_in_delta 0.0, x[2], 1e-12
  end
end

# Demo execution
if __FILE__ == $0
  n = 5
  triplets = []
  n.times do |i|
    n.times do |j|
      val = (i == j ? 4.0 : 1.0)
      triplets << [i, j, val]
    end
  end
  mat = SparseMatrix.from_triplets(n, n, triplets)
  solver = ConjugateGradientSolver.new(mat, 1e-10, 1000)
  b = Vector.new([1, 2, 3, 4, 5])
  x = solver.solve(b)
  puts 'Solution vector:'
  x.to_a.each { |v| puts v }
end
