# Core RRT* implementation

require_relative 'types'

class RRTStar
  attr_reader :start, :goal, :bounds, :obstacles, :step_size, :max_iter, :search_radius, :nodes

  # bounds: [xmin, ymin, xmax, ymax]
  def initialize(start_pt, goal_pt, bounds, obstacles = [], step_size: 1.0, max_iter: 500, search_radius: 2.0, rng: Random.new(42))
    @start = start_pt
    @goal = goal_pt
    @bounds = bounds.map(&:to_f)
    @obstacles = obstacles
    @step_size = step_size.to_f
    @max_iter = max_iter
    @search_radius = search_radius.to_f
    @rng = rng
    validate_points!
    @nodes = []
    @nodes << Node.new(@start)
  end

  # Public entry point – returns array of Points or nil
  def plan
    @max_iter.times do
      rand_pt = random_point
      nearest = nearest_node(rand_pt)
      new_pt = steer(nearest.point, rand_pt)
      next unless collision_free?(nearest.point, new_pt)

      new_node = Node.new(new_pt)
      near_nodes = near_vertices(new_node)

      # Choose best parent
      min_cost = nearest.cost + nearest.point.distance(new_pt)
      best_parent = nearest
      near_nodes.each do |n|
        next unless collision_free?(n.point, new_pt)
        cost = n.cost + n.point.distance(new_pt)
        if cost < min_cost
          min_cost = cost
          best_parent = n
        end
      end
      new_node.parent = best_parent
      new_node.cost = min_cost
      best_parent.children << new_node
      @nodes << new_node

      # Rewire
      near_nodes.each do |n|
        next unless collision_free?(new_node.point, n.point)
        potential_cost = new_node.cost + new_node.point.distance(n.point)
        if potential_cost < n.cost
          # Rewire
          n.parent.children.delete(n) if n.parent
          n.parent = new_node
          n.cost = potential_cost
          new_node.children << n
        end
      end

      # Check if goal can be connected
      if new_node.point.distance(@goal) <= @step_size && collision_free?(new_node.point, @goal)
        goal_node = Node.new(@goal, new_node, new_node.cost + new_node.point.distance(@goal))
        @nodes << goal_node
        return goal_node.path
      end
    end
    nil # failed to find a path within iteration budget
  end

  private

  def validate_points!
    raise ArgumentError, 'Start inside obstacle' if in_obstacle?(@start)
    raise ArgumentError, 'Goal inside obstacle' if in_obstacle?(@goal)
  end

  def in_obstacle?(pt)
    @obstacles.any? { |obs| obs.contains?(pt) }
  end

  def random_point
    xmin, ymin, xmax, ymax = @bounds
    Point.new(@rng.rand * (xmax - xmin) + xmin, @rng.rand * (ymax - ymin) + ymin)
  end

  def nearest_node(pt)
    @nodes.min_by { |n| n.point.distance(pt) }
  end

  def steer(from_pt, to_pt)
    dist = from_pt.distance(to_pt)
    return to_pt if dist <= @step_size
    direction = (to_pt - from_pt) * (1.0 / dist)
    from_pt + direction * @step_size
  end

  def collision_free?(p1, p2)
    @obstacles.none? { |obs| obs.intersects_segment?(p1, p2) }
  end

  def near_vertices(new_node)
    @nodes.select { |n| n.point.distance(new_node.point) <= @search_radius }
  end
end
