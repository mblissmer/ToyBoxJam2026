pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
--startup
--ideas--
--DONE	you can grab boxes as fast as your keyboard will let you move
--trains are randomized, they follow whatever track they're on until their stop, where they'll wait X seconds before leaving
--you have to fill the colored carts with the correct color
--you get a percentage complete after X trains go by
--there are only X slots to store stuff on each track, so you can't just load infinite boxes on all tracks and relax
--maybe extra boxes are punished somehow?
--you have to get above X percent to clear the level
--if you fail, you can quit or retry the level
--if you win, camera wooshes over to lvl_transition, and you raise onto the new box loader spot
function _init()
	state="menu"
	trains={}
	set_anims()
	create_player()
	find_spots()
	color_hub={"r","g","b"}
	--color_hub = the base where you pick up a colored box
	--dock(s) = the spots where you drop off boxes for trains
	debug1=""
	debug2=""
	debug3=""
	levels={
		{9,"rr",8,"gg",7,"bb"},
		{3,"r",3,"g",3,"b"},
		{3,"rr",4,"rr"}
	}
	current_level=1
	train_spawn_timer=0
	train_sequence=1
	level_ready_to_end=false
	level_score=0
	total_score=0
	camera_pos={
		old_pos={x=0,y=0},
		new_pos={x=129,y=0},
		cur_pos={x=0,y=0},
		ticks=0,
		move_duration=30,
		move_pct=0
		}
end

function init_level_transition()
	
	lt={
		box1_x1={64,0,10},
		box2_x1={64,0,11},

		box1_y1={64,0,32},
		box2_y1={64,0,33},

		box1_x2={64,0,118},
		box2_x2={64,0,117},

		box1_y2={64,0,96},
		box2_y2={64,0,95},

		box_duration=20,
		win=false,
		car_count=0,
		level_result_line="level " .. current_level,
		level_score_line="score: " .. level_score .. "/",
		total_score_line="total: " .. total_score,
		next_level_line="press ❎ to ",
		next_level_timer=0,
		state="opening" -- opening, waiting, closing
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
	else
		lt.level_result_line=lt.level_result_line .. " failed!"
		lt.next_level_line=lt.next_level_line .. "retry"
		lt.win=false
	end


end

function set_anims()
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

function update_menu()
	if btnp(❎) then
		state="game"
		camera(camera_pos.cur_pos.x,camera_pos.cur_pos.y)
	end
end

function update_game()
	check_spawn_times()
	player_input()
	update_player()
	update_trains() 
	if level_ready_to_end==true and #trains==0 then
		state="lvl_transition"
		set_player_state("leave")
		init_level_transition()
	end
end

function update_level_transition()

	local current_anim=anims[player.state]
	player.ticks+=1
 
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
		lt.state="loading"
		lt.next_level_timer=0
		return
	end

	if lt.state=="loading" and lt.next_level_timer>lt.box_duration then
		local i=1
		-- if lt.win then
		-- 	current_level+=1
		-- 	total_score+=level_score
		-- end
		-- level_score=0
		-- level_ready_to_end=false
		-- train_spawn_timer=0
		-- train_sequence=1
		-- trains={}
		-- state="game"
		-- camera_pos.old_pos.x=camera_pos.cur_pos.x
		-- camera_pos.old_pos.y=camera_pos.cur_pos.y
		-- camera_pos.new_pos.x=0
		-- camera_pos.new_pos.y=0
		-- camera_pos.ticks=0
		-- camera(camera_pos.cur_pos.x,camera_pos.cur_pos.y)
		return
	end

	lt.next_level_timer+=1

	if lt.state=="opening" then 
		lt.box1_x1[2]=flr(easeinoutquad(lt.box1_x1))
		lt.box1_x2[2]=flr(easeinoutquad(lt.box1_x2))
		lt.box1_y1[2]=flr(easeinoutquad(lt.box1_y1))
		lt.box1_y2[2]=flr(easeinoutquad(lt.box1_y2))

		lt.box2_x1[2]=flr(easeinoutquad(lt.box2_x1))
		lt.box2_x2[2]=flr(easeinoutquad(lt.box2_x2))
		lt.box2_y1[2]=flr(easeinoutquad(lt.box2_y1))
		lt.box2_y2[2]=flr(easeinoutquad(lt.box2_y2))
	elseif lt.state=="closing" then
		lt.box1_x1[2]=flr(easeinoutquad({lt.box1_x1[3],lt.box1_x1[2],lt.box1_x1[1]}))
		lt.box1_x2[2]=flr(easeinoutquad({lt.box1_x2[3],lt.box1_x2[2],lt.box1_x2[1]}))
		lt.box1_y1[2]=flr(easeinoutquad({lt.box1_y1[3],lt.box1_y1[2],lt.box1_y1[1]}))
		lt.box1_y2[2]=flr(easeinoutquad({lt.box1_y2[3],lt.box1_y2[2],lt.box1_y2[1]}))

		lt.box2_x1[2]=flr(easeinoutquad({lt.box2_x1[3],lt.box2_x1[2],lt.box2_x1[1]}))
		lt.box2_x2[2]=flr(easeinoutquad({lt.box2_x2[3],lt.box2_x2[2],lt.box2_x2[1]}))
		lt.box2_y1[2]=flr(easeinoutquad({lt.box2_y1[3],lt.box2_y1[2],lt.box2_y1[1]}))
		lt.box2_y2[2]=flr(easeinoutquad({lt.box2_y2[3],lt.box2_y2[2],lt.box2_y2[1]}))
	elseif lt.state=="loading" then
		camera_pos.cur_pos.x=flr(easeinoutquad({camera_pos.old_pos.x,camera_pos.cur_pos.x,camera_pos.new_pos.x}))
		camera_pos.cur_pos.y=flr(easeinoutquad({camera_pos.old_pos.y,camera_pos.cur_pos.y,camera_pos.new_pos.y}))
		camera(camera_pos.cur_pos.x,camera_pos.cur_pos.y)
	end
	

end

function easeinoutquad(corner)
	local t=lt.next_level_timer/lt.box_duration
	local p=0
	if(t<.5) then
		p=t*t*2
	else
		t-=1
		p=1-t*t*2
	end
	local full_dist=corner[3]-corner[1]
	local this_dist=full_dist*p
	return corner[1] + this_dist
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

function rotate_colors(dir)
	if dir==⬅️ then 
		local last = color_hub[#color_hub]
		for i = #color_hub, 2, -1 do
			color_hub[i] = color_hub[i - 1]
		end
		color_hub[1] = last
	elseif dir==➡️ then 
		local first = color_hub[1]
		for i=1,#color_hub-1 do
			color_hub[i] = color_hub[i + 1]
		end
		color_hub[#color_hub] = first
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
	print(debug1,0,0,7)
	print(debug2,0,8,7)
	print(debug3,0,16,7)
end

function draw_menu()
	cls()
	local first_text="Untitled Train Game"
	local first_x=64-(#first_text*2)
	local second_text="press ❎ to start"
	local second_x=64-(#second_text*2)
	print(first_text,first_x,40,7)
	print(second_text,second_x,50,7)
end

function draw_game()
	cls()
	map()
	replace_backgrounds()
	draw_docks()
	draw_trains()
	draw_player()
	draw_color_dock()
	print("score: " .. level_score,0,120,7)
end

function draw_level_transition()
	cls()
	map()
	replace_backgrounds()
	draw_docks()
	draw_player()
	draw_color_dock()
	rectfill(lt.box1_x1[2],lt.box1_y1[2],lt.box1_x2[2],lt.box1_y2[2],7)
	rectfill(lt.box2_x1[2],lt.box2_y1[2],lt.box2_x2[2],lt.box2_y2[2],5)
	if lt.state=="waiting" then
		local upper_x=64-(#lt.level_result_line*2)
		local first_x=64-(#lt.level_score_line*2)
		local second_x=64-(#lt.total_score_line*2)
		local third_x=64-(#lt.next_level_line*2)
		print(lt.level_result_line,upper_x,44,7)
		print(lt.level_score_line,first_x,56,7)
		print(lt.total_score_line,second_x,64,7)
		print(lt.next_level_line,third_x,76,7)
	end
end


function replace_backgrounds()
	for spot in all(move_spots) do
		palt(0,false)
		spr(0,spot.x*8,spot.y*8)
		palt()
		sspr(64,16,8,2,spot.x*8,spot.y*8+3)
		sspr(64,19,8,1,spot.x*8,spot.y*8+5)
		sspr(64,22,8,2,spot.x*8,spot.y*8+6)
	end
end

function draw_docks()
	for i=2,#move_spots do
		for j=1,#move_spots[i].dock do
			local spot_x=move_spots[i].x*8
			local spot_y=move_spots[i].y*8
			if move_spots[i].dock[j]!="" then
				change_color(move_spots[i].dock[j])
				spr(25,spot_x-(8*j),spot_y)
				pal()
			else
				rect(spot_x-(8*j)+2,spot_y+2,spot_x-(8*j)+6,spot_y+6,5)
			end
		end
	end
end

function draw_color_dock()
	local color_hub_location=move_spots[1]
	for i=1,#color_hub do
		change_color(color_hub[i])
		spr(25,color_hub_location.x*8-(8*i),color_hub_location.y*8)
		pal()
	end
	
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
	for y=0,15 do
		for x=0,15 do
			if mget(x,y)==48 or mget(x,y)==49 then
				local new_pos={x=x,y=y,dock={"","","",""}}
				add(move_spots,new_pos)
			end
			if x==0 or y==0 then
				if fget(mget(x,y),4) then
					local new_pos={x=x,y=y}
					add(train_starts,new_pos)
				end
			end
			if fget(mget(x,y),5) then
				colors_spot={x=x,y=y}
			end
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
	add(train.cars,car)
end

function check_train_off_screen(train)
	 local train_off_screen=true
	 for car in all(train.cars) do
		if car.x<128 and car.y<128 then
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
	local cur_map_spr=mget(car.x/8,car.y/8)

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
	local spot_below_engine=mget(train.x/8,train.y/8+1)
	if spot_below_engine==49 then
		train.at_dock=true
		train.checking_timer=0
		find_this_train_dock(train)
	end
end

function find_this_train_dock(train)
	for i=2,#move_spots do
		if move_spots[i].x==train.x/8 and move_spots[i].y==train.y/8+1 then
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
		state="idle",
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
		rotate_colors(⬅️)
	elseif btnp(➡️) then
		rotate_colors(➡️) 
	end 
end

function take_box()
	--figure out which color to take
	--you can take a different one if you want, it will just override the one you're currently holding
	player.holding=color_hub[1]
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
00000000940000499400004994000049940000490000000000000000007dd5000005555000a7777d000000000000000000000000000000000000000000000000
0000000094544449444444449400054444500049000000000000000000075000005566550a6666dd000000000000000000000000000000000000000000000000
000000009455554904555550944054000045044900000000000000000776655050566665a7777d5d000000000000000000000000000000000000000000000000
0000000094000049045004509945400000045499000000000000000077666655d566666676666d5d000000000000000000000000000000000000000000000000
0000000094000049045004500944000000004490000000000000000076666665d766666676666d5d000000000000000000000000000000000000000000000000
00000000945444490454445000944000000449000000000000000000766666657076666776666d5d000000000000000000000000000000000000000000000000
00000000945555494455554400094444444490000000000000000000776666550077667776666dd0000000000000000000000000000000000000000000000000
0000000094000049999999990000999999990000000000000000000007766550000777706ddddd00000000000000000000000000000000000000000000000000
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
0000000000000000000000000000003000000000000000000000000000000000003000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0101010101010101010101010101010101010101010101010101010101010101010100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000003100000000000000000000000000000000003100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0101010102010101010101010101010101010101010101010101010101010101010100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000011000000000000000000003100000000000000000000000000000000003100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000013010104000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000011000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000011000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0101010101010112010101010101010101010101010101010101010101010101010100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000003100000000000000000000000000000000003100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__sfx__
000200002f3402f3412f33136334363413634136331363313632136321363213631136315383003f3000030000300003000030000300003000030000300003000030000300003000030000300003000030000300
00010000312502b250252502025019250122500e2500e6300e6300e6351520010200072000420000200002000d20009200082000820000200002000120026100121001e100061000d10019100251000c10024100
000400000024000231062002100000240002310022100213190001a00023000280000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
