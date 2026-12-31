# The list screen. Completed workouts come in pages, so that it doesn't load the sets of the whole history.
class Workout::Overview
  PER_PAGE = 20

  attr_reader :page

  # workouts: the ones to list, all of them the user may see
  def initialize(workouts, page: nil)
    @workouts = workouts
    @page = page.to_s.to_i.clamp(1, 100_000)
  end

  def in_progress = open.find(&:in_progress?)

  def drafts = open.select(&:draft?)

  def planned = open.select(&:planned?) - [in_progress]

  # What the start button offers: an empty workout has nothing to start
  def next_up = planned.find { it.sets_count.positive? }

  def done = done_with_next.first(PER_PAGE)

  def next_page = (page + 1 if done_with_next.size > PER_PAGE)

  def empty? = open.empty? && done.empty?

  private

  def open
    @open ||= @workouts.for_list.where.not(status: :completed).to_a
  end

  def done_with_next
    @done_with_next ||= @workouts.for_list.completed.offset((page - 1) * PER_PAGE).limit(PER_PAGE + 1).to_a
  end
end
