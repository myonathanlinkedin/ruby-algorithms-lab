# Core algorithmic implementation: spectral SDP‑style relaxation for Max‑Cut
# and exact brute‑force solver for verification.

module SDPRelaxation
  module_function

  # ---------- Linear‑algebra utilities ----------
  def dot(u, v)
    (0...u.size).inject(0.0) { |s, i| s + u[i] * v[i] }
  end

  def vector_norm(v)
    Math.sqrt(dot(v, v))
  end

  def scalar_mul(v, a)
    v.map { |x| x * a }
  end

  def vector_sub(u, v)
    u.zip(v).map { |x, y| x - y }
  end

  def matrix_mul(a, b)
    rows = a.size
    cols = b[0].size
    inner = b.size
    result = Array.new(rows) { Array.new(cols, 0.0) }
    (0...rows).each do |i|
      (0...cols).each do |j|
        sum = 0.0
        (0...inner).each do |k|
          sum += a[i][k] * b[k][j]
        end
        result[i][j] = sum
      end
    end
    result
  end

  def transpose(m)
    rows = m.size
    cols = m[0].size
    Array.new(cols) { |i| Array.new(rows) { |j| m[j][i] } }
  end

  # Classical Gram‑Schmidt QR decomposition (A = Q·R)
  def qr_decomposition(a)
    n = a.size
    m = a[0].size
    # Extract columns of A
    a_cols = (0...m).map { |j| a.map { |row| row[j] } }
    q_cols = []
    r = Array.new(m) { Array.new(m, 0.0) }

    a_cols.each_with_index do |a_j, j|
      v = a_j.dup
      (0...j).each do |i|
        r[i][j] = dot(q_cols[i], a_j)
        v = vector_sub(v, scalar_mul(q_cols[i], r[i][j]))
      end
      r[j][j] = vector_norm(v)
      if r[j][j].zero?
        q_cols << Array.new(n, 0.0)
      else
        q_cols << scalar_mul(v, 1.0 / r[j][j])
      end
    end

    q = Array.new(n) { Array.new(m, 0.0) }
    (0...n).each do |i|
      (0...m).each do |j|
        q[i][j] = q_cols[j][i]
      end
    end
    [q, r]
  end

  # Simple QR algorithm for symmetric matrices.
  # Returns array of eigenvalues and matrix whose columns are the corresponding eigenvectors.
  def eigen_decomposition_symmetric(a, max_iter = 500, eps = 1e-10)
    n = a.size
    ak = a.map { |row| row.dup }
    q_total = Array.new(n) { |i| Array.new(n) { |j| i == j ? 1.0 : 0.0 } }

    max_iter.times do
      q, r = qr_decomposition(ak)
      ak = matrix_mul(r, q)
      q_total = matrix_mul(q_total, q)
      off_diag = 0.0
      (0...n).each do |i|
        (0...n).each do |j|
          off_diag += (i == j ? 0.0 : ak[i][j].abs)
        end
      end
      break if off_diag < eps
    end

    eigenvalues = (0...n).map { |i| ak[i][i] }
    eigenvectors = q_total
    [eigenvalues, eigenvectors]
  end

  # ---------- Graph utilities ----------
  def laplacian(graph)
    n = graph.size
    l = Array.new(n) { Array.new(n, 0.0) }
    (0...n).each do |i|
      degree = 0.0
      (0...n).each do |j|
        w = graph.weights[i][j]
        degree += w
        l[i][j] = -w unless i == j
      end
      l[i][i] = degree
    end
    l
  end

  # ---------- Spectral relaxation for Max‑Cut ----------
  # Returns [cut_value, assignment_array] where assignment[i] is true/false.
  def spectral_max_cut(graph)
    n = graph.size
    return [0.0, Array.new(n, false)] if n <= 1

    l = laplacian(graph)
    eigenvalues, eigenvectors = eigen_decomposition_symmetric(l)

    # Sort eigenvalues ascending, keep corresponding eigenvectors
    sorted = eigenvalues.each_with_index.sort_by { |val, _idx| val }
    # The smallest eigenvalue is zero (all‑ones vector). Take the second smallest.
    second_idx = sorted[1][1]
    fiedler = eigenvectors.map { |row| row[second_idx] }

    assignment = fiedler.map { |x| x >= 0.0 }
    cut_weight = 0.0
    (0...n).each do |i|
      (i + 1...n).each do |j|
        if assignment[i] != assignment[j]
          cut_weight += graph.weights[i][j]
        end
      end
    end
    [cut_weight, assignment]
  end

  # ---------- Exact brute‑force Max‑Cut ----------
  def exact_max_cut(graph)
    n = graph.size
    max_cut = 0.0
    best_assign = nil
    total_assignments = 1 << n
    (0...total_assignments).each do |mask|
      cut = 0.0
      (0...n).each do |i|
        (i + 1...n).each do |j|
          if ((mask >> i) & 1) != ((mask >> j) & 1)
            cut += graph.weights[i][j]
          end
        end
      end
      if cut > max_cut
        max_cut = cut
        best_assign = mask
      end
    end
    assignment = (0...n).map { |i| ((best_assign >> i) & 1) == 1 }
    [max_cut, assignment]
  end
end
