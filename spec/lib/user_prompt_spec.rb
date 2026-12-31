RSpec.describe UserPrompt do
  let(:output) { StringIO.new }

  def console(email_address, *passwords)
    instance_double(IO).tap do |console|
      allow(console).to receive(:gets).and_return("#{email_address}\n")
      allow(console).to receive(:getpass).and_return(*passwords)
      allow(console).to receive(:print) { output.print(it) }
      allow(console).to receive(:puts) { output.puts(it) }
    end
  end

  it "creates a user who can sign in, and never prints the password", :aggregate_failures do
    described_class.new(console(" New@Example.com", "long enough", "long enough")).create

    expect(User.authenticate_by(email_address: "new@example.com", password: "long enough")).to be_present
    expect(output.string).not_to include("long enough")
  end

  {
    "a taken address" => ["laurin@example.com", "long enough", "long enough"],
    "something other than an address" => ["laurin", "long enough", "long enough"],
    "a short password" => ["new@example.com", "short", "short"],
    "an empty password" => ["new@example.com", "", ""],
    "a mistyped password" => ["new@example.com", "long enough", "long enuogh"]
  }.each do |problem, answers|
    it "creates nobody with #{problem}" do
      expect { described_class.new(console(*answers)).create }.to raise_error(described_class::Refused).and not_change(User, :count)
    end
  end

  describe "a new password" do
    let(:laurin) { users.laurin }

    before { laurin.sessions.create! }

    it "replaces the old one and ends the sessions", :aggregate_failures do
      described_class.new(console("laurin@example.com", "long enough", "long enough")).change_password

      expect(laurin.reload.authenticate("long enough")).to be_truthy
      expect(laurin.sessions).to be_empty
    end

    it "changes nothing when it's refused", :aggregate_failures do
      [["laurin@example.com", "", ""], ["laurin@example.com", "short", "short"], ["nobody@example.com", "long enough"]].each do |answers|
        expect { described_class.new(console(*answers)).change_password }.to raise_error(described_class::Refused)
      end

      expect(laurin.reload.authenticate("password")).to be_truthy
      expect(laurin.sessions.count).to eq(1)
    end
  end

  it "needs a terminal" do
    allow(IO).to receive(:console).and_return(nil)

    expect { described_class.new }.to raise_error(described_class::Refused, /terminal/)
  end
end
