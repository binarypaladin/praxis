defmodule Praxis.MixProject do
  use Mix.Project

  def project do
    [
      app: :praxis,
      deps: deps(),
      description: "A hodgepodge toolkit of patterns, extensions, and conveniences.",
      elixir: "~> 1.20",
      elixirc_paths: elixirc_paths(Mix.env()),
      name: "Praxis",
      package: package(),
      source_url: "https://github.com/binarypaladin/praxis",
      start_permanent: Mix.env() == :prod,
      version: "0.1.2"
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:ecto, "~> 3.0"},
      {:ex_doc, "~> 0.38", only: :dev, runtime: false},
      {:quokka, "~> 2.13", only: [:dev, :test], runtime: false}
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp package do
    [
      licenses: ["MIT"],
      links: %{"GitHub" => "https://github.com/binarypaladin/praxis"}
    ]
  end
end
