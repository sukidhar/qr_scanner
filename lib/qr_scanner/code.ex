defmodule QrScanner.Code do
  @moduledoc """
  A decoded QR code.

    * `:text` - the decoded payload.
    * `:corners` - `[top_left, top_right, bottom_right, bottom_left]` as `{x, y}` pixel
      coordinates. The order is in the symbol's own frame, so on an upside-down page
      `top_left` is near the bottom-right of the image.
    * `:angle` - direction of the symbol's top edge (top-left → top-right) in degrees,
      clockwise, in `(-180, 180]`. `0.0` means upright. Rotate the image by `-angle`
      to straighten it exactly.
    * `:rotation` - `:angle` snapped to the nearest quarter turn: `0`, `90`, `180` or
      `270`. The image content is turned this far clockwise; rotate it by `-rotation`
      (e.g. `magick -rotate -90`) to make it upright.
    * `:skew` - what is left after removing the quarter turn (`angle - rotation`,
      normalised to `[-45, 45]`), i.e. the small tilt of a scan or photo.
  """

  @type point :: {float(), float()}

  @type t :: %__MODULE__{
          text: String.t(),
          corners: [point()],
          angle: float(),
          rotation: 0 | 90 | 180 | 270,
          skew: float()
        }

  defstruct [:text, :corners, :angle, :rotation, :skew]

  @doc false
  def new(%{text: text, corners: [{x1, y1}, {x2, y2} | _] = corners}) do
    angle = normalize(:math.atan2(y2 - y1, x2 - x1) * 180 / :math.pi())
    rotation = rem(round(angle / 90) * 90 + 360, 360)

    %__MODULE__{
      text: text,
      corners: corners,
      angle: Float.round(angle, 2),
      rotation: rotation,
      skew: Float.round(normalize(angle - rotation), 2)
    }
  end

  defp normalize(deg) when deg > 180, do: normalize(deg - 360)
  defp normalize(deg) when deg <= -180, do: normalize(deg + 360)
  defp normalize(deg), do: deg
end
