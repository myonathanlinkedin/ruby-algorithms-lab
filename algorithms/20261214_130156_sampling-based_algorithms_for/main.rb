require_relative 'types'
require_relative 'engine'
require 'minitest/autorun'

class TestRRTStar < Minitest::Test
  def setup
    srand(0)
    @width = 10
    @height = 10
    @obstacles = [
      [Point.new(3, 3), Point.new(3, 7), Point.new(7, 7), Point.new(7, 3)]
    ]
    @env = Environment.new(@width, @height, @obstacles)
    @start = Point.new(1, 1)
    @goal = Point.new(9, 9)
    @rrt = RRTStar.new(@env, @start, @goal, max_iter: 2000, step_size: 0.5, search_radius: 1.0)
  end

  def test_path_exists
    path = @rrt.plan
    assert path, 'Path should be found'
    assert_equal @start, path.first, 'Path should start at start point'
    assert_equal @goal, path.last, 'Path should end at goal point'
    path.each_cons(2) do |p1, p2|
      assert !@env.collision?(p1, p2), 'Path should be collision-free'
    end
  end

  def test_no_obstacle
    env = Environment.new(10, 10)
    rrt = RRTStar.new(env, @start, @goal, max_iter: 500, step_size: 1.0, search_radius: 2.0)
    path = rrt.plan
    assert path, 'Path should be found in empty environment'
    assert_equal @start, path.first
    assert_equal @goal, path.last
  end

  def test_start_equals_goal
    rrt = RRTStar.new(@env, @start, @start, max_iter: 10)
    path = rrt.plan
    assert path, 'Path should be found when start equals goal'
    assert_equal 1, path.size
    assert_equal @start, path.first
  end
end

# Demo
if __FILE__ == $0
  rrt = RRTStar.new(@env, @start, @goal, max_iter: 5000, step_size: 0.5, search_radius: 1.0)
  path = rrt.plan
  if path
    puts 'Path found with ' + path.size.to_s + ' points:'
    path.each { |p| puts "(#{p.x.round(2)}, #{p.y.round(2)})" }
  else
    puts 'No path found.'
  end
end
