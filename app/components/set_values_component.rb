# "8 reps × 60 kg", shared by SetRowComponent and SetPairComponent.
class SetValuesComponent < ApplicationComponent
  def initialize(reps: nil, seconds: nil, weight: nil)
    @reps = reps
    @seconds = seconds
    @weight = weight
  end
end
