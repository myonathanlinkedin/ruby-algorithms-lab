require_relative 'types'

module PancakeSorter
  class FourThirdsSorter
    def initialize(pancake_stack)
      @stack = pancake_stack
    end

    def sort!
      n = @stack.stack.size
      k = n
      while k >= 3
        sort_block(k)
        k -= 3
      end
      case k
      when 2
        sort_pair(k)
      when 1
        sort_single(k)
      end
      @stack.flips
    end

    private

    def index_of(value)
      @stack.stack.index(value)
    end

    def flip(k)
      @stack.flip(k)
    end

    # Handles three largest unsorted elements: k, k-1, k-2
    def sort_block(k)
      bring_to_top(k)
      bring_to_top(k - 1)
      bring_to_top(k - 2)
      flip(k)
    end

    def bring_to_top(value)
      pos = index_of(value)
      return if pos == 0
      flip(pos + 1)
    end

    # Handles the final two elements when n mod 3 == 2
    def sort_pair(k)
      pos_k = index_of(k)
      if pos_k != k - 1
        flip(pos_k + 1) if pos_k != 0
        flip(k)
      end
    end

    # Handles the final single element when n mod 3 == 1
    def sort_single(k)
      pos = index_of(k)
      flip(pos + 1) if pos != 0
    end
  end
end
