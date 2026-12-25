# frozen_string_literal: true

require 'minitest/autorun'
require_relative 'core'

# Unit‑test suite for Cache and SideChannelAnalyzer.
class TestCache < Minitest::Test
  def test_basic_hit_and_miss
    cache = Cache.new(num_sets: 4, associativity: 1)
    miss, latency_miss = cache.access(0x1000)
    assert_equal false, miss
    assert_equal 10, latency_miss

    hit, latency_hit = cache.access(0x1000)
    assert_equal true, hit
    assert_equal 1, latency_hit
  end

  def test_lru_eviction_single_set
    cache = Cache.new(num_sets: 1, associativity: 2, block_size: 64)
    a1 = 0x0000   # set 0, tag 0
    a2 = 0x0040   # same set, next block, tag 0
    a3 = 0x0080   # same set, next block, tag 0 (causes eviction)

    cache.access(a1) # miss
    cache.access(a2) # miss
    # At this point, a1 is LRU, a2 is MRU.
    cache.access(a3) # miss, evicts a1
    hit, _ = cache.access(a1)
    assert_equal false, hit, 'a1 should have been evicted'
    hit2, _ = cache.access(a2)
    assert_equal true, hit2, 'a2 should still be present'
  end

  def test_associativity_two_sets
    cache = Cache.new(num_sets: 2, associativity: 2, block_size: 64)
    # Addresses mapping to set 0
    a0 = 0x0000
    a1 = 0x0080
    # Addresses mapping to set 1
    b0 = 0x0040
    b1 = 0x00C0

    [a0, a1, b0, b1].each { |addr| cache.access(addr) } # all misses
    # All should now be hits
    [a0, a1, b0, b1].each do |addr|
      hit, _ = cache.access(addr)
      assert_equal true, hit, "Address #{addr} should be a hit"
    end
  end

  def test_flush
    cache = Cache.new(num_sets: 2, associativity: 1)
    cache.access(0x1000)
    cache.flush!
    hit, _ = cache.access(0x1000)
    assert_equal false, hit, 'After flush, address must miss'
  end
end

class TestSideChannelAnalyzer < Minitest::Test
  def setup
    @cache = Cache.new(num_sets: 4, associativity: 2, hit_latency: 1, miss_latency: 10)
  end

  def test_simulation_produces_correct_latencies
    seq = [0x0000, 0x0000, 0x0040, 0x0000] # miss, hit, miss (different set), hit
    latencies = SideChannelAnalyzer.simulate(seq, @cache)
    expected = [10, 1, 10, 1]
    assert_equal expected, latencies
  end

  def test_high_variance_detection
    low_variance = [1, 1, 1, 1]
    high_variance = [1, 10, 1, 10]

    refute SideChannelAnalyzer.high_variance?(low_variance), 'Should be low variance'
    assert SideChannelAnalyzer.high_variance?(high_variance), 'Should be high variance'
  end

  def test_variance_threshold_custom
    lat = [1, 2, 3, 4]
    # variance = 1.25, below default threshold 4
    refute SideChannelAnalyzer.high_variance?(lat)
    # raise threshold to 1.0, now should be true
    assert SideChannelAnalyzer.high_variance?(lat, threshold: 1.0)
  end
end

# Demonstration entry point (executed when file is run directly)
if __FILE__ == $PROGRAM_NAME
  puts 'Running simple side‑channel demonstration...'
  demo_cache = Cache.new(num_sets: 8, associativity: 4)
  secret_bit = 1 # pretend secret influences address pattern
  accesses = []

  100.times do
    base = secret_bit == 1 ? 0x1000 : 0x2000
    accesses << base + rand(0..0xFF)
  end

  timings = SideChannelAnalyzer.simulate(accesses, demo_cache)
  puts "Average latency: #{timings.sum / timings.size.to_f}"
  puts "High variance detected? #{SideChannelAnalyzer.high_variance?(timings)}"
end
