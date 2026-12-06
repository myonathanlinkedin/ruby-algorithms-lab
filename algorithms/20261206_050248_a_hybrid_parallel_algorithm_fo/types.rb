class SparseMatrix
  attr_reader :n_rows, :n_cols, :row_ptr, :col_idx, :values

  def initialize(n_rows, n_cols, row_ptr, col_idx, values)
    @n_rows = n_rows
    @n_cols = n_cols
    @row_ptr = row_ptr
    @col_idx = col_idx
    @values = values
  end

  def self.from_triplets(n_rows, n_cols, triplets)
    row_ptr = Array.new(n_rows + 1, 0)
    triplets.each { |r, _c, _v| row_ptr[r + 1] += 1 }
    row_ptr.each_index do |i|
      row_ptr[i] += row_ptr[i - 1] if i > 0
    end
    nnz = triplets.size
    col_idx = Array.new(nnz)
    values = Array.new(nnz)
    counter = Array.new(n_rows, 0)
    triplets.each do |r, c, v|
      idx = row_ptr[r] + counter[r]
      col_idx[idx] = c
      values[idx] = v
      counter[r] += 1
    end
    new(n_rows, n_cols, row_ptr, col_idx, values)
  end

  def multiply_vector(x)
    raise ArgumentError, 'Dimension mismatch' unless x.size == @n_cols
    y = Array.new(@n_rows, 0.0)
    @n_rows.times do |i|
      start = @row_ptr[i]
      finish = @row_ptr[i + 1]
      sum = 0.0
      start.upto(finish - 1) do |idx|
        sum += @values[idx] * x[@col_idx[idx]]
      end
      y[i] = sum
    end
    y
  end
end

class Vector
  attr_reader :data

  def initialize(data)
    @data = data.map(&:to_f)
  end

  def size
    @data.size
  end

  def [](i)
    @data[i]
  end

  def []=(i, val)
    @data[i] = val
  end

  def +(other)
    raise ArgumentError, 'Dimension mismatch' unless size == other.size
    Vector.new(@data.zip(other.data).map { |a, b| a + b })
  end

  def -(other)
    raise ArgumentError, 'Dimension mismatch' unless size == other.size
    Vector.new(@data.zip(other.data).map { |a, b| a - b })
  end

  def *(scalar)
    Vector.new(@data.map { |v| v * scalar })
  end

  def dot(other)
    raise ArgumentError, 'Dimension mismatch' unless size == other.size
    n_threads = [4, size].min
    chunk_size = (size + n_threads - 1) / n_threads
    partial_sums = Array.new(n_threads, 0.0)
    threads = []
    n_threads.times do |t|
      start_idx = t * chunk_size
      end_idx = [start_idx + chunk_size, size].min
      threads << Thread.new(start_idx, end_idx, t) do |s, e, idx|
        sum = 0.0
        s.upto(e - 1) do |i|
          sum += @data[i] * other.data[i]
        end
        partial_sums[idx] = sum
      end
    end
    threads.each(&:join)
    partial_sums.sum
  end

  def sqrt
    Math.sqrt(@data.reduce(0.0) { |sum, v| sum + v * v })
  end

  def to_a
    @data.dup
  end
end
