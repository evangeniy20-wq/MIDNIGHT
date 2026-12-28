extends SceneTree
func _initialize():
	call_deferred("test")
func test():
	var d = load("res://Midnight.tscn").instantiate()
	root.add_child(d)
	d.set_physics_process(false)
	d.select_route(false,true)
	var c = d.city
	var failed = 0
	var count = 0
	var far = 0
	for edge in c.roads:
		var len_m = edge[0].distance_to(edge[1])
		for j in ceili(len_m/4.):
			var p = edge[0].lerp(edge[1],j*4./len_m)
			var n = c.nearest(p)
			if n[0]>-edge[2]+.01: failed+=1
			count+=1
	print("route samples ",count," missing ",failed)
	for sign_turn in [1,-1]:
		d.reset_car()
		var turning = false
		for i in 720:
			var steer = 0.
			if c.pos.y < (408. if sign_turn==1 else 406.) and not turning:
				turning=true
			if turning and d.yaw*sign_turn<1.32: steer = sign_turn

			d.drive(1./60.,d.speed<6.,false,false,steer)
			d.position_car()
			if i%120==0: await process_frame
		print("destination ", c.pos, " ", c.street)
		if c.street!="Кутузовский проезд":failed+=1
	for j in [Vector2(350.,-420.), Vector2(1570.,3822.),Vector2(-440.,1020.),Vector2(-2010.,-210.),Vector2(778.,45.)]:
		c.pos=j
		d.position_car()
		far=maxi(far,c.active.size())
		await process_frame
	print("Max tiles ",far," errors ",failed)
	quit(mini(255,failed))
