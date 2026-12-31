RSpec.describe ApplicationPolicy do
  let(:own) { workouts.full_body_a }
  let(:foreign) { workouts.robins_push }

  def permitted(record, *queries)
    queries.select { Pundit.policy!(users.laurin, record).public_send(it) }
  end

  it "allows everything on one's own workouts and what is inside them", :aggregate_failures do
    [own, own.items.first, own.sets.first].each do |record|
      expect(permitted(record, :show?, :edit?, :update?, :destroy?)).to eq(%i[show? edit? update? destroy?])
    end
  end

  it "allows nothing on those of others", :aggregate_failures do
    [foreign, foreign.items.first, foreign.sets.first].each do |record|
      expect(permitted(record, :show?, :edit?, :update?, :destroy?)).to be_empty
    end
  end

  it "leaves the state of a workout to the model" do
    expect(permitted(workouts.last_full_body_a, :update?)).to eq([:update?])
  end

  it "scopes to one's own records", :aggregate_failures do
    {Workout => own, Item => own.items.first, ExerciseSet => own.sets.first}.each do |model, record|
      visible = Pundit.policy_scope!(users.laurin, model).to_a
      expect(visible).to include(record)
      expect(visible.map { it.try(:workout) || it }.map(&:user_id).uniq).to eq([users.laurin.id])
    end
  end

  it "allows everybody to change the shared exercises" do
    expect(permitted(exercises.dip, :index?, :show?, :new?, :create?, :edit?, :update?, :destroy?).size).to eq(7)
  end

  it "keeps API tokens to their user, who can only create and revoke them", :aggregate_failures do
    [users.laurin, users.robin].each { it.api_tokens.create!(name: "Laptop") }

    expect(permitted(users.laurin.api_tokens.sole, :show?, :create?, :update?, :destroy?)).to eq(%i[create? destroy?])
    expect(permitted(users.robin.api_tokens.sole, :destroy?)).to be_empty
    expect(Pundit.policy_scope!(users.laurin, ApiToken)).to eq(users.laurin.api_tokens)
  end

  it "refuses when nobody is signed in", :aggregate_failures do
    expect { Pundit.policy!(nil, own) }.to raise_error(Pundit::NotAuthorizedError)
    expect { Pundit.policy_scope!(nil, Workout) }.to raise_error(Pundit::NotAuthorizedError)
  end
end
