extends RefCounted
# Split the original kit cell in its source coordinates. Preserve the lower
# striped plate while the receiver, magazine and barrel pivot together.
var mount
var head
var flame_mount
var flame_head

func _init(kit):
	var img=kit.get_image()
	if img.is_compressed():img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var cell=img.get_region(Rect2i(941,0,313,313))
	var plate=Image.create(313,313,false,Image.FORMAT_RGBA8)
	var upper=Image.create(313,313,false,Image.FORMAT_RGBA8)
	var silhouette=PackedVector2Array([Vector2(62,30),Vector2(269,30),Vector2(287,187),Vector2(213,194),Vector2(203,167),Vector2(181,160),Vector2(175,182),Vector2(171,271),Vector2(135,271),Vector2(132,175),Vector2(116,164),Vector2(78,152)])
	for y in 313:
		for x in 313:
			var pixel=cell.get_pixel(x,y)
			var pt=Vector2(x,y)
			if Geometry2D.is_point_in_polygon(pt,silhouette):
				upper.set_pixel(x,y,pixel)
			elif y>=157:
				plate.set_pixel(x,y,pixel)
	# Fill the occluded centre of the round base from its radial metal bands.
	for y in range(163,294):
		for x in range(61,247):
			var radial=Vector2((x-154)/92.0,(y-224)/61.0).length()
			if radial<=1 and plate.get_pixel(x,y).a<.2:
				plate.set_pixel(x,y,cell.get_pixel(154-int(89*radial),224))
	mount=ImageTexture.create_from_image(plate)
	head=ImageTexture.create_from_image(upper)

	split_flame(img.get_region(Rect2i(0,314,313,313)))

func split_flame(cell):
	# Trace the underside of the rotating manifold and its two hoses.
	var edge=PackedVector2Array([Vector2(0,0),Vector2(312,0),Vector2(312,197),
		Vector2(209,192),Vector2(195,186),Vector2(185,184),Vector2(184,204),
		Vector2(178,212),Vector2(177,285),Vector2(138,285),Vector2(137,213),
		Vector2(131,205),Vector2(130,185),Vector2(117,189),Vector2(105,192),Vector2(0,197)])
	var plate=Image.create(313,313,false,Image.FORMAT_RGBA8)
	var upper=Image.create(313,313,false,Image.FORMAT_RGBA8)
	for y in 313:
		for x in 313:
			var pt=Vector2(x,y)
			if Geometry2D.is_point_in_polygon(pt,edge):
				upper.set_pixel(x,y,cell.get_pixel(x,y))
			else:
				plate.set_pixel(x,y,cell.get_pixel(x,y))
	# Recover the metal under the nozzle from the exposed left half.
	for y in range(168,284):
		for x in range(78,239):
			var radius=Vector2(x-158,(y-225)*1.34).length()
			if radius<77 and plate.get_pixel(x,y).a<.3:
				plate.set_pixel(x,y,cell.get_pixel(158-maxi(23,roundi(radius)),225))
	plate.generate_mipmaps()
	upper.generate_mipmaps()
	flame_mount=ImageTexture.create_from_image(plate)
	flame_head=ImageTexture.create_from_image(upper)

func draw(c,p,dir,lv,kick,tint,flame=false):
	var factor=(1+.055*(lv-1))*(66.0 if flame else 64.0)/313
	var pivot=p+Vector2(0,5)
	c.draw_set_transform(pivot+Vector2(0,5),0,Vector2(1,.52))
	c.draw_circle(Vector2.ZERO,22,Color("09111385"))
	c.draw_set_transform(pivot,0,Vector2.ONE*factor)
	c.draw_texture(flame_mount if flame else mount,Vector2(-158,-221) if flame else Vector2(-154,-216),tint)
	c.draw_set_transform(pivot-dir*kick*29,dir.angle()-PI/2,Vector2.ONE*factor)
	c.draw_texture(flame_head if flame else head,Vector2(-158,-149) if flame else Vector2(-154,-143),tint)
	c.draw_set_transform(Vector2.ZERO)
