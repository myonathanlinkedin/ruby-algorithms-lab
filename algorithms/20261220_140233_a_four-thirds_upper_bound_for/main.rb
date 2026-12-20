require_relative 'engine'
require 'test/unit'

class TestFourThirdsPancakeSort < Test::Unit::TestCase
  def test_random_permutations
    1.upto(20) do |size|
      100.times do
        perm = (1..size).to_a.shuffle
        stack = PancakeStack.new(perm)
        sorter = PancakeSorter::FourThirdsSorter.new(stack)
        flips = sorter.sort!
        assert_equal((1..size).to_a, stack.stack, "Failed to sort size #{size} permutation #{perm.inspect}")
        max_allowed = (4 * size / 3.0).ceil
        assert(flips.size <= max_allowed, "Flip count #{flips.size} exceeds 4/3 bound #{max_allowed} for size #{size}")
      end
    end
  end

  def test_edge_cases
    # Already sorted
    stack = PancakeStack.new([1, 2, 3, 4, 5])
    sorter = PancakeSorter::FourThirdsSorter.new(stack)
    flips = sorter.sort!
    assert_equal([1, 2, 3, 4, 5], stack.stack)
    assert(flips.empty?)

    # Reverse order
    stack = PancakeStack.new([5, 4, 3, 2, 1])
    sorter = PancakeSorter::FourThirdsSorter.new(stack)
    flips = sorter.sort!
    assert_equal([1, 2, 3, 4, 5], stack.stack)
    max_allowed = (4 * 5 / 3.0).ceil
    assert(flips.size <= max_allowed, "Flip count #{flips.size} exceeds bound #{max_allowed} for reverse order")
  end
end
