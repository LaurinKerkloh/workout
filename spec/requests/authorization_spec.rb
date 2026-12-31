RSpec.describe "Authorization" do
  before { sign_in_as users.laurin }

  # Stands in for a new action that forgot something
  def replace_index(&)
    allow_any_instance_of(WorkoutsController).to receive(:index, &) # rubocop:disable RSpec/AnyInstance
  end

  it "raises when an action checks no policy" do
    replace_index { it.send(:policy_scope, Workout) && it.head(:ok) }

    expect { get root_path }.to raise_error(Pundit::AuthorizationNotPerformedError)
  end

  it "raises when an action looks up records without a scope" do
    replace_index { it.send(:authorize, Workout) && it.head(:ok) }

    expect { get root_path }.to raise_error(Pundit::PolicyScopingNotPerformedError)
  end

  it "answers a refusal with 404, as if the record didn't exist" do
    replace_index { |controller| controller.send(:authorize, Workout.find(workouts.robins_push.id), :show?) }
    get root_path

    expect(response).to have_http_status(:not_found)
  end
end
