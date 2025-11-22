# Image to PDF Converter (Zig Learning Project)

A command-line tool written in Zig that converts images to PDF documents. This project is designed as a learning exercise to explore Zig programming.

## Status: Work in Progress

This is a minimal working implementation. Currently it:
- ✓ Loads images using zigimg
- ✓ Creates basic PDF structure
- ⚠️  Does NOT yet embed images in the PDF (next step)
- ⚠️  Generates placeholder PDFs for now

## Features (Planned)

- [x] Parse command-line arguments
- [x] Load images with zigimg
- [x] Generate basic PDF structure
- [ ] Embed images in PDF pages
- [ ] Preserve image dimensions
- [ ] Support multiple image formats (PNG, JPG, BMP, etc.)
- [ ] Add compression support
- [ ] Multi-page PDF support

## Prerequisites

- Zig 0.14.0 or later

## Building

```bash
# Fetch dependencies
zig build

# Build the executable
zig build

# Run the executable
zig build run -- input.png output.pdf
```

## Usage

```bash
./zig-out/bin/image-to-pdf <input-image> <output.pdf>
```

Example:
```bash
./zig-out/bin/image-to-pdf photo.png document.pdf
```

## Project Structure

```
image-to-pdf/
├── build.zig           # Build configuration
├── build.zig.zon       # Package dependencies
├── src/
│   ├── main.zig        # Entry point and CLI
│   ├── root.zig        # Library root
│   └── pdf/
│       └── writer.zig  # PDF generation logic
└── examples/           # Test images (add your own)
```

## Learning Resources

This project demonstrates several Zig concepts:

1. **Memory Management**: Using allocators (GeneralPurposeAllocator)
2. **Error Handling**: Zig's `!` error union type
3. **Defer Statements**: Automatic cleanup with `defer`
4. **Build System**: Zig's build.zig and package management
5. **C Interop**: Working with external libraries (zigimg)
6. **File I/O**: Reading images and writing PDFs
7. **String Formatting**: Using std.fmt for generating PDF content

## Dependencies

- [zigimg](https://github.com/zigimg/zigimg) - Pure Zig image decoder library

## Implementation Approach

This project takes the **minimal from-scratch** approach for PDF generation:
- No external PDF libraries
- Hand-crafted PDF structure
- Focus on understanding the PDF format
- Educational value over production readiness

### Next Steps for Implementation

1. Extract image pixel data from zigimg
2. Encode image data (RGB/RGBA → PDF format)
3. Create Image XObject in PDF
4. Reference image in page content stream
5. Calculate proper page dimensions from image size
6. Add optional compression (Flate/DCT)

## PDF Format References

- [PDF Reference 1.4](https://opensource.adobe.com/dc-acrobat-sdk-docs/pdfstandards/PDF32000_2008.pdf)
- Minimal PDF structure: Header → Objects → xref table → Trailer

## Testing

```bash
# Run tests
zig build test

# Run with a sample image
zig build run -- examples/test.png output.pdf
```

## Contributing

This is a learning project! Feel free to:
- Open issues for questions
- Submit PRs with improvements
- Share your own learning experiences

## License

MIT

## Acknowledgments

- Zig community for excellent documentation
- zigimg maintainers for the image library
