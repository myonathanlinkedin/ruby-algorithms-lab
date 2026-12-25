# frozen_string_literal: true

# Simple set‑associative cache model with LRU replacement.
# Provides deterministic latency simulation for side‑channel analysis.
class Cache
  attr_reader :num_sets, :associativity, :block_size, :hit_latency, :miss_latency

  # Initialize a cache.
  # +num_sets+:: number of cache sets (must be > 0)
  # +associativity+:: number of lines per set (must be > 0)
  # +block_size+:: size of a cache line in bytes (default 64)
  # +hit_latency+:: simulated cycles for a hit (default 1)
  # +miss_latency+:: simulated cycles for a miss (default 10)
  def initialize(num_sets:, associativity:, block_size: 64, hit_latency: 1, miss_latency: 10)
    raise ArgumentError, 'num_sets must be positive' unless num_sets.is_a?(Integer) && num_sets > 0
    raise ArgumentError, 'associativity must be positive' unless associativity.is_a?(Integer) && associativity > 0
    raise ArgumentError, 'block_size must be positive' unless block_size.is_a?(Integer) && block_size > 0

    @num_sets = num_sets
    @associativity = associativity
    @block_size = block_size
    @hit_latency = hit_latency
    @miss_latency = miss_latency

    # Each set stores tags in LRU order: oldest at index 0, newest at -1.
    @sets = Array.new(num_sets) { [] }
  end

  # Access a memory address.
  # Returns a two‑element array: [hit?(true/false), latency].
  def access(address)
    raise ArgumentError, 'address must be non‑negative integer' unless address.is_a?(Integer) && address >= 0

    set_index = set_index_for(address)
    tag = tag_for(address)
    set = @sets[set_index]

    if (pos = set.index(tag))
      # Cache hit: move tag to most‑recent position.
      set.delete_at(pos)
      set << tag
      [true, @hit_latency]
    else
      # Cache miss: insert tag, evict LRU if needed.
      set << tag
      evict_if_necessary(set)
      [false, @miss_latency]
    end
  end

  # Flush the entire cache (remove all tags).
  def flush!
    @sets.each { |set| set.clear }
    nil
  end

  private

  # Compute set index from address.
  def set_index_for(address)
    ((address / @block_size) % @num_sets)
  end

  # Compute tag from address.
  def tag_for(address)
    address / (@block_size * @num_sets)
  end

  # Evict least‑recently used line if set exceeds associativity.
  def evict_if_necessary(set)
    set.shift while set.size > @associativity
  end
end

# Module for side‑channel timing simulation.
module SideChannelAnalyzer
  module_function

  # Simulate a sequence of memory accesses on a given cache.
  # +accesses+:: enumerable of integer addresses.
  # Returns an array of latencies (integers).
  def simulate(accesses, cache)
    raise ArgumentError, 'cache must be a Cache instance' unless cache.is_a?(Cache)

    accesses.map { |addr| _ = cache.access(addr); _[1] }
  end

  # Simple detection: returns true if variance of latencies exceeds a threshold.
  # Used only for demonstration; real attacks are more sophisticated.
  def high_variance?(latencies, threshold: 4)
    return false if latencies.empty?

    mean = latencies.sum.to_f / latencies.size
    variance = latencies.reduce(0) { |s, v| s + (v - mean)**2 } / latencies.size
    variance > threshold
  end
end
