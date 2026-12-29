class ExerciseMuscle < ApplicationRecord
  belongs_to :exercise
  belongs_to :muscle_group

  enum :role, {primary: "primary", secondary: "secondary"}, suffix: true, validate: true

  validates :muscle_group_id, uniqueness: {scope: :exercise_id}
end
