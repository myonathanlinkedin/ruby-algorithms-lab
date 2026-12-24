require_relative 'core'
require 'test/unit'

# Test suite for MatryoshkaVectorStore.
class TestMatryoshkaVectorStore < Test::Unit::TestCase
  def setup
    @store = MatryoshkaVectorStore.new
  end

  def test_add_and_get_vector
    vec = [1, 2, 3]
    @store.add_vector(:a, vec)
    result = @store.get_vector(:a)
    assert_equal(vec, result)
    assert(result.frozen?, 'stored vector should be frozen')
  end

  def test_duplicate_id
    @store.add_vector('id', [0])
    assert_raises(ArgumentError) { @store.add_vector('id', [1]) }
  end

  def test_invalid_components
    assert_raises(ArgumentError) { @store.add_vector(:bad, 'not an array') }
    assert_raises(ArgumentError) { @store.add_vector(:bad, [1, 'x']) }
  end

  def test_get_subvector
    @store.add_vector(42, [10, 20, 30, 40])
    sub = @store.get_subvector(42, 2)
    assert_equal([10, 20], sub)
    assert(sub.frozen?, 'subvector should be frozen')
    assert_raises(ArgumentError) { @store.get_subvector(42, 0) }
    assert_raises(ArgumentError) { @store.get_subvector(42, 5) }
  end

  def test_vectors_of_min_dimension
    @store.add_vector(:v1, [1])
    @store.add_vector(:v2, [2, 3])
    @store.add_vector(:v3, [4, 5, 6])
    dim1 = @store.vectors_of_min_dimension(1).map { |v| v }
    dim2 = @store.vectors_of_min_dimension(2).map { |v| v }
    dim3 = @store.vectors_of_min_dimension(3).map { |v| v }

    assert_equal(3, dim1.size)
    assert_equal(2, dim2.size)
    assert_equal(1, dim3.size)

    # Ensure correct vectors are present
    assert(dim2.any? { |v| v == [2, 3] })
    assert(dim2.any? { |v| v == [4, 5, 6] })
    assert(dim3.first == [4, 5, 6])
  end

  def test_size_and_clear
    assert_equal(0, @store.size)
    @store.add_vector(:x, [0, 0])
    assert_equal(1, @store.size)
    @store.clear
    assert_equal(0, @store.size)
    assert_raises(KeyError) { @store.get_vector(:x) }
  end

  def test_error_on_unknown_id
    assert_raises(KeyError) { @store.get_vector(:missing) }
    assert_raises(KeyError) { @store.get_subvector(:missing, 1) }
  end

  def test_invalid_dimension_query
    @store.add_vector(:v, [1, 2])
    assert_raises(ArgumentError) { @store.vectors_of_min_dimension(0) }
    assert_raises(ArgumentError) { @store.vectors_of_min_dimension(-1) }
  end
end

# Simple benchmark demonstrating O(1) add and retrieval.
if __FILE__ == $PROGRAM_NAME
  require 'benchmark'

  store = MatryoshkaVectorStore.new
  n = 100_000
  puts "Benchmark: inserting #{n} vectors of dimension 5"
  Benchmark.bm(12) do |x|
    x.report('add') do
      n.times do |i|
        store.add_vector(i, [i, i + 1, i + 2, i + 3, i + 4])
      end
    end
    x.report('get') do
      n.times { |i| store.get_vector(i) }
    end
    x.report('subvector dim 3') do
      n.times { |i| store.get_subvector(i, 3) }
    end
    x.report('dim query >=4') do
      store.vectors_of_min_dimension(4)
    end
  end
end
