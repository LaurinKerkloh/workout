# The muscles an exercise trains, each in one role. Assigned IDs are written when the exercise is saved.
module Exercise::MuscleRoles
  extend ActiveSupport::Concern

  included do
    has_many :exercise_muscles, -> { order(:role, :id) }, dependent: :destroy, inverse_of: :exercise
    has_many :muscle_groups, through: :exercise_muscles

    validate :muscles_exist, :muscles_have_one_role
    after_save :save_muscles
  end

  def primary_muscles = exercise_muscles.select(&:primary_role?).map(&:muscle_group)

  def secondary_muscles = exercise_muscles.select(&:secondary_role?).map(&:muscle_group)

  def primary_muscle_ids = assigned_muscle_ids["primary"] || primary_muscles.map(&:id)

  def primary_muscle_ids=(ids)
    assigned_muscle_ids["primary"] = clean_muscle_ids(ids)
  end

  def secondary_muscle_ids = assigned_muscle_ids["secondary"] || secondary_muscles.map(&:id)

  def secondary_muscle_ids=(ids)
    assigned_muscle_ids["secondary"] = clean_muscle_ids(ids)
  end

  def reload(...)
    assigned_muscle_ids.clear
    super
  end

  private

  def assigned_muscle_ids = @assigned_muscle_ids ||= {}

  # What isn't a number becomes 0, an ID that doesn't exist
  def clean_muscle_ids(ids) = Array(ids).compact_blank.map { Integer(it.to_s, 10, exception: false) || 0 }.uniq

  def muscles_exist
    return if assigned_muscle_ids.empty?

    known = MuscleGroup.where(id: assigned_muscle_ids.values.flatten).ids
    assigned_muscle_ids.each { |role, ids| errors.add(:"#{role}_muscle_ids", "include an unknown muscle") if (ids - known).any? }
  end

  def muscles_have_one_role
    return if assigned_muscle_ids.empty?

    both = MuscleGroup.where(id: primary_muscle_ids & secondary_muscle_ids).pluck(:name)
    errors.add(:secondary_muscle_ids, "can't include #{both.to_sentence}, already primary") if both.any?
  end

  def save_muscles
    return if assigned_muscle_ids.empty?

    roles = {"primary" => primary_muscle_ids, "secondary" => secondary_muscle_ids}
      .flat_map { |role, ids| ids.map { [it, role] } }.to_h
    exercise_muscles.where.not(muscle_group_id: roles.keys).destroy_all
    kept = exercise_muscles.reload.index_by(&:muscle_group_id)
    roles.each { |id, role| (kept[id] || exercise_muscles.build(muscle_group_id: id)).update!(role:) }
    exercise_muscles.reset
    assigned_muscle_ids.clear
  end
end
