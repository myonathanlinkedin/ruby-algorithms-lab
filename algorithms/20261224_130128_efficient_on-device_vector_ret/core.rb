require 'set'

# MatryoshkaVectorStore provides storage for vectors of arbitrary dimensions.
# Vectors are registered under their own dimension and under all lower dimensions,
# enabling efficient retrieval of “nested” subvectors (Matryoshka behaviour).
class MatryoshkaVectorStore
  # Public: Initialize an empty store.
  def initialize
    @vectors = {}            # id => frozen Array of Numeric
    @by_dim = Hash.new { |h, k| h[k] = Set.new } # dimension => Set of ids
  end

  # Public: Add a vector to the store.
  #
  # id         - Any object used as a unique identifier.
  # components - Array of Numeric representing the vector.
  #
  # Raises ArgumentError if components is not an Array of Numeric,
  # or if the id already exists.
  #
  # Returns the stored frozen Array.
  def add_vector(id, components)
    raise ArgumentError, 'components must be an Array' unless components.is_a?(Array)
    raise ArgumentError, 'components must contain only Numeric' unless components.all? { |c| c.is_a?(Numeric) }
    raise ArgumentError, "id #{id.inspect} already present" if @vectors.key?(id)

    frozen = components.freeze
    @vectors[id] = frozen
    dim = frozen.size
    (1..dim).each { |d| @by_dim[d] << id }
    frozen
  end

  # Public: Retrieve the full vector for a given id.
  #
  # id - Identifier previously added.
  #
  # Returns frozen Array of Numeric.
  # Raises KeyError if id is unknown.
  def get_vector(id)
    @vectors.fetch(id) { raise KeyError, "unknown id #{id.inspect}" }
  end

  # Public: Retrieve a sub‑vector of length +dim+ from the stored vector.
  #
  # id  - Identifier previously added.
  # dim - Desired sub‑vector length (Integer, 1 <= dim <= original dimension).
  #
  # Returns frozen Array of Numeric of length +dim+.
  # Raises ArgumentError or KeyError on invalid input.
  def get_subvector(id, dim)
    raise ArgumentError, 'dim must be a positive Integer' unless dim.is_a?(Integer) && dim > 0
    full = get_vector(id)
    raise ArgumentError, "requested dim #{dim} exceeds stored dimension #{full.size}" if dim > full.size

    full[0, dim].freeze
  end

  # Public: Return all vectors that have at least the requested dimension.
  #
  # dim - Integer dimension threshold (>=1).
  #
  # Returns Array of frozen Arrays.
  # The order is undefined but stable for a given run.
  def vectors_of_min_dimension(dim)
    raise ArgumentError, 'dim must be a positive Integer' unless dim.is_a?(Integer) && dim > 0
    ids = @by_dim[dim] || Set.new
    ids.map { |id| @vectors[id] }
  end

  # Public: Return the number of stored vectors.
  def size
    @vectors.size
  end

  # Public: Clear all stored data.
  def clear
    @vectors.clear
    @by_dim.clear
  end
end
