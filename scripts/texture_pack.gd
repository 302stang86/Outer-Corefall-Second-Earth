extends RefCounted
# Pictures the game builds or repaints while loading arrive uncompressed. This compresses the colour ones (one eighth of the memory).

# A colour picture built while the game loads, compressed if this computer can (one eighth of the memory).
static func colour(img: Image) -> ImageTexture:
	if img.get_width() >= 256 and img.get_width() % 4 == 0 and img.get_height() % 4 == 0 and not img.is_compressed() and RenderingServer.has_os_feature("s3tc"):
		if not img.has_mipmaps():
			img.generate_mipmaps()
		var small := img.duplicate() as Image
		if small.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_SRGB) == OK:
			return ImageTexture.create_from_image(small)
	return ImageTexture.create_from_image(img)
