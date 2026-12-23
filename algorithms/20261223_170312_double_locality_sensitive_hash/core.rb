# Double Locality Sensitive Hashing Bloom Filter implementation
# Pure Ruby, standard library only

module DoubleLSHBloom
  # Utility for Gaussian random numbers (Box‑Muller)
  class RandomGaussian
    def initialize(seed = nil)
      @rng = seed ? Random.new(seed) : Random.new
      @has_spare = false
      @spare = 0.0
    end

    def next(mean = 0.0, stddev = 1.0)
      if @has_spare
        @has_spare = false
        return @spare * stddev + mean
      end
      u1 = @rng.rand
      u2 = @rng.rand
      r = Math.sqrt(-2.0 * Math.log(u1))
      theta = 2.0 * Math::PI * u2
      z0 = r * Math.cos(theta)
      @spare = r * Math.sin(theta)
      @has_spare = true
      z0 * stddev + mean
    end
  end

  # Locality Sensitive Hashing using random hyperplanes
  class LSH
    attr_reader :dimension, :bits

    # dimension: dimensionality of input vectors
    # bits: number of hyperplanes (signature length)
    def initialize(dimension, bits, rng = Random.new)
      raise ArgumentError, 'dimension must be positive' if dimension <= 0
      raise ArgumentError, 'bits must be positive' if bits <= 0
      @dimension = dimension
      @bits = bits
      @hyperplanes = Array.new(bits) { Array.new(dimension) { rng.rand(-1.0..1.0) } }
    end

    # Returns integer signature (bits packed into an Integer)
    def signature(vector)
      raise ArgumentError, 'vector length mismatch' unless vector.size == @dimension
      sig = 0
      @hyperplanes.each_with_index do |plane, i|
        dot = 0.0
        plane.each_with_index { |w, j| dot += w * vector[j] }
        sig <<= 1
        sig |= 1 if dot >= 0.0
      end
      sig
    end
  end

  # Simple Bloom filter with k hash functions
  class BloomFilter
    attr_reader :size, :hash_count

    # size: number of bits in the filter
    # hash_count: number of hash functions
    def initialize(size, hash_count, rng = Random.new)
      raise ArgumentError, 'size must be positive' if size <= 0
      raise ArgumentError, 'hash_count must be positive' if hash_count <= 0
      @size = size
      @hash_count = hash_count
      @bits = Array.new(size, false)
      @seeds = Array.new(hash_count) { rng.rand(0..0xFFFFFFFF) }
    end

    # Add an integer item (e.g., LSH signature) to the filter
    def add(item)
      @hash_count.times do |i|
        idx = mixed_hash(item, @seeds[i]) % @size
        @bits[idx] = true
      end
      self
    end

    # Test membership; returns true if all bits are set
    def include?(item)
      @hash_count.times do |i|
        idx = mixed_hash(item, @seeds[i]) % @size
        return false unless @bits[idx]
      end
      true
    end

    private

    # Simple mixing hash based on Ruby's Integer#hash
    def mixed_hash(item, seed)
      ((item.hash ^ seed) & 0x7fffffff)
    end
  end

  # Double LSH Bloom filter for streaming anomaly detection
  class DoubleLSHBloomFilter
    # Parameters:
    #   dimension: vector dimensionality
    #   lsh_bits: bits per LSH signature
    #   bloom_size: bits per Bloom filter
    #   bloom_hashes: number of hash functions per Bloom filter
    def initialize(dimension:, lsh_bits:, bloom_size:, bloom_hashes:, rng: Random.new)
      @lsh1 = LSH.new(dimension, lsh_bits, rng)
      @lsh2 = LSH.new(dimension, lsh_bits, rng)
      @bloom1 = BloomFilter.new(bloom_size, bloom_hashes, rng)
      @bloom2 = BloomFilter.new(bloom_size, bloom_hashes, rng)
    end

    # Insert a vector into the structure
    def add(vector)
      sig1 = @lsh1.signature(vector)
      sig2 = @lsh2.signature(vector)
      @bloom1.add(sig1)
      @bloom2.add(sig2)
      self
    end

    # Query whether a vector is similar to any previously added vector
    # Returns true if both Bloom filters indicate presence
    def include?(vector)
      sig1 = @lsh1.signature(vector)
      sig2 = @lsh2.signature(vector)
      @bloom1.include?(sig1) && @bloom2.include?(sig2)
    end
  end
end
