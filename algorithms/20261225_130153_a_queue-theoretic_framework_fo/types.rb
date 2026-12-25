# Domain models for the CT queue framework

Job = Struct.new(:id, :payload) do
  def to_s
    "Job##{id}"
  end
end
