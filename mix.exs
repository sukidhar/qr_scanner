defmodule QrScanner.MixProject do
  use Mix.Project

  @version "0.1.0"
  @source_url "https://github.com/sukidhar/qr_scanner"

  def project do
    [
      app: :qr_scanner,
      version: @version,
      elixir: "~> 1.15",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      elixirc_paths: elixirc_paths(Mix.env()),
      description:
        "Fast QR code decoding from full page images (scans, photos) via the rxing Rust crate.",
      package: package(),
      docs: docs(),
      source_url: @source_url
    ]
  end

  def application, do: [extra_applications: [:logger]]

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp deps do
    [
      {:rustler_precompiled, "~> 0.8"},
      {:rustler, "~> 0.38", optional: true},
      {:eqrcode, "~> 0.3", only: :test},
      {:ex_doc, "~> 0.34", only: :dev, runtime: false}
    ]
  end

  defp package do
    [
      licenses: ["MIT"],
      links: %{"GitHub" => @source_url},
      files:
        ~w(lib native/qr_scanner/src native/qr_scanner/Cargo.toml native/qr_scanner/Cargo.lock
                native/qr_scanner/.cargo checksum-*.exs mix.exs README.md LICENSE CHANGELOG.md)
    ]
  end

  defp docs do
    [main: "readme", extras: ["README.md", "CHANGELOG.md"], source_ref: "v#{@version}"]
  end
end
