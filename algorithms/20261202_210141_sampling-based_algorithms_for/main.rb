# Verification driver and demo

require_relative 'engine'
require 'test/unit'

class TestRRTStar < Test::Unit::TestCase
  def setup
    @bounds = [0, 0, 10, 10]
    @start = Point.new(1, 1)
    @goal = Point.new(9, 9)
    @obstacles = [
      Rectangle.new(3, 3, 5, 7), # vertical block
      Rectangle.new(6, 2, 8, 4)  # lower block
    ]
    @planner = RRTStar.new(@start, @goal, @bounds, @obstacles,
                           step_size: 0.5, max_iter: 2000, search_radius: 1.5,
                           rng: Random.new(1234))
  end

  def test_path_exists
    path = @planner.plan
    assert_not_nil(path, 'Planner should find a path')
    assert_equal(@start, path.first, 'Path must start at start point')
    assert_equal(@goal, path.last, 'Path must end at goal point')
  end

  def test_path_is_collision_free
    path = @planner.plan
    assert_not_nil(path)
    (0...path.size - 1).each do |i|
      p1 = path[i]
      p2 = path[i + 1]
      @obstacles.each do |obs|
        assert_false(obs.intersects_segment?(p1, p2), "Segment #{p1}–#{p2} must not intersect obstacle")
      end
    end
  end

  def test_path_length_reasonable
    path = @planner.plan
    assert_not_nil(path)
    length = 0.0
    (0...path.size - 1).each do |i|
      length += path[i].distance(path[i + 1])
    end
    # Euclidean distance between start and goal is ~11.31; allow 150% overhead
    assert_operator(length, :<=, 1.5 * @start.distance(@goal), 'Path length should be within reasonable bound')
  end

  def test_start_inside_obstacle_raises
    bad_start = Point.new(4, 4) # inside first rectangle
    assert_raise(ArgumentError) do
      RRTStar.new(bad_start, @goal, @bounds, @obstacles)
    end
  end

  def test_goal_inside_obstacle_raises
    bad_goal = Point.new(7, 3) # inside second rectangle
    assert_raise(ArgumentError) do
      RRTStar.new(@start, bad_goal, @bounds, @obstacles)
    end
  end
end

# Demo execution (runs when file is executed directly)
if __FILE__ == $PROGRAM_NAME
  puts 'Running RRT* demo...'
  planner = RRTStar.new(Point.new(1, 1), Point.new(9, 9), [0, 0, 10, 10],
                        [Rectangle.new(3, 3, 5, 7), Rectangle.new(6, 2, 8, 4)],
                        step_size: 0.5, max_iter: 2000, search_radius: 1.5,
                        rng: Random.new(42))
  path = planner.plan
  if path
    puts "Found path with #{path.size} waypoints:"
    path.each { |pt| puts pt.to_s }
  else
    puts 'Failed to find a path.'
  end
end
