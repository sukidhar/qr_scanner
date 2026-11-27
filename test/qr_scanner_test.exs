defmodule QrScannerTest do
  use ExUnit.Case, async: true

  alias QrScanner.Test.Render

  @code "91GWPF-T6T000-001WT2"
  @fixtures Path.expand("fixtures", __DIR__)

  defp decode({pixels, w, h}), do: QrScanner.decode_gray(pixels, w, h)

  describe "decode_gray/3" do
    for turn <- [0, 90, 180, 270] do
      test "reports a #{turn}° turn" do
        assert {:ok, [code]} = decode(Render.code(@code, angle: unquote(turn)))
        assert code.text == @code
        assert code.rotation == unquote(turn)
        assert abs(code.skew) < 1
      end
    end

    test "corners run top-left, top-right, bottom-right, bottom-left in the symbol frame" do
      # upside down: the symbol's top-left is the image's bottom-right
      assert {:ok, [%{corners: [tl, tr, br, bl]}]} = decode(Render.code(@code, angle: 180))
      assert elem(tl, 0) > elem(tr, 0) and elem(tl, 1) > elem(bl, 1)
      assert elem(br, 0) < elem(bl, 0) and elem(br, 1) < elem(tr, 1)
    end

    test "reads a small, off-centre code tilted like a phone photo" do
      for angle <- [-20, 13, 107, 200] do
        canvas = Render.canvas(900, 700, [{@code, module: 3, center: {170, 560}, angle: angle}])
        assert {:ok, [code]} = decode(canvas)
        assert code.text == @code
        assert abs(code.angle - normalize(angle)) < 2
      end
    end

    test "survives damage within the error correction budget" do
      damaged = Render.code(@code, angle: 90, damage: {12..17, 12..17})
      assert {:ok, [%{text: @code, rotation: 90}]} = decode(damaged)
    end

    test "finds every code in the image" do
      canvas =
        Render.canvas(700, 400, [
          {"LEFT-1", center: {170, 200}},
          {"RIGHT-2", center: {520, 200}, angle: 180}
        ])

      assert {:ok, codes} = decode(canvas)

      assert codes |> Enum.map(&{&1.text, &1.rotation}) |> Enum.sort() == [
               {"LEFT-1", 0},
               {"RIGHT-2", 180}
             ]
    end

    test "returns an empty list when there is no code" do
      assert {:ok, []} = QrScanner.decode_gray(:binary.copy(<<255>>, 200 * 100), 200, 100)
    end

    test "rejects a buffer whose size doesn't match" do
      assert {:error, :size_mismatch} = QrScanner.decode_gray(<<0, 0, 0>>, 2, 2)
    end
  end

  describe "decode/1 and scan/1" do
    test "decode/1 reads PNG bytes" do
      png = @code |> EQRCode.encode(:q) |> EQRCode.png(width: 300)
      assert {:ok, [%{text: @code, rotation: 0}]} = QrScanner.decode(png)
    end

    test "scan/1 reads a rotated JPEG photo-like file" do
      assert {:ok, [code]} = QrScanner.scan(Path.join(@fixtures, "tilted_page.jpg"))
      assert code.text == @code
      assert code.rotation == 90
      assert_in_delta code.skew, 8, 2
    end

    test "scan/1 passes file errors through" do
      assert {:error, :enoent} = QrScanner.scan(Path.join(@fixtures, "missing.png"))
    end

    test "decode/1 rejects non-image bytes" do
      assert {:error, :invalid_image} = QrScanner.decode("not an image")
    end
  end

  defp normalize(deg) when deg > 180, do: deg - 360
  defp normalize(deg), do: deg
end
