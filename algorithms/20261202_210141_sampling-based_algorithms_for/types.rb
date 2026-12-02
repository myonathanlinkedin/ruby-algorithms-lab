# Domain models for 2‑D motion planning

class Point
  attr_reader :x, :y

  def initialize(x, y)
    @x = x.to_f
    @y = y.to_f
  end

  def distance(other)
    Math.sqrt((@x - other.x)**2 + (@y - other.y)**2)
  end

  def +(other)
    Point.new(@x + other.x, @y + other.y)
  end

  def -(other)
    Point.new(@x - other.x, @y - other.y)
  end

  def *(scalar)
    Point.new(@x * scalar, @y * scalar)
  end

  def to_s
    "(#{@x.round(2)}, #{@y.round(2)})"
  end

  def ==(other)
    @x == other.x && @y == other.y
  end

  alias eql? ==
  def hash
    [@x, @y].hash
  end
end

# Axis‑aligned rectangular obstacle
class Rectangle
  attr_reader :xmin, :ymin, :xmax, :ymax

  def initialize(xmin, ymin, xmax, ymax)
    raise ArgumentError, 'Invalid rectangle coordinates' if xmax <= xmin || ymax <= ymin
    @xmin = xmin.to_f
    @ymin = ymin.to_f
    @xmax = xmax.to_f
    @ymax = ymax.to_f
  end

  # True if point lies inside (including border)
  def contains?(pt)
    pt.x >= @xmin && pt.x <= @xmax && pt.y >= @ymin && pt.y <= @ymax
  end

  # Simple segment‑rectangle intersection test
  def intersects_segment?(p1, p2)
    # Liang‑Barsky clipping algorithm for axis‑aligned rectangle
    dx = p2.x - p1.x
    dy = p2.y - p1.y
    p = [-dx, dx, -dy, dy]
    q = [p1.x - @xmin, @xmax - p1.x, p1.y - @ymin, @ymax - p1.y]

    u1 = 0.0
    u2 = 1.0

    4.times do |i|
      if p[i] == 0
        return false if q[i] < 0 # Parallel and outside
      else
        t = q[i] / p[i].to_f
        if p[i] < 0
          u1 = [u1, t].max
        else
          u2 = [u2, t].min
        end
        return false if u1 > u2
      end
    end
    true
  end
end

# Node used by RRT*
class Node
  attr_accessor :point, :parent, :cost
  attr_reader :children

  def initialize(point, parent = nil, cost = 0.0)
    @point = point
    @parent = parent
    @cost = cost.to_f
    @children = []
    parent.children << self if parent
  end

  # Reconstruct path from root to this node
  def path
    node = self
    pts = []
    while node
      pts << node.point
      node = node.parent
    end
    pts.reverse
  end
end
