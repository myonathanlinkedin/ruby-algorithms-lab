require_relative 'core'
require 'test/unit'

class TestDoubleLSHBloomFilter < Test::Unit::TestCase
  include DoubleLSHBloom

  def setup
    @dimension = 10
    @lsh_bits = 16
    @bloom_size = 1024
    @bloom_hashes = 4
    @filter = DoubleLSHBloomFilter.new(
      dimension: @dimension,
      lsh_bits: @lsh_bits,
      bloom_size: @bloom_size,
      bloom_hashes: @bloom_hashes,
      rng: Random.new(42)
    )
    @rng = Random.new(123)
  end

  # Helper to generate random vectors
  def random_vector
    Array.new(@dimension) { @rng.rand(-5.0..5.0) }
  end

  def test_basic_insert_and_query
    vec = random_vector
    assert_false(@filter.include?(vec), 'Vector should be absent before insertion')
    @filter.add(vec)
    assert_true(@filter.include?(vec), 'Vector should be present after insertion')
  end

  def test_nearby_vectors
    base = random_vector
    @filter.add(base)
    # Perturb each component slightly
    similar = base.map { |x| x + @rng.rand(-0.01..0.01) }
    assert_true(@filter.include?(similar), 'Near‑identical vector should be considered present')
  end

  def test_distant_vectors
    base = random_vector
    @filter.add(base)
    distant = Array.new(@dimension) { @rng.rand(100.0..200.0) }
    assert_false(@filter.include?(distant), 'Distant vector should be considered absent')
  end

  def test_false_positive_rate_estimate
    # Populate filter with many random vectors
    500.times { @filter.add(random_vector) }
    false_positives = 0
    trials = 200
    trials.times do
      vec = random_vector
      false_positives += 1 unless @filter.include?(vec)
    end
    rate = false_positives.to_f / trials
    # Expect rate to be reasonable (< 0.2) for chosen parameters
    assert_operator(rate, :<, 0.2, "Observed false‑positive rate #{rate} exceeds expectation")
  end

  def test_edge_cases
    # Zero vector
    zero = Array.new(@dimension, 0.0)
    @filter.add(zero)
    assert_true(@filter.include?(zero), 'Zero vector should be handled correctly')

    # Single‑dimension extreme values
    filter1d = DoubleLSHBloomFilter.new(
      dimension: 1,
      lsh_bits: 8,
      bloom_size: 256,
      bloom_hashes: 3,
      rng: Random.new(7)
    )
    vec = [1e9]
    filter1d.add(vec)
    assert_true(filter1d.include?(vec), 'Extreme single‑dimensional value should be present')
  end
end

# Demonstration entry point (executed when file run directly)
if __FILE__ == $0
  puts 'Running Double LSH Bloom filter demo...'
  demo_filter = DoubleLSHBloomFilter.new(
    dimension: 5,
    lsh_bits: 12,
    bloom_size: 512,
    bloom_hashes: 5,
    rng: Random.new(99)
  )
  normal = [0.1, -0.2, 0.3, -0.4, 0.5]
  anomaly = [10.0, 10.0, -10.0, 5.0, -5.0]

  100.times { demo_filter.add(Array.new(5) { rand(-1.0..1.0) }) }

  puts "Normal vector detected as anomaly? #{!demo_filter.include?(normal)}"
  puts "Anomalous vector detected as anomaly? #{!demo_filter.include?(anomaly)}"
end
