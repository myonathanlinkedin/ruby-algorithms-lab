class RRTStar
  attr_accessor :env, :start, :goal, :max_iter, :step_size, :goal_sample_rate, :search_radius

  def initialize(env, start, goal, max_iter: 5000, step_size: 1.0, goal_sample_rate: 0.05, search_radius: 2.0)
    @env = env
    @start = Node.new(start)
    @goal = Node.new(goal)
    @max_iter = max_iter
    @step_size = step_size
    @goal_sample_rate = goal_sample_rate
    @search_radius = search_radius
    @nodes = [@start]
  end

  def plan
    @max_iter.times do
      rand_point = sample
      nearest_node = nearest(rand_point)
      new_point = steer(nearest_node.point, rand_point)
      next unless @env.in_bounds?(new_point) && !@env.collision?(nearest_node.point, new_point)
      new_node = Node.new(new_point, nearest_node, nearest_node.cost + nearest_node.point.distance(new_point))
      near_nodes = near(new_point)
      best_parent = nearest_node
      best_cost = new_node.cost
      near_nodes.each do |n|
        next if @env.collision?(n.point, new_point)
        cost = n.cost + n.point.distance(new_point)
        if cost < best_cost
          best_parent = n
          best_cost = cost
        end
      end
      new_node.parent = best_parent
      new_node.cost = best_cost
      @nodes << new_node
      rewire(new_node, near_nodes)
      if new_point.distance(@goal.point) <= @step_size && !@env.collision?(new_point, @goal.point)
        goal_node = Node.new(@goal.point, new_node, new_node.cost + new_point.distance(@goal.point))
        @nodes << goal_node
        return extract_path(goal_node)
      end
    end
    nil
  end

  private

  def sample
    if rand < @goal_sample_rate
      @goal.point
    else
      Point.new(rand * @env.width, rand * @env.height)
    end
  end

  def nearest(point)
    @nodes.min_by { |n| n.point.distance(point) }
  end

  def steer(from_point, to_point)
    dist = from_point.distance(to_point)
    if dist <= @step_size
      to_point
    else
      dir = (to_point - from_point) * (1.0 / dist)
      from_point + dir * @step_size
    end
  end

  def near(point)
    @nodes.select { |n| n.point.distance(point) <= @search_radius }
  end

  def rewire(new_node, near_nodes)
    near_nodes.each do |n|
      next if n == new_node.parent
      next if @env.collision?(new_node.point, n.point)
      cost = new_node.cost + new_node.point.distance(n.point)
      if cost < n.cost
        n.parent = new_node
        n.cost = cost
      end
    end
  end

  def extract_path(goal_node)
    path = []
    node = goal_node
    while node
      path << node.point
      node = node.parent
    end
    path.reverse
  end
end
