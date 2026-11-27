defmodule QrScanner.Test.Render do
  @moduledoc false

  @doc """
  Draws QR codes onto a white 8-bit grayscale canvas.

  Each code is `{text, opts}`: `:module` (px per module), `:center` ({x, y}),
  `:angle` (degrees, clockwise), `:damage` ({row_range, col_range} of modules to
  paint white).
  """
  def canvas(width, height, codes) do
    codes = Enum.map(codes, &prepare/1)

    pixels =
      for y <- 0..(height - 1), x <- 0..(width - 1), into: <<>> do
        if Enum.any?(codes, &dark?(&1, x + 0.5, y + 0.5)), do: <<0>>, else: <<255>>
      end

    {pixels, width, height}
  end

  def code(text, opts \\ []),
    do: canvas(opts[:width] || 400, opts[:height] || 400, [{text, opts}])

  defp prepare({text, opts}) do
    %{matrix: matrix} = EQRCode.encode(text, opts[:ecc] || :q)
    n = tuple_size(matrix)
    module = opts[:module] || 6
    rad = (opts[:angle] || 0) * :math.pi() / 180
    {cx, cy} = opts[:center] || {200, 200}
    {rows, cols} = opts[:damage] || {nil, nil}

    %{
      matrix: matrix,
      n: n,
      module: module,
      cos: :math.cos(rad),
      sin: :math.sin(rad),
      cx: cx,
      cy: cy,
      half: n * module / 2,
      rows: rows,
      cols: cols
    }
  end

  defp dark?(c, x, y) do
    dx = x - c.cx
    dy = y - c.cy
    col = floor((dx * c.cos + dy * c.sin + c.half) / c.module)
    row = floor((-dx * c.sin + dy * c.cos + c.half) / c.module)

    row >= 0 and row < c.n and col >= 0 and col < c.n and
      elem(elem(c.matrix, row), col) == 1 and not damaged?(c, row, col)
  end

  defp damaged?(%{rows: nil}, _, _), do: false
  defp damaged?(c, row, col), do: row in c.rows and col in c.cols
end
