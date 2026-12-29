class Superset < ApplicationRecord
  include PlanGuarded

  has_one :item, as: :itemable, inverse_of: :itemable
  delegate :workout, to: :item

  validates :rest_between_rounds, numericality: {only_integer: true, in: Item::REST_RANGE}

  def performances = item.children.map(&:itemable)

  def rounds_count = performances.map(&:rounds_count).max || 0

  # One entry per round, aligned with `performances`; an exercise without a set in that round has []
  def rounds
    (1..rounds_count).map do |number|
      performances.map { |performance| performance.sets.select { it.number == number } }
    end
  end

  def sets = rounds.flatten
end
