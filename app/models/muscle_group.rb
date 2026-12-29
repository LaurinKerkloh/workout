class MuscleGroup < ApplicationRecord
  has_many :exercise_muscles, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: true, length: {maximum: 100}
end
