use std::collections::HashSet;

use rustler::{Binary, NifMap};
use rxing::common::HybridBinarizer;
use rxing::multi::MultipleBarcodeReader;
use rxing::qrcode::cpp_port::QrReader;
use rxing::{BarcodeFormat, BinaryBitmap, DecodeHints, Luma8Source};

mod atoms {
    rustler::atoms! {
        invalid_image,
        size_mismatch,
        invalid_dimensions,
    }
}

#[derive(NifMap)]
struct Code {
    text: String,
    // top-left, top-right, bottom-right, bottom-left in the symbol's own frame
    corners: Vec<(f64, f64)>,
}

#[rustler::nif(schedule = "DirtyCpu")]
fn decode(image: Binary) -> Result<Vec<Code>, rustler::Atom> {
    let img = image::load_from_memory(image.as_slice())
        .map_err(|_| atoms::invalid_image())?
        .into_luma8();
    let (w, h) = img.dimensions();
    Ok(decode_luma(img.as_raw(), w, h))
}

#[rustler::nif(schedule = "DirtyCpu")]
fn decode_gray(pixels: Binary, width: u32, height: u32) -> Result<Vec<Code>, rustler::Atom> {
    if width == 0 || height == 0 {
        return Err(atoms::invalid_dimensions());
    }
    if pixels.len() as u64 != width as u64 * height as u64 {
        return Err(atoms::size_mismatch());
    }
    Ok(decode_luma(pixels.as_slice(), width, height))
}

fn decode_luma(luma: &[u8], width: u32, height: u32) -> Vec<Code> {
    let codes = rxing_decode(luma, width, height, false);
    if codes.is_empty() {
        rxing_decode(luma, width, height, true)
    } else {
        codes
    }
}

fn rxing_decode(luma: &[u8], width: u32, height: u32, try_harder: bool) -> Vec<Code> {
    let Ok(source) = Luma8Source::new_with_slice(luma, width, height) else {
        return vec![];
    };
    let hints = DecodeHints {
        PossibleFormats: Some(HashSet::from([BarcodeFormat::QR_CODE])),
        TryHarder: Some(try_harder),
        ..Default::default()
    };
    let mut bitmap = BinaryBitmap::new(HybridBinarizer::new(source));

    QrReader
        .decode_multiple_with_hints(&mut bitmap, &hints)
        .unwrap_or_default()
        .into_iter()
        .filter(|r| r.getPoints().len() == 4)
        .map(|r| {
            // rxing orders the quad top-left, top-right, bottom-left, bottom-right
            let p = r.getPoints();
            Code {
                text: r.getText().to_string(),
                corners: [0, 1, 3, 2]
                    .iter()
                    .map(|&i| (p[i].x as f64, p[i].y as f64))
                    .collect(),
            }
        })
        .collect()
}

rustler::init!("Elixir.QrScanner.Native");
