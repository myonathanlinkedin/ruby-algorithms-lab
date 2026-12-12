require 'minitest/autorun'
require_relative 'core'

class TestFilterSketch < Minitest::Test
  def setup
    @sketch = FilterSketch.new(heavy_capacity: 3, sketch_width: 500, sketch_depth: 4, seed: 42)
  end

  def test_heavy_insertion_and_capacity
    items = %w[a b c d e]
    items.each { |it| @sketch.update(it, 1) }
    assert_equal 3, @sketch.heavy.size
    assert @sketch.heavy.key?('a')
    assert @sketch.heavy.key?('b')
    assert @sketch.heavy.key?('c')
    refute @sketch.heavy.key?('d')
    refute @sketch.heavy.key?('e')
  end

  def test_frequency_estimation
    @sketch.update('x', 5)
    @sketch.update('y', 2)
    @sketch.update('z', 1)
    assert_equal 5, @sketch.estimate('x')
    assert_equal 2, @sketch.estimate('y')
    assert_equal 1, @sketch.estimate('z')
  end

  def test_entropy_estimation_small_universe
    # Build a known distribution over 5 symbols
    probs = { 'a' => 0.5, 'b' => 0.2, 'c' => 0.15, 'd' => 0.10, 'e' => 0.05 }
    total = 100_000
    probs.each do |sym, p|
      @sketch.update(sym, (p * total).to_i)
    end
    true_entropy = -probs.values.map { |p| p * Math.log2(p) }.sum
    est = @sketch.estimate_entropy(probs.keys)
    assert_in_delta true_entropy, est, 0.05 * true_entropy
  end

  def test_entropy_without_universe
    @sketch.update('heavy1', 900)
    @sketch.update('heavy2', 80)
    @sketch.update('light', 20) # will go to sketch
    est = @sketch.estimate_entropy
    # Compute expected entropy assuming remaining mass (20) is a single bucket
    n = 1000.0
    expected = - (900 / n) * Math.log2(900 / n)
    expected -= (80 / n) * Math.log2(80 / n)
    expected -= (20 / n) * Math.log2(20 / n)
    assert_in_delta expected, est, 1e-9
  end
end

if __FILE__ == $0
  # Simple demonstration
  demo = FilterSketch.new(heavy_capacity: 2, sketch_width: 300, sketch_depth: 3, seed: 123)
  data = %w[apple banana apple orange banana apple grape]
  data.each { |item| demo.update(item) }
  puts "Heavy items: #{demo.heavy}"
  puts "Estimated entropy (full universe): #{demo.estimate_entropy(data.uniq)} bits"
end
