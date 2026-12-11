require 'minitest/autorun'
require_relative 'core'

class TestGraph < Minitest::Test
  def setup
    @g = Graph.new(4)
    @g.add_edge(0, 1, 1)
    @g.add_edge(1, 2, 2)
    @g.add_edge(2, 3, 3)
    @g.add_edge(0, 3, 10)
  end

  def test_apsp_correctness
    dist = @g.apsp
    assert_in_delta 0, dist[0][0], 1e-6
    assert_in_delta 1, dist[0][1], 1e-6
    assert_in_delta 3, dist[0][2], 1e-6
    assert_in_delta 6, dist[0][3], 1e-6
    assert_in_delta 6, dist[3][0], 1e-6
  end

  def test_dp_noise_added
    dp = DPAPSP.new(@g, 1.0)
    noisy = dp.compute
    dist = @g.apsp
    diff = 0
    @g.n.times do |i|
      @g.n.times do |j|
        diff += (noisy[i][j] - dist[i][j]).abs
      end
    end
    assert diff > 0, 'Noise should alter distances'
  end

  def test_noise_scale
    dp = DPAPSP.new(@g, 0.5)
    assert_in_delta dp.sensitivity / 0.5, dp.noise_scale, 1e-6
  end

  def test_sensitivity
    dp = DPAPSP.new(@g, 1.0)
    assert_equal 10, dp.sensitivity
  end
end

# Demonstration
if __FILE__ == $0
  g = Graph.new(5)
  g.add_edge(0, 1, 2)
  g.add_edge(1, 2, 3)
  g.add_edge(2, 3, 4)
  g.add_edge(3, 4, 5)
  g.add_edge(0, 4, 15)

  puts 'True APSP distances:'
  true_dist = g.apsp
  true_dist.each { |row| p row }

  dp = DPAPSP.new(g, 1.0)
  noisy_dist = dp.compute
  puts "\nNoisy APSP distances (epsilon=1.0):"
  noisy_dist.each { |row| p row }
end
