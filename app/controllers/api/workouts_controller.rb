class Api::WorkoutsController < Api::BaseController
  skip_after_action :verify_policy_scoped, only: :create

  def index
    authorize Workout
    filters = params.permit(:status, :from, :to, :exercise_id, :limit).to_h.symbolize_keys
    render json: {workouts: WorkoutSearch.new(policy_scope(Workout), **filters).workouts.map { WorkoutBuilder.summarize(it) }}
  end

  def show
    render json: WorkoutBuilder.serialize(authorize(policy_scope(Workout).with_tree.find(params[:id])))
  end

  def create
    authorize Workout
    workout = WorkoutBuilder.create!(attributes, user: current_user, status: :draft)
    render json: WorkoutBuilder.serialize(workout), status: :created, location: api_workout_url(workout)
  end

  def update
    draft = authorize(policy_scope(Workout).find(params[:id]))
    workout = WorkoutBuilder.replace_draft!(draft, attributes)
    render json: WorkoutBuilder.serialize(workout)
  end

  private

  # Not strong parameters: WorkoutBuilder checks every key and type itself and names the path of what's wrong
  def attributes = request.request_parameters
end
