class Point
  attr_accessor :x, :y

  def initialize(x, y)
    @x = x
    @y = y
  end

  def distance(other)
    Math.hypot(@x - other.x, @y - other.y)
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

  def ==(other)
    other.is_a?(Point) && @x == other.x && @y == other.y
  end
end

class Node
  attr_accessor :point, :parent, :cost

  def initialize(point, parent = nil, cost = 0.0)
    @point = point
    @parent = parent
    @cost = cost
  end
end

class Edge
  attr_accessor :from, :to, :cost

  def initialize(from, to)
    @from = from
    @to = to
    @cost = from.point.distance(to.point)
  end
end

class Environment
  attr_accessor :width, :height, :obstacles

  def initialize(width, height, obstacles = [])
    @width = width
    @height = height
    @obstacles = obstacles # array of polygons: each polygon is array of Points
  end

  def in_bounds?(point)
    point.x >= 0 && point.x <= @width && point.y >= 0 && point.y <= @height
  end

  def collision?(p1, p2)
    @obstacles.any? do |poly|
      line_intersects_polygon?(p1, p2, poly) ||
        (point_in_polygon?(p1, poly) && point_in_polygon?(p2, poly))
    end
  end

  private

  def line_intersects_polygon?(p1, p2, poly)
    poly.each_cons(2) do |a, b|
      return true if segments_intersect?(p1, p2, a, b)
    end
    false
  end

  def segments_intersect?(p1, p2, q1, q2)
    o1 = orientation(p1, p2, q1)
    o2 = orientation(p1, p2, q2)
    o3 = orientation(q1, q2, p1)
    o4 = orientation(q1, q2, p2)
    return true if o1 != o2 && o3 != o4
    false
  end

  def orientation(a, b, c)
    val = (b.y - a.y) * (c.x - b.x) - (b.x - a.x) * (c.y - b.y)
    return 0 if val == 0
    val > 0 ? 1 : 2
  end

  def point_in_polygon?(point, poly)
    inside = false
    poly.each_cons(2) do |a, b|
      if ((a.y > point.y) != (b.y > point.y)) &&
         (point.x < (b.x - a.x) * (point.y - a.y) / (b.y - a.y) + a.x)
        inside = !inside
      end
    end
    inside
  end
end
