# c4400-macos-scanner

Make the scanner of the HP Photosmart C4400 series (C4410, C4480, C4483 and relatives) work again on modern macOS (Apple Silicon, Sonoma, Sequoia, Tahoe).

Symptom this fixes: the printer shows up in System Settings, but Image Capture, Preview or "Scan" never find a scanner, even though the same device still scans fine on an old Mac.

This project is unofficial and is not affiliated with or endorsed by HP. "HP" and "Photosmart" are trademarks of their owner and are used here only to describe the supported device.

## How it works

Apple removed the old HP scanner plugin and HP never shipped an Apple Silicon one for this model. The scanner itself is fine. This project builds the open-source `hpaio` scanner backend from [HPLIP](https://developers.hp.com/hp-linux-imaging-and-printing) for macOS and registers it with [SANE](http://www.sane-project.org/). It scans over USB with `scanimage`. It does not provide printing.

## Install (Apple Silicon)

Needs [Homebrew](https://brew.sh).

```
curl -fsSL https://raw.githubusercontent.com/woutersf/c4400-macos-scanner/main/install.sh | bash
```

Everything goes under your Homebrew prefix. No sudo. The installer ends by listing detected scanners, for example:

```
device `hpaio:/usb/Photosmart_C4400_series?serial=XXXX' is a Hewlett-Packard Photosmart_C4400_series all-in-one
```

## Scan

```
git clone https://github.com/woutersf/c4400-macos-scanner.git
cd c4400-macos-scanner
./scan.sh page.png        # 300 dpi
./scan.sh page.png 600    # 600 dpi
```

Or directly: `scanimage -d 'hpaio:/usb/...' --resolution 300 --format=png -o page.png`.
For a window with buttons, `brew install xsane` and run `xsane`.

## Use it in Preview and Image Capture

Preview and Image Capture only list scanners that macOS itself knows, so SANE alone is not enough. [AirSane](https://github.com/SimulPiscator/AirSane) bridges the gap: it shares a SANE scanner on your Mac as a Bonjour (AirScan / eSCL) scanner, and macOS then lists it like a network scanner.

```
brew install cmake sane-backends jpeg libpng
git clone https://github.com/SimulPiscator/AirSane.git
mkdir AirSane-build && cd AirSane-build
cmake ../AirSane && make
./airsaned
```

If macOS asks whether `airsaned` may accept incoming connections, click Allow. Keep it running, then in Preview use **File > Import from Scanner...** (or open Image Capture):

![Preview menu showing Import from Hewlett-Packard Photosmart_C4400_series](docs/preview-menu.png)

![Preview importing a scan from the C4400](docs/preview-import.png)

To start `airsaned` automatically at login, see AirSane's [macOS instructions](https://github.com/SimulPiscator/AirSane/blob/master/README.macOS.md). The steps above run it as your user and need no sudo. Tested with AirSane built from its `master` branch (commit ac02199) on macOS 26.

## Build from source (also for Intel Macs)

```
git clone https://github.com/woutersf/c4400-macos-scanner.git
cd c4400-macos-scanner
./build.sh
```

`build.sh` downloads HPLIP 3.25.8 (checksum verified), applies `macos-hpaio.patch`, builds only the SANE backend, and installs it.
The patch stubs out the Orblite backend (unused by this model) because its headers do not compile on macOS.

## Limits

- Scanner only. Printing is not covered.
- Tested on a C4480 on macOS 26 (Tahoe), Apple Silicon. Other C4400 models use the same backend and should work.
- Glass scanning works. The memory card slot needs no software: macOS mounts it as a normal USB disk (tested with a 62 GB SD card, read OK).
- Brew upgrades of `libusb` that change its major version can require a rebuild.

## Uninstall

```
rm -rf "$(brew --prefix)/hplip" "$(brew --prefix)/etc/hp" "$(brew --prefix)"/lib/sane/libsane-hpaio*
```
and remove the `hpaio` line from `$(brew --prefix)/etc/sane.d/dll.conf`.

## License

HPLIP is licensed under GPL v2 or later (parts BSD and MIT), see `COPYING`. The patch and scripts here are released under the same terms. Source of the prebuilt binaries: HPLIP 3.25.8 plus `macos-hpaio.patch`, built with `build.sh`.
