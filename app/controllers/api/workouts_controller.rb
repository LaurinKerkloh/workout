class Api::WorkoutsController < Api::BaseController
  def index
    filters = params.permit(:status, :from, :to, :exercise_id, :limit).to_h.symbolize_keys
    render json: {workouts: WorkoutSearch.new(current_user.workouts, **filters).workouts.map { WorkoutBuilder.summarize(it) }}
  end

  def show
    render json: WorkoutBuilder.serialize(Workout.with_tree.find(params[:id]))
  end

  def create
    workout = WorkoutBuilder.create!(attributes, user: current_user, status: :draft)
    render json: WorkoutBuilder.serialize(workout), status: :created, location: api_workout_url(workout)
  end

  def update
    workout = WorkoutBuilder.replace_draft!(Workout.find(params[:id]), attributes)
    render json: WorkoutBuilder.serialize(workout)
  end

  private

  # Not strong parameters: WorkoutBuilder checks every key and type itself and names the path of what's wrong
  def attributes = request.request_parameters
end
