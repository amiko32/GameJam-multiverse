extends RefCounted

const COAST = preload("res://assets/stage_ring/coast-bay.png")
const GARDEN = preload("res://assets/stage_ring/dojo-garden.png")

static func rect(im: Image, x: int, y: int, w: int, h: int, color: String) -> void:
	im.fill_rect(Rect2i(x,y,w,h).intersection(Rect2i(0,0,96,56)),Color(color))

static func make(slot: int) -> ImageTexture:
	var im := Image.create_empty(96,56,false,Image.FORMAT_RGB8)
	im.fill(Color("#172132"))
	match slot:
		0:
			rect(im,0,0,96,17,"#627e84")
			for i in 22:
				var h := 3+posmod(i*7,11)
				rect(im,i*5,17-h,6,h,"#405b50")
			rect(im,0,17,96,39,"#3f685e")
			for j in 9:
				rect(im,(j*29)%93,22+j*3,10,1,"#6d9481")
			for x in [0,77]:
				rect(im,x,33,20,23,"#475440")
				rect(im,x,32,20,3,"#8c9565")
			rect(im,0,37,96,4,"#7c8067")
			for x in range(2,96,10):
				rect(im,x,36,2,5,"#b8ad7e")
		1:
			for r in [Rect2i(6,5,84,44),Rect2i(14,13,20,11),Rect2i(62,13,20,11),Rect2i(37,31,22,9)]:
				rect(im,r.position.x,r.position.y,r.size.x,r.size.y,"#4a80a3")
				rect(im,r.position.x+2,r.position.y+2,r.size.x-4,r.size.y-4,"#172132")
			for x in range(10,88,6):
				rect(im,x,27,1,1,"#ecc988")
			rect(im,84,26,3,3,"#f3d8a1")
		2,3:
			var art: Texture2D = COAST if slot==2 else GARDEN
			var scenery := art.get_image()
			scenery.resize(96,33,Image.INTERPOLATE_NEAREST)
			im.blit_rect(scenery,Rect2i(0,0,96,33),Vector2i.ZERO)
			if slot==2:
				for y in range(33,56):
					var half := 6+(y-33)*2
					rect(im,0,y,96,1,"#a89c78")
					rect(im,52-half,y,half*2,1,"#424b59")
					rect(im,52-half,y,2,1,"#dfad87" if y%6<3 else "#ded6ad")
			else:
				rect(im,0,32,96,24,"#a19472")
				for y in range(35,56,7):
					rect(im,0,y,96,1,"#6e7764")
				for x in [12,40,77]:
					rect(im,x,32,1,24,"#778276")
		4:
			rect(im,0,0,96,56,"#477780")
			for island in [Vector3i(0,7,22),Vector3i(63,34,34),Vector3i(1,47,17)]:
				for j in 3:
					rect(im,island.x+j*2,island.y-j,island.z-j*3,9+j,"#829275" if j else "#b1b18c")
			for x in [14,61]:
				rect(im,x,12,9,2,"#b5c7bb")
				rect(im,x+2,11,5,1,"#d7d9be")
			rect(im,37,5,19,46,"#52656e")
			for y in range(8,50,7):
				rect(im,46,y,1,3,"#bdc5ac")
		5:
			rect(im,0,0,96,56,"#87aaa9")
			for cloud in [Vector2i(5,7),Vector2i(57,12)]:
				rect(im,cloud.x,cloud.y,16,3,"#d8d5b8")
				rect(im,cloud.x+4,cloud.y-2,8,3,"#d8d5b8")
			for y in range(40,56,5):
				rect(im,0,y,96,5,"#895748")
				for x in range(-5,96,10):
					rect(im,x+((y-40)%2)*5,y,9,4,"#bf8462")
			rect(im,72,27,11,13,"#567c60")
			rect(im,70,24,15,4,"#809e76")
			for x in [11,19,27]:
				rect(im,x,24,7,6,"#af7758")
				rect(im,x+1,24,5,1,"#d5ae76")
	return ImageTexture.create_from_image(im)
