defmodule QrScanner.Native do
  @moduledoc false

  version = Mix.Project.config()[:version]

  use RustlerPrecompiled,
    otp_app: :qr_scanner,
    crate: "qr_scanner",
    base_url: "https://github.com/sukidhar/qr_scanner/releases/download/v#{version}",
    force_build:
      System.get_env("QR_SCANNER_BUILD") in ["1", "true"] or Mix.env() in [:dev, :test],
    mode: :release,
    version: version,
    nif_versions: ["2.15"],
    targets: ~w(
      aarch64-apple-darwin
      x86_64-apple-darwin
      aarch64-unknown-linux-gnu
      x86_64-unknown-linux-gnu
      aarch64-unknown-linux-musl
      x86_64-unknown-linux-musl
    )

  def decode(_image), do: :erlang.nif_error(:nif_not_loaded)
  def decode_gray(_pixels, _width, _height), do: :erlang.nif_error(:nif_not_loaded)
end
