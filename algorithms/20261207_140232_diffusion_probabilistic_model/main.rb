# Unit tests and simple benchmark for DiffusionModel.
# Uses only Ruby's standard library (Minitest).

require 'minitest/autorun'
require_relative 'core'

class DiffusionModelTest < Minitest::Test
  # Helper to generate a simple synthetic image.
  def synthetic_image
    [
      [0,   0,   0,   0,   0],
      [0, 255, 255, 255,  0],
      [0, 255,   0, 255,  0],
      [0, 255, 255, 255,  0],
      [0,   0,   0,   0,   0]
    ]
  end

  def test_initialization_and_validation
    img = synthetic_image
    model = DiffusionModel.new(img, steps: 5, sigma: 0.8, thresh: 100)
    assert_instance_of DiffusionModel, model

    # Invalid image shapes raise errors
    assert_raises(ArgumentError) { DiffusionModel.new([]) }
    assert_raises(ArgumentError) { DiffusionModel.new([1,2,3]) }
    assert_raises(ArgumentError) { DiffusionModel.new([[1,2],[3]]) }
    assert_raises(ArgumentError) { DiffusionModel.new([[1,'a']]) }
  end

  def test_kernel_properties
    model = DiffusionModel.new(synthetic_image, sigma: 1.0)
    kernel = model.send(:build_kernel, 1.0)
    sum = kernel.flatten.reduce(0.0, :+)
    assert_in_delta 1.0, sum, 1e-10, 'Kernel must be normalized'
    assert_equal 3, kernel.size
    assert_equal 3, kernel.first.size
  end

  def test_single_step_diffusion_preserves_mass
    img = synthetic_image
    model = DiffusionModel.new(img, steps: 1, sigma: 1.0)
    diffused = model.run
    original_sum = img.flatten.reduce(0, :+)
    diffused_sum = diffused.flatten.reduce(0.0, :+)
    assert_in_delta original_sum, diffused_sum, 1e-6, 'Total intensity should be conserved'
  end

  def test_multiple_steps_convergence
    img = synthetic_image
    model = DiffusionModel.new(img, steps: 20, sigma: 1.0)
    diffused = model.run
    # After many steps the image should become nearly uniform.
    variance = variance_of(diffused)
    assert_operator variance, :<, 500.0
  end

  def test_sketch_extraction_binary
    img = synthetic_image
    model = DiffusionModel.new(img, steps: 5, sigma: 1.0, thresh: 128)
    sketch = model.extract_sketch
    # Ensure output is binary and dimensions match.
    assert_equal img.size, sketch.size
    assert_equal img.first.size, sketch.first.size
    sketch.flatten.each do |v|
      assert_includes [0,1], v
    end
    # Central hole should stay zero after diffusion and threshold.
    assert_equal 0, sketch[2][2]
  end

  def test_edge_behavior_no_negative_indices
    img = [[0,0,0],[0,255,0],[0,0,0]]
    model = DiffusionModel.new(img, steps: 1, sigma: 0.5)
    diffused = model.run
    # Borders should receive contributions from interior only.
    assert_in_delta 0.0, diffused[0][0], 1e-6
    assert_in_delta 0.0, diffused[0][2], 1e-6
    assert_in_delta 0.0, diffused[2][0], 1e-6
    assert_in_delta 0.0, diffused[2][2], 1e-6
  end

  # Simple benchmark to ensure deterministic runtime (not a performance test).
  def test_deterministic_runtime
    img = Array.new(50) { Array.new(50, rand(256)) }
    model = DiffusionModel.new(img, steps: 10, sigma: 1.0)
    start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    model.run
    elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - start
    # Expect the algorithm to finish within a reasonable bound on typical hardware.
    assert_operator elapsed, :<, 2.0
  end

  private

  # Compute variance of a 2‑D numeric array.
  def variance_of(matrix)
    flat = matrix.flatten
    mean = flat.reduce(0.0, :+) / flat.size
    flat.reduce(0.0) { |s, v| s + (v - mean) ** 2 } / flat.size
  end
end

# Entry point for manual execution (outside test runner).
if __FILE__ == $PROGRAM_NAME
  puts 'Running a quick demo...'
  demo_image = [
    [0,0,0,0,0,0,0],
    [0,255,255,255,255,255,0],
    [0,255,0,0,0,255,0],
    [0,255,255,255,255,255,0],
    [0,0,0,0,0,0,0]
  ]
  model = DiffusionModel.new(demo_image, steps: 8, sigma: 1.0, thresh: 100)
  sketch = model.extract_sketch
  puts 'Sketch (binary matrix):'
  sketch.each { |row| puts row.map { |v| v == 1 ? '#' : '.' }.join }
end
