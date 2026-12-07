# Diffusion probabilistic model (simplified) for sketch extraction.
# Implements a deterministic isotropic diffusion (Gaussian blur) followed by
# a threshold based sketch extraction. All operations are pure Ruby using
# standard library only.

class DiffusionModel
  # Public: Create a new diffusion model.
  #
  # image  - 2‑dimensional Array of Numeric pixel intensities (0..255).
  # steps  - Integer number of diffusion iterations (default: 10).
  # sigma  - Float standard deviation for the Gaussian kernel (default: 1.0).
  # thresh - Numeric threshold for binary sketch extraction (default: 128).
  #
  # Returns a DiffusionModel instance.
  def initialize(image, steps: 10, sigma: 1.0, thresh: 128)
    validate_image!(image)
    @original = deep_copy(image)
    @height = image.size
    @width  = image.first.size
    @steps  = steps
    @sigma  = sigma
    @thresh = thresh
    @kernel = build_kernel(sigma)
  end

  # Public: Run the diffusion process for the configured number of steps.
  #
  # Returns a new 2‑dimensional Array of Float representing the diffused image.
  def run
    current = deep_copy(@original).map { |row| row.map(&:to_f) }
    @steps.times do
      current = convolve(current, @kernel)
    end
    current
  end

  # Public: Extract a binary sketch from the diffused image.
  #
  # Returns a 2‑dimensional Array of Integer (0 or 1).
  def extract_sketch
    diffused = run
    diffused.map do |row|
      row.map { |v| v >= @thresh ? 1 : 0 }
    end
  end

  private

  # Validate that image is a non‑empty rectangular matrix of Numeric values.
  def validate_image!(image)
    raise ArgumentError, 'image must be a non‑empty Array' unless image.is_a?(Array) && !image.empty?
    row_len = nil
    image.each do |row|
      raise ArgumentError, 'each row must be an Array' unless row.is_a?(Array)
      row_len ||= row.size
      raise ArgumentError, 'rows must have equal length' unless row.size == row_len
      row.each { |v| raise ArgumentError, 'pixel values must be Numeric' unless v.is_a?(Numeric) }
    end
  end

  # Deep copy a nested Array.
  def deep_copy(arr)
    arr.map { |e| e.is_a?(Array) ? deep_copy(e) : e }
  end

  # Build a normalized 2‑D Gaussian kernel with radius 1 (3×3).
  # The kernel size is fixed to 3×3 for simplicity and deterministic runtime.
  def build_kernel(sigma)
    radius = 1
    size   = radius * 2 + 1
    kernel = Array.new(size) { Array.new(size, 0.0) }
    sum = 0.0
    (0...size).each do |i|
      (0...size).each do |j|
        x = i - radius
        y = j - radius
        val = Math.exp(-(x * x + y * y) / (2 * sigma * sigma))
        kernel[i][j] = val
        sum += val
      end
    end
    # Normalize so that sum == 1.0
    (0...size).each do |i|
      (0...size).each do |j|
        kernel[i][j] /= sum
      end
    end
    kernel
  end

  # Perform convolution with zero‑padding at the borders.
  # Input and kernel are 2‑D Arrays of Float.
  #
  # Returns a new 2‑D Array of Float with the same dimensions as input.
  def convolve(input, kernel)
    ksize = kernel.size
    krad  = ksize / 2
    out   = Array.new(@height) { Array.new(@width, 0.0) }

    (0...@height).each do |i|
      (0...@width).each do |j|
        acc = 0.0
        (0...ksize).each do |ki|
          (0...ksize).each do |kj|
            ii = i + ki - krad
            jj = j + kj - krad
            next if ii < 0 || ii >= @height || jj < 0 || jj >= @width
            acc += input[ii][jj] * kernel[ki][kj]
          end
        end
        out[i][j] = acc
      end
    end
    out
  end
end
