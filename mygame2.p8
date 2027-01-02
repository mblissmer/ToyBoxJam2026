pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
--startup
--ideas--
--DONE	you can grab boxes as fast as your keyboard will let you move
--DONE trains are randomized, they follow whatever track they're on until their stop, where they'll wait X seconds before leaving
--DONE you have to fill the colored carts with the correct color
--DONE you get a percentage complete after X trains go by
--DONE you have to get above X percent to clear the level
--DONE there are only X slots to store stuff on each track, so you can't just load infinite boxes on all tracks and relax
--pick up boxes from slots not just from base? that way you can fix mistakes?
--if you fail, you can quit or retry the level
--if you win, camera wooshes over to lvl_transition, and you raise onto the new box loader spot
function _init()
	state="menu"
	trains={}
	anims={
		idle={
			frames={9,10},
			speed=10
		},
		leave={
			frames={11,12,13},
			speed=1
		},
		arrive={
			frames={13,12,11},
			speed=1
		}
	}
	
	--color_hub = the base where you pick up a colored box
	--dock(s) = the spots where you drop off boxes for trains
	debug1=""
	debug2=""
	debug3=""
	levels={
		{30,"r"},
		{30,"r",140,"b",140,"g"},
		{9,"rg"},
		{9,"rg",30,"gb"},
		{9,"rgb",30,"ggb"},
		{30,"rrr",30,"bbb",30,"ggg"},
		{30,"rrbb",50,"bbgg",50,"ggrr",50,"r",50,"bbg"},
		{30,"rbg",30,"rbg",30,"rbg",30,"rbg",30,"rbg",30,"rbg"},
	}
	current_level=1
	
	level_score=0
	total_score=0
	hi_score=0
	camera_pos={
		old_pos={x=0,y=0},
		new_pos={x=0,y=0},
		cur_pos={x=0,y=0},
		ticks=0,
		move_duration=30,
		move_pct=0
		}
	music(0)
end

function _update()
	if state=="menu" then
		update_menu()
	elseif state=="game" then
		update_game()
	elseif state=="lvl_transition" then
		update_level_transition()
	end
end

function _draw()
	if state=="menu" then
		draw_menu()
	elseif state=="game" then
		draw_game()
	elseif state=="lvl_transition" then
		draw_level_transition()
	end
	print(debug1,base_pxl_to_camera_pxl(0,"x"),base_pxl_to_camera_pxl(0,"y"),7)
	print(debug2,base_pxl_to_camera_pxl(0,"x"),base_pxl_to_camera_pxl(8,"y"),7)
	print(debug3,base_pxl_to_camera_pxl(0,"x"),base_pxl_to_camera_pxl(16,"y"),7)
end

-->8
--functions
function easeinoutquad(coords,dx,sp)
	local t=dx/sp
	local p=0
	if(t<.5) then
		p=t*t*2
	else
		t-=1
		p=1-t*t*2
	end
	local full_dist=coords.new-coords.old
	local this_dist=full_dist*p
	return coords.old + this_dist
end

function easeinquad(coords,dx,sp)
	local t=dx/sp
	local p=t*t
	local full_dist=coords.new-coords.old
	local this_dist=full_dist*p
	return coords.old + this_dist
end

function scrposx_t(i)
	return (i\8)-(camera_pos.cur_pos.x\8)
end
function scrposy_t(i)
	return (i\8)-(camera_pos.cur_pos.y\8)
end

function scrposx(i)
	return (i)-(camera_pos.cur_pos.x)
end
function scrposy(i)
	return (i)-(camera_pos.cur_pos.y)
end

function base_pxl_to_camera_pxl(i,axis)
	if axis=="x" then
		return (i)+(camera_pos.cur_pos.x)
	elseif axis=="y" then
		return (i)+(camera_pos.cur_pos.y)
	end
end
function base_pxl_to_camera_tile(i,axis)
	if axis=="x" then
		return (i\8)+(camera_pos.cur_pos.x\8)
	elseif axis=="y" then
		return (i\8)+(camera_pos.cur_pos.y\8)
	end
end

-->8
--game routines
function update_game()
	check_spawn_times()
	player_input()
	update_player()
	update_trains() 
	update_color_dock()
	if level_ready_to_end==true and #trains==0 then
		if current_level==#levels then
			total_score+=level_score
			if total_score>hi_score then
				hi_score=total_score
			end
			state="menu"
			return
		end
		state="lvl_transition"
		set_player_state("leave")
		init_level_transition()
	end
end

function draw_game()
	cls()
	map()
	--camera() -- set the camera back to 0 so sprite positioning works
	replace_backgrounds()
	draw_docks()
	draw_trains()
	draw_player()
	draw_color_dock()
	print_message()
	--print("score: " .. level_score,base_pxl_to_camera_pxl(0,"x"),base_pxl_to_camera_pxl(120,"y"),7)
	--camera(camera_pos.cur_pos.x,camera_pos.cur_pos.y) --put the camera where it should be
end

function new_level_setup()
	color_hub={
		order="rgb",
		r_pos={old=0,cur=0,new=0},
		g_pos={old=0,cur=0,new=0},
		b_pos={old=0,cur=0,new=0},
		y=0,
		ticks=0,
		speed=5
	}
	train_spawn_timer=0
	train_sequence=1
	level_ready_to_end=false
	find_spots()
end

-- local controls2="grab/place boxes with ❎"
-- local controls3="move with ⬆️/⬇️"
-- local controls4="change selected box with ⬅️/➡️ "

function print_message()
	local messages={}
	local y_vals={}
	if current_level==1 then
		messages[1]="give the red box"
		y_vals[1]=90
		messages[2]="to the red train"
		y_vals[2]=100
	elseif current_level==2 then
		messages[1]="here come more colors!"
		y_vals[1]=90
		messages[2]="change colors with ⬅️/➡️"
		y_vals[2]=100
	elseif current_level==3 then
		messages[1]="color order doesn't matter"
		y_vals[1]=90
	elseif current_level==4 then
		messages[1]="alright let's have some fun"
		y_vals[1]=90
	end
	if messages!=nil then
		for i=1,#messages do
			local x_val=base_pxl_to_camera_pxl(64-(#messages[i]*2),"x")
			local y_val=base_pxl_to_camera_pxl(y_vals[i],"y")
			print(messages[i],x_val,y_val,7)
		end
	end
end

function replace_backgrounds()
	for spot in all(move_spots) do
		--pal(0,1)
		palt(0,false)
		spr(0,spot.x*8,spot.y*8) --black background
		--pal()
		palt()
		sspr(64,16,8,2,spot.x*8,spot.y*8+3) --build platform from parts of sprite
		sspr(64,19,8,1,spot.x*8,spot.y*8+5)
		sspr(64,22,8,2,spot.x*8,spot.y*8+6)
	end

end

function draw_docks()
	for i=2,#move_spots do
		for j=1,#move_spots[i].dock do
			local spot_x=move_spots[i].x*8
			local spot_y=move_spots[i].y*8
			spr(22,spot_x-(8*j),spot_y)
			if move_spots[i].dock[j]!="" then
				change_color(move_spots[i].dock[j])
				spr(25,spot_x-(8*j),spot_y)
				pal()
			--else
				--rect(spot_x-(8*j)+2,spot_y+2,spot_x-(8*j)+6,spot_y+6,5)
				
			end
		end
	end
end

function update_color_dock()
	if color_hub.ticks > color_hub.speed then 
		if color_hub.r_pos.new!=0 then
			color_hub.r_pos.cur=color_hub.r_pos.new
		end
		if color_hub.b_pos.new!=0 then
			color_hub.b_pos.cur=color_hub.b_pos.new
		end
		if color_hub.g_pos.new!=0 then
			color_hub.g_pos.cur=color_hub.g_pos.new
		end
		return
	end
	if color_hub.r_pos.new==0 and color_hub.b_pos.new==0 and color_hub.g_pos.new==0 then return end
	color_hub.ticks+=1
	color_hub.r_pos.cur=flr(easeinoutquad(color_hub.r_pos,color_hub.ticks,color_hub.speed))
	color_hub.b_pos.cur=flr(easeinoutquad(color_hub.b_pos,color_hub.ticks,color_hub.speed))
	color_hub.g_pos.cur=flr(easeinoutquad(color_hub.g_pos,color_hub.ticks,color_hub.speed))
end

function draw_color_dock()

	for i=1,#color_hub.order do
		change_color(sub(color_hub.order,i,i))
		if color_hub.order[i]=="r" then
			spr(25,color_hub.r_pos.cur,color_hub.y)
		elseif color_hub.order[i]=="g" then
			spr(25,color_hub.g_pos.cur,color_hub.y)
		elseif color_hub.order[i]=="b" then
			spr(25,color_hub.b_pos.cur,color_hub.y)
		end
		pal()
	end

	-- if move_spots==nil or #move_spots==0 then return end
	-- local color_hub_location=move_spots[1]
	-- for i=1,#color_hub.order do
	-- 	change_color(sub(color_hub.order,i,i))
	-- 	spr(25,color_hub_location.x*8-(8*i),color_hub_location.y*8)
	-- 	pal()
	-- end
	
end

function change_color(color)
	if color=="r" then
		pal(6,8)
		--pal(7,8)
		pal(13,2)
		pal(5,2)
	elseif color=="g" then
		pal(6,11)
		--pal(7,11)
		pal(13,3)
		pal(5,3)
	elseif color=="b" then
		pal(6,12)
		--pal(7,12)
		pal(13,1)
		pal(5,1)
	end
end

function find_spots()
	move_spots={}
	train_starts={}

	for y=0,127,8 do
		for x=0,127,8 do
			local raw_tile_x=base_pxl_to_camera_tile(x,"x") --base plus offset
			local raw_tile_y=base_pxl_to_camera_tile(y,"y")
			if mget(raw_tile_x,raw_tile_y)==40 then
				local new_pos={x=raw_tile_x,y=raw_tile_y,dock={"","","",""}}
				add(move_spots,new_pos)
			end
			if x==0 or y==0 then
				local train_start_mget=mget(raw_tile_x,raw_tile_y)
				if fget(train_start_mget,4) then
					local new_pos={x=raw_tile_x,y=raw_tile_y,mget=train_start_mget}
					add(train_starts,new_pos)
				end
			end
			if fget(mget(raw_tile_x,raw_tile_y),5) then
				colors_spot={x=raw_tile_x,y=raw_tile_y}
			end
		end
	end
	color_hub.y=move_spots[1].y*8
	for i=1,#color_hub.order do
		if color_hub.order[i]=="r" then
			color_hub.r_pos.old=move_spots[1].x*8-(8*i)
			color_hub.r_pos.cur=color_hub.r_pos.old
		elseif color_hub.order[i]=="g" then
			color_hub.g_pos.old=move_spots[1].x*8-(8*i)
			color_hub.g_pos.cur=color_hub.g_pos.old
		elseif color_hub.order[i]=="b" then
			color_hub.b_pos.old=move_spots[1].x*8-(8*i)
			color_hub.b_pos.cur=color_hub.b_pos.old
		end
	end
end

function check_spawn_times()
	if train_sequence>#levels[current_level] then
		level_ready_to_end=true
		return
	end
	local timer=levels[current_level][train_sequence]
	train_spawn_timer+=1
	if train_spawn_timer>=timer then
		train_spawn_timer=0
		add_train(levels[current_level][train_sequence+1])
		train_sequence+=2
	end
end

function rotate_dock(dir)
	if dir==⬅️ then 
		color_hub.order=sub(color_hub.order,3) .. sub(color_hub.order,1,2)
	elseif dir==➡️ then 
		color_hub.order=sub(color_hub.order,2) .. sub(color_hub.order,1,1)
	end
	if move_spots==nil or #move_spots==0 then return end
	local color_hub_location=move_spots[1]
	for i=1,#color_hub.order do
		if color_hub.order[i]=="r" then
			color_hub.r_pos.new=color_hub_location.x*8-(8*i)
			color_hub.r_pos.old=color_hub.r_pos.cur
		elseif color_hub.order[i]=="g" then
			color_hub.g_pos.new=color_hub_location.x*8-(8*i)
			color_hub.g_pos.old=color_hub.g_pos.cur
		elseif color_hub.order[i]=="b" then
			color_hub.b_pos.new=color_hub_location.x*8-(8*i)
			color_hub.b_pos.old=color_hub.b_pos.cur
		end
	end
	color_hub.ticks=0
end

-->8
--menu routines
function update_menu()
	if btnp(❎) then
		music(-1,300)
		state="game"
		camera(camera_pos.cur_pos.x,camera_pos.cur_pos.y)
		new_level_setup()
		create_player()
	end
end

function draw_menu()
	cls()
	camera()
	-- to center text: 64-(#text_string*2)
	local first_text="Untitled Train Game"
	local second_text="press ❎ to start"
	print("\f7\^o520" .. first_text,66-(#first_text*2),40,7) -- custom offset due to shadow on text
	print(second_text,64-(#second_text*2),50,7)
	local controls1="controls"
	local controls2="grab/place boxes with ❎"
	local controls3="move with ⬆️/⬇️"
	local controls4="change selected box with ⬅️/➡️ "
	print("\f7\^u" .. controls1,64-(#controls1*2),80,7)
	print(controls2,64-(#controls2*2),90,7)
	print(controls3,64-(#controls3*2),100,7)
	print(controls4,64-(#controls4*2),110,7)
	if hi_score>0 then
		local hi_score_text="hi score: " .. hi_score
		print("\f7\^w\^t" .. hi_score_text,44-(#hi_score_text*2),10,7)
	end
end

-->8
--transition routines
function init_level_transition()
	
	lt={
		box1_x1={old=64,cur=0,new=10},
		box2_x1={old=64,cur=0,new=11},

		box1_y1={old=64,cur=0,new=32},
		box2_y1={old=64,cur=0,new=33},

		box1_x2={old=64,cur=0,new=118},
		box2_x2={old=64,cur=0,new=117},

		box1_y2={old=64,cur=0,new=96},
		box2_y2={old=64,cur=0,new=95},

		box_duration=20,
		win=false,
		car_count=0,
		level_result_line="level " .. current_level,
		level_score_line="score: " .. level_score .. "/",
		total_score_line="total: ",
		next_level_line="press ❎ to ",
		next_level_timer=0,
		state="opening" -- opening, waiting, closing, loading
	}

	for entry in all(levels[current_level]) do
		if type(entry)=="string" then
			lt.car_count+=#entry
		end
	end

	lt.level_score_line=lt.level_score_line .. lt.car_count

	local score_pct=level_score/lt.car_count
	if score_pct>=0.6 then
		lt.level_result_line=lt.level_result_line .. " complete!"
		lt.next_level_line=lt.next_level_line .. "continue"
		lt.win=true
		total_score+=level_score
	else
		lt.level_result_line=lt.level_result_line .. " failed!"
		lt.next_level_line=lt.next_level_line .. "retry"
		lt.win=false
	end

	lt.total_score_line=lt.total_score_line .. total_score
end

function update_level_transition()

	if lt.state=="done" then
		new_level_setup()
		create_player()
		state="game"
		return
	end

	if lt.state=="waiting" then
		if btnp(❎) then	
			lt.state="closing" 
			lt.next_level_timer=0
		end
		return
	end

	if lt.state=="opening" and lt.next_level_timer>lt.box_duration then
		lt.state="waiting"
		lt.next_level_timer=0
		return
	end

	if lt.state=="closing" and lt.next_level_timer>lt.box_duration then
		if lt.win then 
			lt.state="loading"
			lt.next_level_timer=0
			camera_pos.old_pos.x=camera_pos.cur_pos.x
			camera_pos.old_pos.y=camera_pos.cur_pos.y
			camera_pos.new_pos.x+=129
			camera_pos.new_pos.y=0
			if camera_pos.new_pos.x>16384 then
				camera_pos.new_pos.x=0
				camera_pos.new_pos.y+=129
			end
			camera_pos.ticks=0
		else 
			lt.state="done"
		end
		return
	end

	if lt.state=="loading" and lt.next_level_timer>lt.box_duration then
		if lt.win then
			current_level+=1
		end
		level_score=0
		level_ready_to_end=false
		train_spawn_timer=0
		train_sequence=1
		trains={}
		lt.state="done"
		find_spots()
		return
	end

	local current_anim=anims[player.state]
	
	if player.ticks>=current_anim.speed then 
		player.ticks=0
		player.frame_idx+=1
		if player.frame_idx>#current_anim.frames then
			if player.state=="leave" then
				player.pos=player.next_pos
				player.next_pos=0
				set_player_state("arrive")
   			end
  		end
	else player.ticks+=1
 	end

	lt.next_level_timer+=1
	local dx=lt.next_level_timer
	local sp=lt.box_duration
	if lt.state=="opening" then 
		lt.box1_x1.cur=flr(easeinoutquad(lt.box1_x1,dx,sp))
		lt.box1_x2.cur=flr(easeinoutquad(lt.box1_x2,dx,sp))
		lt.box1_y1.cur=flr(easeinoutquad(lt.box1_y1,dx,sp))
		lt.box1_y2.cur=flr(easeinoutquad(lt.box1_y2,dx,sp))

		lt.box2_x1.cur=flr(easeinoutquad(lt.box2_x1,dx,sp))
		lt.box2_x2.cur=flr(easeinoutquad(lt.box2_x2,dx,sp))
		lt.box2_y1.cur=flr(easeinoutquad(lt.box2_y1,dx,sp))
		lt.box2_y2.cur=flr(easeinoutquad(lt.box2_y2,dx,sp))
	elseif lt.state=="closing" then
		lt.box1_x1.cur=flr(easeinoutquad({
			old=lt.box1_x1.new,
			cur=lt.box1_x1.cur,
			new=lt.box1_x1.old},
			dx,sp))
		lt.box1_x2.cur=flr(easeinoutquad({
			old=lt.box1_x2.new,
			cur=lt.box1_x2.cur,
			new=lt.box1_x2.old},
			dx,sp))
		lt.box1_y1.cur=flr(easeinoutquad({
			old=lt.box1_y1.new,
			cur=lt.box1_y1.cur,
			new=lt.box1_y1.old},
			dx,sp))
		lt.box1_y2.cur=flr(easeinoutquad({
			old=lt.box1_y2.new,
			cur=lt.box1_y2.cur,
			new=lt.box1_y2.old},
			dx,sp))

		lt.box2_x1.cur=flr(easeinoutquad({
			old=lt.box2_x1.new,
			cur=lt.box2_x1.cur,
			new=lt.box2_x1.old},
			dx,sp))
		lt.box2_x2.cur=flr(easeinoutquad({
			old=lt.box2_x2.new,
			cur=lt.box2_x2.cur,
			new=lt.box2_x2.old},
			dx,sp))
		lt.box2_y1.cur=flr(easeinoutquad({
			old=lt.box2_y1.new,
			cur=lt.box2_y1.cur,
			new=lt.box2_y1.old},
			dx,sp))
		lt.box2_y2.cur=flr(easeinoutquad({
			old=lt.box2_y2.new,
			cur=lt.box2_y2.cur,
			new=lt.box2_y2.old},
			dx,sp))
	elseif lt.state=="loading" then
		camera_pos.cur_pos.x=flr(easeinoutquad({
			old=camera_pos.old_pos.x,
			cur=camera_pos.cur_pos.x,
			new=camera_pos.new_pos.x},
			dx,sp))
		camera_pos.cur_pos.y=flr(easeinoutquad({
			old=camera_pos.old_pos.y,
			cur=camera_pos.cur_pos.y,
			new=camera_pos.new_pos.y},
			dx,sp))
		camera(camera_pos.cur_pos.x,camera_pos.cur_pos.y)
	end
end

function draw_level_transition()
	cls()
	map()
	replace_backgrounds()
	draw_docks()
	draw_player()
	draw_color_dock()
	if lt.state!="loading" then
		rectfill(
			base_pxl_to_camera_pxl(lt.box1_x1.cur,"x"),
			base_pxl_to_camera_pxl(lt.box1_y1.cur,"y"),
			base_pxl_to_camera_pxl(lt.box1_x2.cur,"x"),
			base_pxl_to_camera_pxl(lt.box1_y2.cur,"y"),
			7)
		rectfill(
			base_pxl_to_camera_pxl(lt.box2_x1.cur,"x"),
			base_pxl_to_camera_pxl(lt.box2_y1.cur,"y"),
			base_pxl_to_camera_pxl(lt.box2_x2.cur,"x"),
			base_pxl_to_camera_pxl(lt.box2_y2.cur,"y"),
			5)
		if lt.state=="waiting" then
			local upper_x=base_pxl_to_camera_pxl(64-(#lt.level_result_line*2),"x")
			local first_x=base_pxl_to_camera_pxl(64-(#lt.level_score_line*2),"x")
			local second_x=base_pxl_to_camera_pxl(64-(#lt.total_score_line*2),"x")
			local third_x=base_pxl_to_camera_pxl(64-(#lt.next_level_line*2),"x")
			print(lt.level_result_line,upper_x,base_pxl_to_camera_pxl(44,"y"),7)
			print(lt.level_score_line,first_x,base_pxl_to_camera_pxl(56,"y"),7)
			print(lt.total_score_line,second_x,base_pxl_to_camera_pxl(64,"y"),7)
			print(lt.next_level_line,third_x,base_pxl_to_camera_pxl(76,"y"),7)
		end
	end
end

-->8
--trains
function add_train(colors)
	local start_pos=rnd(train_starts)
	local train={
			speed=1,
			w=8,
			x=start_pos.x*8,
			y=start_pos.y*8,
			dir_x=1,
			dir_y=0,
			cars={},
			at_dock=false,
			which_dock=0,
			car_being_checked=0,
			checking_timer=0,
			time_per_car=30
		}
	if start_pos.mget==1 then
		train.dir_x=1
		train.dir_y=0
	elseif start_pos.mget==17 then
		train.dir_x=0
		train.dir_y=1
	end
	for color in all(colors) do
		add_cars(train,color)
	end
	add(trains,train)
end

function add_cars(train,color)
	local car_count=#train.cars
	local last_car_x=train.x-(car_count*8)
	local car={
		color=color,
		full=false,
		x=last_car_x-8,
		y=train.y,
		dir_x=1,
		dir_y=0
	}
	if train.dir_x==1 then
		car.x=train.x-(car_count*8)-8
		car.y=train.y
	elseif train.dir_y==1 then
		car.x=train.x
		car.y=train.y-(car_count*8)
	end
	add(train.cars,car)
end

function check_train_off_screen(train)
	 local train_off_screen=true
	 for car in all(train.cars) do
		local carx=scrposx(car.x)
		local cary=scrposy(car.y)
		if carx<128 and cary<128 then
			train_off_screen=false
			break
		end
	end
	if train_off_screen then
		add_to_score(train)
		del(trains,train)
	end
end

function add_to_score(train)
	for car in all(train.cars) do
		if car.full then
			level_score+=1
		end
	end
end

function update_car_direction(car)
	local cur_map_spr=mget(
		car.x/8,
		car.y/8
	)

	--going right
	if car.dir_x==1 and car.dir_y==0 then
		if cur_map_spr==2 or cur_map_spr==4 then
			car.dir_x=0
			car.dir_y=1
		elseif cur_map_spr==18 or cur_map_spr==20 then
			car.dir_x=0
			car.dir_y=-1
		end

	--going left
	elseif car.dir_x==-1 and car.dir_y==0 then
		if cur_map_spr==2 or cur_map_spr==3 then
			car.dir_x=0
			car.dir_y=1
		elseif cur_map_spr==18 or cur_map_spr==19 then
			car.dir_x=0
			car.dir_y=-1
		end
	
	--going up
	elseif car.dir_x==0 and car.dir_y==-1 then
		if cur_map_spr==2 or cur_map_spr==3 then
			car.dir_x=1
			car.dir_y=0
		elseif cur_map_spr==4 then
			car.dir_x=-1
			car.dir_y=0
		end

	-- going down
	elseif car.dir_x==0 and car.dir_y==1 then
		if cur_map_spr==18 or cur_map_spr==19 then
			car.dir_x=1
			car.dir_y=0
		elseif cur_map_spr==20 then
			car.dir_x=-1
			car.dir_y=0
		end
	end

end

function check_train_engine_location(train)
	local trainx=train.x/8
	local trainy=train.y/8
	local spot_below_engine=mget(trainx,trainy+1)
	m1=trainx
	m2=trainy
	mbb=train
	m3=spot_below_engine
	-- if current_level>1 then stop() end
	if spot_below_engine==40 then
		train.at_dock=true
		train.checking_timer=0
		find_this_train_dock(train)
	end
end

function find_this_train_dock(train)
	local trainx=train.x\8
	local trainy=train.y\8
	for i=2,#move_spots do
		if move_spots[i].x==trainx and move_spots[i].y==trainy+1 then
			train.which_dock=i
			return
		end
	end
end

function move_cars(train)
	for car in all(train.cars) do
		car.x+=(car.dir_x*train.speed)
		car.y+=(car.dir_y*train.speed)
		if (car.x % 8)==0 and (car.y % 8)==0 then
			update_car_direction(car)
		end
	end
end

function update_trains()
	for train in all(trains) do
		if train.at_dock==true then
			check_dock(train)
			goto continue
		end
		move_cars(train)
		train.x+=(train.dir_x*train.speed)
		train.y+=(train.dir_y*train.speed)
		if (train.x % 8)==0 and (train.y % 8)==0 then
			update_car_direction(train)
			check_train_engine_location(train)
		end
		check_train_off_screen(train)
		::continue::
	end
end

function check_dock(train)
	if train.checking_timer<train.time_per_car then
		train.checking_timer+=1
		return
	end
	train.car_being_checked+=1
	if train.car_being_checked>#train.cars then
		train.at_dock=false
		--TODO Add one last check. All train cars against all dock spots
		return
	end
	for i=#move_spots[train.which_dock].dock, 1, -1 do
		if train.cars[train.car_being_checked].color==move_spots[train.which_dock].dock[i] then
			train.cars[train.car_being_checked].full=true
			move_spots[train.which_dock].dock[i]=""
			break
		end
	end
	train.checking_timer=0
end

function draw_trains()
	for train in all(trains) do
		if train.dir_x==1 then
			spr(5,train.x,train.y) --right
		elseif train.dir_x==-1 then
			spr(5,train.x,train.y,1,1,true,false) --left
		elseif train.dir_y==1 then
			spr(6,train.x,train.y,1,1,true,true) --down
		elseif train.dir_y==-1 then
			spr(6,train.x,train.y) --up
		end
		for car in all(train.cars) do
			change_color(car.color)	
			if car.dir_x!=0 then
				if car.full then spr(23,car.x,car.y-4) end
				spr(7,car.x,car.y)
			elseif car.dir_y==1 then
				if car.full then spr(24,car.x+4,car.y,1,1,true,true) end
				spr(8,car.x,car.y,1,1,true,true)
			elseif car.dir_y==-1 then
				if car.full then spr(24,car.x-4,car.y) end
				spr(8,car.x,car.y)
			end
			pal()
		end
	end
end
-->8
--player

function create_player()
	player={
		pos=1,
		next_pos=0,
		holding="",
		state="arrive",
		cur_spr=1,
		frame_idx=1,
		ticks=0
	}
end

function player_input()
	if btnp(⬇️) and player.pos<#move_spots then
		player.next_pos=player.pos+1
		player.state="leave"
		player.ticks=0				
	elseif btnp(⬆️) and player.pos>1 then
		player.next_pos=player.pos-1
		player.state="leave"
		player.ticks=0
	elseif btnp(❎) then
		if player.pos==1 then
			take_box()
		elseif player.holding!="" then
			put_box()
		end
	elseif btnp(⬅️) then
		rotate_dock(⬅️)
	elseif btnp(➡️) then
		rotate_dock(➡️) 
	end 
end

function take_box()
	--figure out which color to take
	--you can take a different one if you want, it will just override the one you're currently holding
	player.holding=color_hub.order[1]
end

function put_box()
	local this_dock=move_spots[player.pos].dock
	for i=1,4 do
		if this_dock[i]=="" then 
			this_dock[i]=player.holding
			player.holding=""
			break
		end
	end
end

function update_player()
	local current_anim=anims[player.state]
	player.ticks+=1
 
	if player.ticks>=current_anim.speed then
		player.ticks=0
		player.frame_idx+=1
		if player.frame_idx>#current_anim.frames then
			--if current_level>1 then stop(#current_anim.frames) end
			if player.state=="leave" then
				player.pos=player.next_pos
				player.next_pos=0
				set_player_state("arrive")
			elseif player.state=="arrive" then
				set_player_state("idle")
			else
				player.frame_idx=1
   			end
  		end
 	end
end

function set_player_state(new_state)
	player.state = new_state
	player.frame_idx = 1
	player.ticks = 0
end

function draw_player()
	if player.pos==0 then return end
	local current_anim = anims[player.state]
	local current_spr = current_anim.frames[player.frame_idx]
	local cur_player_pos={x=move_spots[player.pos].x*8,y=move_spots[player.pos].y*8}
	spr(current_spr, cur_player_pos.x, cur_player_pos.y)
	if player.holding!="" then
		local box_cols={}
		if player.holding=="r" then
			box_cols={2,8}
		elseif player.holding=="g" then
			box_cols={3,11}
		elseif player.holding=="b" then
			box_cols={1,12}
		end
		rect(cur_player_pos.x+1, cur_player_pos.y+3,cur_player_pos.x+6, cur_player_pos.y+7,box_cols[1])
		rectfill(cur_player_pos.x+2, cur_player_pos.y+4,cur_player_pos.x+5, cur_player_pos.y+6,box_cols[2])
	end
end
__gfx__
00000000999999999999999900009999999900007667060000065000d777777dd555500000766600007666000076660000000000000000000000000000000000
0000000044444444444444440009444444449000641605000065d650566666657665d65007128260072821600712216000000000000000000000000000000000
00000000055005500455555000944000000449006666666065616560566666657661656006128250062821500618815000766600000000000000000000000000
000000000450045004500450094400000000449011111156006176d011111155766176d000665500006655000066550007122160000000000000000000000000
000000000450045004500450994540000004549976d176d57661110076d176d57661110007d75d6007d75d6007d75d6006188150007666000000000000000000
0000000004500450045444509440540000450449656165606161d650656165607661d6507d7dd5d67d7dd5d67d7dd5d600665500071221600000000000000000
0000000044444444445555449400054444500049d650d65064616560d650d650766165607d7dd5d57d7dd5d50000000000000000000000000000000000000000
000000009999999994000049940000499400004900000000766176d000000000d55176d006655650066556500000000000000000000000000000000000000000
00000000940000499400004994000049940000490000000077777776007dd5000005555000a7777d111111111111111111111111000000000000000000000000
0000000094544449444444449400054444500049000000007666666500075000005566550a6666dd155555555555555555555551000000000000000000000000
000000009455554904555550944054000045044900000000765555650776655050566665a7777d5d156550505050505050555651000000000000000000000000
0000000094000049045004509945400000045499000000007656676577666655d566666676666d5d155555050505050505055551000000000000000000000000
0000000094000049045004500944000000004490000000007656676576666665d766666676666d5d155550505050505050555551000000000000000000000000
00000000945444490454445000944000000449000000000076577765766666657076666776666d5d155555050505050505055551000000000000000000000000
00000000945555494455554400094444444490000000000076666665776666550077667776666dd0156550505050505050555651000000000000000000000000
0000000094000049999999990000999999990000000000006555555507766550000777706ddddd00155555555555555555555551000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000077770000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000711116000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000007111111500000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000007110011500000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000007110011500000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000007111111500000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000611115000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000055550000000000000000000000000000000000000000000000000000000000
66666666666666660000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
57777755577777550000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
57700775577007750000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
57777700577057700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
57700775577057700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
57777700577777000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
55000005550000050000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
66666666666666660000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__gff__
0010000000000000000000000000000000100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__map__
0000000000000000000000001a1b1c2800000000000000000000000000000028000000000000000000000000000000280000000000000000000000000000002800000000000000000000000000000028000000000000000000000000000000280000000000000000000000000000002800000000000000000000000000000028
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0101010101010101010101010101010101010101010101010400000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000002800000000000000001301010101010101010101010101040000000000000000000000000000000000000000000000000000000000000003010101010101010101010102010102010101010101010101010101010101010201020101010101010101010101010101040000000000000000
0000000000000000000000000000000000000000000000000000000000000028000000000000110000000000000000000000000000000000000000000000000000000000000011000000000000000028000011000013040000000000000000280000000003011400130104000000002800000000000000130104000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000110000000000000000000000000000000000000000000000000000000000030114000000000000000000000011000000110000000000000000000000000011000000000011000000000000000000000000000011000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000110000000000000000000000000000000000000000000000000000000000110000000000000000000000000013040000130104000000000000000000000013010400030114000000000000000000000000000011000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000110003010101010101010101010101010201010101010101010101010101120101010101010101010101010101120101010112020101010101010101010101011202120101010101010101010101010101010112040000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000110011000000000000280000000000001100000000000000002800000000000000000000000000000028000000000000000000110000000000280000000003010114000000000000002800000000000000000000110000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000130114000000000000000000000000001301040000000000000000000000000000000000000000000000000000000000000000110000000000000000000011000000000000000000000000000000000000000000110000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000110000000000000000000000000000000000000000000000000000000000000000110000000000000000000011000000000000000000000000000000000000000000110000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000110000000000000000000000000000000000000000000000000000000000000301140000000000000000000013010104000000000000000000000000000000000000130400000000
0000000000000000000000000000000000000000000000000000000000000301010101010101010101010101010101010101010101010101120101010101010101010101010101010101010101010101010101010101011201010101010101010101010101010112010101010101010101010101010101010101011201010101
0000000000000000000000000000000000000000000000000000000000001100000000000000000000000000000000280000000000000000000000000000002800000000000000000000000000000028000000000000000000000000000000280000000000000000000000000000002800000000000000000000000000000028
0000000000000000000000000000000000000000000000000000000000001100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__sfx__
000200002f3402f3412f33136334363413634136331363313632136321363213631136315383003f3000030000300003000030000300003000030000300003000030000300003000030000300003000030000300
00010000312502b250252502025019250122500e2500e6300e6300e6351520010200072000420000200002000d20009200082000820000200002000120026100121001e100061000d10019100251000c10024100
000400000024000231062002100000240002310022100213190001a00023000280000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
011200000843508435122150043530615014351221502435034351221508435084353061512215054250341508435084350043501435306150243512215034351221512215084350843530615122151221524615
011200000c033242352323524235202351d2352a5111b1350c0331b1351d1351b135201351d135171350c0330c0332423523235202351d2351b235202352a5110c03326125271162c11523135201351d13512215
__music__
01 03044344

