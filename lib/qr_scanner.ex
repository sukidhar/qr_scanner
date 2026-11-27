defmodule QrScanner do
  @moduledoc """
  Decodes QR codes from full page images: scans, rendered PDF pages, phone photos.

  Decoding runs in a Rust NIF on a dirty CPU scheduler, using
  [rxing](https://github.com/rxing-core/rxing) (a port of ZXing / zxing-cpp) with
  [rqrr](https://github.com/WanzenBug/rqrr) as a fallback.

  Every function returns `{:ok, codes}` with one `QrScanner.Code` per QR code found
  (`{:ok, []}` if there are none), or `{:error, reason}` for unreadable input.

      iex> {:ok, [code]} = QrScanner.scan("page-03.png")
      iex> code.text
      "91GWPF-T6T000-001WT2"
      iex> code.rotation
      180
  """

  alias QrScanner.{Code, Native}

  @type result :: {:ok, [Code.t()]} | {:error, atom()}

  @doc """
  Reads an image file (PNG or JPEG) and decodes every QR code in it.

  Returns `{:error, posix}` (e.g. `:enoent`) if the file can't be read and
  `{:error, :invalid_image}` if it isn't a PNG or JPEG.
  """
  @spec scan(Path.t()) :: result()
  def scan(path) do
    with {:ok, bytes} <- File.read(path), do: decode(bytes)
  end

  @doc """
  Decodes QR codes from PNG or JPEG bytes.
  """
  @spec decode(binary()) :: result()
  def decode(image) when is_binary(image), do: image |> Native.decode() |> wrap()

  @doc """
  Decodes QR codes from a raw 8-bit grayscale buffer, one byte per pixel, row by row.

  This skips image decoding, e.g. for the output of `pdftoppm -gray` converted to
  raw pixels. Returns `{:error, :size_mismatch}` if `byte_size(pixels) != width * height`.
  """
  @spec decode_gray(binary(), pos_integer(), pos_integer()) :: result()
  def decode_gray(pixels, width, height)
      when is_binary(pixels) and is_integer(width) and is_integer(height) and width > 0 and
             height > 0 do
    pixels |> Native.decode_gray(width, height) |> wrap()
  end

  defp wrap({:ok, codes}), do: {:ok, Enum.map(codes, &Code.new/1)}
  defp wrap({:error, _} = error), do: error
end
