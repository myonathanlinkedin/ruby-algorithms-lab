class CountMinSketch
  PRIME = 1_000_000_007

  attr_reader :width, :depth, :total

  def initialize(width: 1000, depth: 5, seed: 0)
    @width = width
    @depth = depth
    @total = 0
    @table = Array.new(depth) { Array.new(width, 0) }
    @hash_params = Array.new(depth) do
      a = rand(1..PRIME - 1)
      b = rand(0..PRIME - 1)
      [a, b]
    end
    srand(seed)
  end

  def update(item, count = 1)
    @total += count
    h = item.hash
    @depth.times do |i|
      a, b = @hash_params[i]
      idx = ((a * (h & 0xffffffff) + b) % PRIME) % @width
      @table[i][idx] += count
    end
    self
  end

  def estimate(item)
    h = item.hash
    min = Float::INFINITY
    @depth.times do |i|
      a, b = @hash_params[i]
      idx = ((a * (h & 0xffffffff) + b) % PRIME) % @width
      val = @table[i][idx]
      min = val if val < min
    end
    min
  end
end

class FilterSketch
  attr_reader :heavy_capacity, :heavy, :sketch, :total

  def initialize(heavy_capacity: 100, sketch_width: 2000, sketch_depth: 5, seed: 0)
    @heavy_capacity = heavy_capacity
    @heavy = {}                # exact counts for heavy items
    @sketch = CountMinSketch.new(width: sketch_width, depth: sketch_depth, seed: seed)
    @total = 0
  end

  # Insert `count` occurrences of `item`
  def update(item, count = 1)
    @total += count
    if @heavy.key?(item)
      @heavy[item] += count
    elsif @heavy.size < @heavy_capacity
      @heavy[item] = count
    else
      @sketch.update(item, count)
    end
    self
  end

  # Estimate frequency of `item`
  def estimate(item)
    return @heavy[item] if @heavy.key?(item)
    @sketch.estimate(item)
  end

  # Estimate Shannon entropy (base 2). If `universe` is supplied, it enumerates all items.
  # Otherwise, it uses only heavy items and treats the remaining mass as a single uniform bucket.
  def estimate_entropy(universe = nil)
    n = @total.to_f
    return 0.0 if n.zero?

    entropy = 0.0
    # Heavy items contribution (exact)
    @heavy.each_value do |cnt|
      p = cnt / n
      entropy -= p * Math.log2(p)
    end

    if universe
      # Enumerate all items, using sketch estimates for non‑heavy ones
      universe.each do |item|
        next if @heavy.key?(item)
        cnt = @sketch.estimate(item)
        next if cnt.zero?
        p = cnt / n
        entropy -= p * Math.log2(p)
      end
    else
      # Approximate remaining mass as a uniform bucket
      heavy_mass = @heavy.values.sum
      remaining = n - heavy_mass
      if remaining.positive?
        p = remaining / n
        entropy -= p * Math.log2(p)
      end
    end
    entropy
  end
end
