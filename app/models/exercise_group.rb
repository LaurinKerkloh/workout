class ExerciseGroup < ApplicationRecord
  has_many :exercises, dependent: :nullify

  validates :name, presence: true, uniqueness: {case_sensitive: false}, length: {maximum: 100}
end
