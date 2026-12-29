require "rails_helper"

RSpec.describe "Component previews", type: :request do
  let(:internal) { %w[application_component set_values_component] }

  it "has one for every component" do
    components = Rails.root.glob("app/components/*_component.rb").map { it.basename(".rb").to_s } - internal

    expect(ViewComponent::Preview.all.map(&:preview_name)).to match_array(components)
  end

  previews = ViewComponent::Preview.all
  previews.each do |preview|
    preview.examples.each do |example|
      it "renders #{preview.preview_name}/#{example}" do
        get "/rails/view_components/#{preview.preview_name}/#{example}"

        expect(response).to have_http_status(:ok)
      end
    end
  end
end
