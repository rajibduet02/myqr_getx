# AttoQR SVG assets
Original vector recreations of the UI mockups, not pixel-exact extractions. All SVGs use paths and shapes, no embedded raster images.

Icons: 24x24 viewBox, orange/navy/white variants. Graphics: scanner frame, scan/generate illustrations, decorative QR placeholder, header gradient and peach background. QR illustrations are decorative, not valid payment QR codes. Generate real QR data in the app.

Flutter: add flutter_svg with `flutter pub add flutter_svg`. Copy icons and graphics into assets/attoqr/. Register the desired directories in pubspec.yaml (each icon color subdirectory separately). Example: `SvgPicture.asset('assets/attoqr/icons/orange/scan.svg', width: 24, height: 24)`. Use ColorFilter.mode for recoloring monochrome icons if needed.
