Theme = Data.define(:name, :label, :hint, :color) do
  def self.all = Theme::ALL

  def self.default = all.first

  def self.find(name) = all.find { it.name == name } || default

  def dark? = name == "mocha"
end

# color is the --bg token: the browser and the manifest need it outside the stylesheet
Theme::ALL = [
  Theme.new(name: "mocha", label: "Mocha", hint: "Dark, for the gym", color: "#11111b"),
  Theme.new(name: "latte", label: "Latte", hint: "Light, for the desk or outdoors", color: "#dce0e8")
].freeze
