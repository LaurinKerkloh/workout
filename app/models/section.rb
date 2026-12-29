class Section < ApplicationRecord
  include PlanGuarded

  has_one :item, as: :itemable, inverse_of: :itemable
  delegate :workout, to: :item

  validates :name, presence: true, length: {maximum: 100}

  def sets = item.children.flat_map(&:sets)
end
