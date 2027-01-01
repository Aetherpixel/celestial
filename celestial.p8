pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
-- [init]
-- celestial V1.0.1
local _g,_pal=_ENV,pal
function _init()
	cartdata"aethers_celestial"--save data
	poke(0x5f2d,1)--devkit
	poke(0x5f36,0x40)--no text scroll
	connected_rooms,do_outlines=false
	--menu & cart setup
	got_berries,death_parts,room={},{},build_tbl("dx,dy,pw,ph",unsplit"15,15,128,128")
	for i,n in pairs(split"restart_delay,ggtick,_rticks,rticks,_ticks,ticks,seconds,minutes,timescale,time_acum,sfx_timer,ui_timer,camrx,camry,camtx,camty,zoom_scale,target_zs,debug,do_epileptics,do_vfx,impact_frms,screenshake,death_dashes,bg_idx") do
		_ENV[n]=split"0,0,0,0,0,0,0,0,1,0,256,0,0,0,0,0,1,1,0,true,true,0,0,0,1"[i]
	end
	menuitem(1,"set checkpoint",function()
		if chkp then
			chkp=nil
		else
			set_checkpoint()
		end
		menuitem(1,chkp and "erase checkpoint" or "set checkpoint")
	end)
	menu_opt(2,"do_practice")
	menu_opt(3,"do_vfx")
	menu_opt(4,"do_epileptics")
	menuitem(5,"reset progress",function()
		if do_practice and roomid then
			min_rticks[roomid]=nil
		elseif not do_reset then
			menuitem(5,"are you sure?")
			do_reset=true
			return true
		else
			menuitem(5,"reset progress")
			for i=0,5 do
				dset(i,0)
			end
		end
	end)
	--title screen
	music(unsplit"40,500,7")
	create_vfx()
	--[[custom controls]
	- uSES sdl sCANCODES.]]
	keyprs,lastprs,ctrls={},{},build_tbl(
		"look,kill,checkpoint,debug,frwd,bkwd",
		unsplit"22,21,9,7,8,20"
	)
end

function key(name)
	return keyprs[name]
end

function keyp(name)
	return keyprs[name] and not lastprs[name]
end

--math funcs
function appr(v,targ,delta)
	return mid(v-delta,targ,v+delta)
end

function sign(v)
	return v!=0 and sgn(v) or 0 
end

function unsplit(data,s)
	return unpack(split(data,s))
end

--table funcs

function build_tbl(names,...)
	local tbl={}
	for i,n in pairs(split(names)) do
		tbl[n]=({...})[i]
	end
	return tbl
end

function vec2_add(_ENV,dx,dy)
	x+=dx
	y+=dy
end

function new_class(name,...)
	_ENV[name]=build_tbl("init,update,draw",...)
end

function tbl_copy(t)
	if (type(t)!="table") return t
	local tbl={}
	for a,b in pairs(t) do
		tbl[a]=a=="class" and b or tbl_copy(b)
	end
	return setmetatable(tbl,getmetatable(t))
end

--misc funcs
function create_vfx()
	snow_parts,clouds={},{}
	for i=0,15 do
		add(snow_parts,build_tbl("x,y,xv,clr",rnd(room.dx<<3),rnd(room.dy<<3),0,6+rnd"2"))
		add(clouds,build_tbl("x,y,xv,dx",rnd(room.pw),rnd(room.ph),1+rnd"2",31+rnd"32"))
	end
end

function dg(i,fb)
	return dget(i)!=0 and dget(i) or (fb or 0)
end

function menu_opt(i,n)
	menuitem(i,sub(n,4)..": "..(_ENV[n] and "on" or "off"),function()
		_ENV[n]=not _ENV[n]
		menu_opt(i,n)
	end)
end

function psfx(num,dur)
	if (sfx_timer==0) sfx(num) sfx_timer=dur or 4
end

function set_checkpoint()
	if (plr) chkp,_ticks,_rticks=tbl_copy(obj),ticks,rticks
end
-->8
-- [update]
function _update()
	--get controls & player input
	for name,sdl in pairs(ctrls) do
		keyprs[name],lastprs[name]=stat(28,sdl),keyprs[name]
	end
	h_inp,v_inp=tonum(btn"1")-tonum(btn"0"),tonum(btn"3")-tonum(btn"2")
	--hotkeys
	if (keyp"debug") debug+=1 debug%=4
	if (keyp"checkpoint") set_checkpoint()
	if keyp"kill" and roomid then
		--remove entry data
		pause_plr=nil
		if plr then
			kill_plr()
		else
			--reset checkpoint & reload room
			_ticks,_rticks,restart_delay,chkp,entrydata=unsplit"0,0,.5"
			load_room(roomid,true)
		end
	end
	--move rooms | practice mode
	if roomid and do_practice then
		local dir=tonum(keyp"frwd")-tonum(keyp"bkwd")
		if (dir!=0) load_room(((roomid+dir-1)%#room_data)+1,true)
	end
	--impact frames
	if (impact_frms>=1) impact_frms-=1 return
	--timescale & update
	time_acum+=timescale
	while time_acum>=1 do
		time_acum-=1
		--timer
		ticks+=1
		if do_timer then
			ggtick=ticks
			if ticks%30==0 then
				seconds+=1
				minutes+=seconds\60
				seconds%=60
			end
		end
		--variable counters
		ui_timer,sfx_timer=max(ui_timer-1),max(sfx_timer-1)
		zoom_scale+=target_zs-zoom_scale>>3
		--room restart
		if restart_delay==.5 then
			death_parts,bg_idx,death={},bg_idx or 1
			load_room(roomid,true)
		end
		restart_delay=max(restart_delay-.5)
		--update objects
		for _ENV in all(obj) do
			(class.update or stat)(_ENV)
		end
		--camera
		if (death) cam_center(death)
		local dz=zoom_scale-1<<7
		if (key"look") camtx,camty=mid(-dz,camtx,dz+room.pw-128)+h_inp*32*zoom_scale,mid(-dz,camty,dz+room.ph-128)+v_inp*32*zoom_scale
		camrx+=camtx-camrx>>3
		camry+=camty-camry>>3
		camx,camy=mid(camrx,room.pw-128),mid(camry,room.ph-128)
		--title screen
		if title_fade then
			title_fade=max(title_fade-1)
			if title_fade==1 then
				--load save data
				max_dashes,do_timer=dg(1,1),true
				bg_idx=max(1,max_dashes)
				for i,n in pairs(split"ticks,seconds,minutes,deaths") do
					_ENV[n]=dg(i+1)
				end
				music"0"
				load_room(dg(0,1))
			end
		elseif btn"4" or btn"5" then
			title_fade=51
			music"-1"
			sfx"38"
		end
	end
end
-->8
-- [draw]
function _draw()
	cls""
	--title screen
	if title_fade!=0 then
		if title_fade then
			for i=1,15 do
				pal(i,title_fade<=10 and ceil(title_fade*.2) or ticks%10<5 and 7 or i)
			end
		end
		--credits
		spr(unsplit"9,36,32,7,4")
		sfx_timer*=.75--temp variable
		?"❎/🅾️\n\+0q\-gmADDY tHORSON\n\-6nOEL bERRY",54+sfx_timer,80,13
	else
	--not title screen
		cls(split"0,2"[bg_idx] or ticks*.2)
		--camera
		screenshake=max(screenshake-1)
		local s=do_epileptics and screenshake or 0
		local cx,cy=camx+rnd(s)-s*.5,camy+rnd(s)-s*.5
		camera(cx,cy)
		--clouds update & draw
		color(split"1,14"[bg_idx] or 2)
		if do_vfx then
			foreach(clouds,function(_ENV)
				x+=xv*_g.timescale
				if x>=_g.room.pw then
					x,y=-dx,_g.rnd(_g.room.ph)
				end
				rectfill(x,y,x+dx,y+8)
			end)
		end
		--outline
		if do_outlines then
			pal(split"0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0")
			pal=stat
			for _,d in pairs(split"-1 0,1 0,0 -1,0 1") do
				local dx,dy=unsplit(d," ")
				camera(cx+dx,cy+dy)
				draw_map"6"
				for _,_ENV in pairs(obj) do
					(class.draw or stat)(_ENV)
				end
			end
			pal=_pal
			pal""
			camera(cx,cy)
		end
		--room border draw
		local dx,dy=room.pw-1,room.ph-1
		color(split"2,14"[bg_idx or 1])
		for i=1,4 do
			if (room_exits[roomid][i]==0) line(unpack(({{0,0,dx,0},{0,dy,dx,dy},{0,0,0,dy},{dx,0,dx,dy}})[i]))
		end
		--draw layering
		local pre_draw,post_draw={},{}
		for _,_ENV in pairs(obj) do
			local draw_grp=layer<0 and pre_draw or post_draw
			for i,o in ipairs(draw_grp) do
				if (layer<o.layer) add(draw_grp,_ENV,i) draw_grp=nil break
			end
			add(draw_grp,_ENV)
		end
		--draw world
		draw_map"4"
		draw_obj(pre_draw)
		draw_map"2"
		draw_obj(post_draw)
		--death particles
		if (death) set_hairpal(death.dashes,true)
		foreach(death_parts,function(_ENV)
			--update
			xv+=yv>>2
			yv-=xv>>2
			xv*=.9 yv*=.9
			x+=xv
			y+=yv
			--draw
			circfill(x,y,_g.restart_delay,8)
		end)
		pal()
	end
	--snow overlay
	if do_vfx then
		foreach(snow_parts,function(_ENV)
			--update
			xv+=sin(_g.ticks*.01)+_g.rnd"2"-1-xv>>3
			x+=xv
			y+=.25
			x%=_g.room.pw
			y%=_g.room.ph
			--draw
			line(x,y,x-xv,y-.25,clr)
		end)
	end
	--hitboxes
	if debug%2==1 then
		for _ENV in all(obj) do
			if hitbox then
				local dx,dy=x+hitbox[1],y+hitbox[2]
				rect(dx,dy,dx+hitbox[3],dy+hitbox[4],hitbox[5])
			end
		end
	end
	--zoom
	if (zoom_scale!=1) zoom()
	--ui
	camera()
	if ui_timer!=0 then
		--timer & ui outline
		draw_timer(3,3)
		--print sprites via binary
		?"\f0\+kh|\+ci|\^@62810003\0\0\0\^@62c100030;\187\^@63010003 \136(\^@63410003\128\137\152\^@63810003\128\152\136\^@63c10003\16\130\18\^@64010003\0\0\0\0"
		?"\+ne|\+ci|\^@628a0003\0\0\0\^@62ca0003af\*\^@630a0003\22\22\^\^@634a0003\r\r\r\^@638a0003ff\^\^@63ca0003\209\221\*\^@640a0003\0\0\0\0"
		set_hairpal(max_dashes)
		pal(15,0)
		sspr(unsplit"0,0,7,7,48,2,7,7")
		pal""
		?"\#0\f7"..sub(#got_berries.."\fd-",1,4),10,11
		?"\#0\f7"..sub(deaths.."\fd------",1,9),27,11
		--title
		local title=room.title!=0 and room.title or ""
		local dx=?title,0,-64
		?"\#0"..title,65-dx*.5,61,6
	end
	--practice mode ui
	if roomid and do_practice then
		draw_prac_modules(hud_top,ui_timer!=0 and -56 or -2,-2)
		draw_prac_modules(hud_bottom,-2,-113)
	end
	--debug
	camera()
	if debug>=2 then
		?"\#0mem: "..0.0488*stat"0".."%",1,1,8
		?"\#0cpu: "..100*stat"1".."%"
	end
end

--draw functions
function draw_obj(tbl)
	for _,_ENV in ipairs(tbl) do
		(class.draw or stat)(_ENV)
	end
end

function draw_map(layer)
	map(room.x,room.y,0,0,room.dx+1,room.dy+1,layer)
end

function draw_timer(x,y)
	?"\#0\f7"..two_digit_string(minutes\60)..":"..two_digit_string(minutes%60)..":"..two_digit_string(seconds).."."..two_digit_string(ggtick%30*10/3&-1),x,y
end

function two_digit_string(val)
	return sub("0"..val,-2)
end

function zoom()
	local m=flr(64/zoom_scale+.5)
	local lo,w=64-m,m<<1
	camera()
	palt"0"
	poke(0x5f54,0x60)
	sspr(mid(lo+flr(camrx-camx),128-w),mid(lo+flr(camry-camy),128-w),w,w,0,0,128,128)
	poke(0x5f54,0)
	pal()
end
-->8
-- [player]
new_class("player",
	function(_ENV)--init
		hitbox,dashes,_g.plr,xv,yv,dash_frms,dash_effect,coy_frms,jbfr,dbfr=split"1,3,5,4,7",max_dashes,_ENV,unsplit"0,0,0,0,0,0,0,0,0"
		create_hair(_ENV)
	end,
	function(_ENV)--update
		--movement & hair
		move_obj(_ENV,xv,yv,0,0)
		update_hair(_ENV)
		--input buffers
		jbfr,dbfr=btn"4" and not p_jump and 4 or max(jbfr-1),btn"5" and not p_dash and 4 or max(dbfr-1)
		p_jump,p_dash=btn"4",btn"5"
		if (pause_plr) return
		--spike death
		local tx,ty=x+hitbox[1],y+hitbox[2]
		local dx,dy=tx+hitbox[3],ty+hitbox[4]
		local hits=build_tbl("79,95,111,127",dy%8>=6 and yv>=0,ty%8<=2 and yv<=0,dx%8>=6 and xv>=0,tx%8<=2 and xv<=0)
		for ty=max(ty\8),min(room.dy,dy\8) do
			for tx=max(tx\8),min(room.dx,dx\8) do
				if (hits[tile_at(tx,ty)]) kill_plr() return
			end
		end
		--bottom death
		if (y>edge_val"dy"+9) kill_plr() return
		--grace/dash refresh & anims | tsp = torso, lsp = legs
		coy_frms=max(coy_frms-1)
		local grounded=grounded(_ENV)
		if grounded then
			coy_frms,tsp,lsp=6,2-v_inp,abs(xv)>.25 and ticks\2%4 or v_inp==-1 and 2
			if (dashes<max_dashes) dashes=max_dashes psfx"54"
			if (not was_grounded) init_smoke(_ENV)
		else
			x+=h_inp
			if tflag(_ENV,unsplit"0,0,0") or scol(_ENV) then
				--wallslide
				tsp,lsp=4,-1
			else
				--falling look dir
				tsp,lsp=yv>=.25 and 1 or yv<=-.25 and 3 or 2,0
			end
			x-=h_inp
		end
		--dashing
		dash_effect-=1
		if dash_frms>=1 then
			dash_frms-=1
			xv,yv=appr(xv,h_dtarget,h_dashaccel),appr(yv,v_dtarget,v_dashaccel)
			init_smoke(_ENV)
		else
		--not dashing
			--accel/decel
			xv=abs(xv)<=1 and appr(xv,key"look" and 0 or h_inp,not grounded and .4 or tflag(_ENV,unsplit"0,1,4") and .05 or .6) or appr(xv,sign(xv),.15)
			--gravity
			local maxfall,gravity=2,abs(yv)<=.15 and .105 or .21
			if not grounded then
				--wallslide
				if h_inp!=0 then
					x+=h_inp
					if tflag(_ENV,unsplit"0,0,0") and not tflag(_ENV,unsplit"0,0,4") or scol(_ENV) then
						maxfall=.4
						if (ticks%4==0) init_smoke(_ENV,h_inp*5)
					end
					x-=h_inp
				end
				--apply gravity
				yv=appr(yv,maxfall,gravity)
			end
			--jump
			if jbfr>0 then
				if coy_frms>0 then
					--normal jump
					psfx"1"
					init_smoke(_ENV,0,4)
					yv,jbfr,coy_frms=unsplit"-2,0,0"
				else
					--wall jump
					x-=3
					local wall_dir=(tflag(_ENV,0,0,0) or scol(_ENV)) and 1
					x+=6
					wall_dir=wall_dir or (tflag(_ENV,0,0,0) or scol(_ENV)) and -1
					x-=3
					if wall_dir then
						psfx"2"
						init_smoke(_ENV,wall_dir*-6)
						xv,yv,jbfr,coy_frms=wall_dir<<1,unsplit"-2,0,0"
					end
				end
			end
			--dash
			if dbfr!=0 then
				if dashes>=1 then
					--successful dash
					psfx"3"
					_g.screenshake,_g.impact_frms,dbfr,dash_frms,dash_effect,h_dashaccel,v_dashaccel=unsplit"4,2,0,4,10,1.5,1.5"
					dashes-=1
					init_smoke(_ENV)
					local m=h_inp*v_inp==0 and 5 or 3.5355339059
					xv,yv=h_inp|v_inp==0 and (xflip and -1 or 1) or h_inp*m,v_inp*m
					h_dtarget,v_dtarget=sign(xv)<<1,sign(yv)<<1
					--dash decel
					if (yv<0) v_dtarget*=.75
					if (yv!=0) h_dashaccel*=.70710678118
					if (xv!=0) v_dashaccel*=.70710678118
				else
					--failed dash
					if (ticks%4==0) psfx"9" init_smoke(_ENV)
				end
			end
		end
		--room borders & transitions | for non-connected rooms, disable the corresponding lines
		local exits,l,r,last=room_exits[roomid],-hitbox[1],edge_val"dx",room.y
		local exit=exits[x>63 and 4 or 3]
		--horizontal
		if exit!=0 and (x<l or x>r) then
			load_room(exit)
			if plr and connected_rooms then
				--keep parity
				x=x>63 and l+(x-l)%2 or edge_val"dx"-(edge_val"dx"-x)%2
				--adjust ypos
				y+=last-room.y<<3
				transition()
			else
				_g.plr=nil return
			end
		end
		--vertical
		exits=room_exits[roomid]
		local u,d,last,exit=-1-hitbox[2],edge_val"dy"-1,room.x,exits[y>63 and 2 or 1]
		if exit!=0 and (y<u or y>d) then
			load_room(exit)
			if plr and connected_rooms then
				--keep parity
				if y>63 then
					y=u+(y-u)%2
				else
					d=edge_val"dy"-1
					y,yv=d-(d-y)%2,min(yv,-2)
				end
				--adjust xpos
				x+=last-room.x<<3
				transition()
			else
				_g.plr=nil return
			end
		end
		if (exit==0 and y<u+1) y,yv=u+1,0
		--camera, flip, & smoke
		cam_center(_ENV)
		if key"look" and h_inp!=0 then
			xflip=h_inp==-1
		elseif xv!=0 then 
			xflip=xv<0
		end
		was_grounded=grounded
	end,
	function(_ENV)--draw
		--clamp x, skip for spawner
		if plr then
			local exits=room_exits[roomid]
			local cx=mid(-hitbox[1],x,edge_val"dx")
			if (cx!=x) x,xv=cx,0
		end
		--draw hair
		set_hairpal(dashes,true)
		draw_hair(_ENV)
		--draw player
		spr(tsp,x,y,1,1,xflip)
		if lsp then
			sspr(40+(lsp\2<<3),(lsp<<2)%8,8,4,x,y+4,8,4,xflip)
		else--base leg anim
			pset(x+2,y+7,7)
			pset(x+5,y+7)
		end
		pal()
	end
)

--hair functions
function create_hair(_ENV)
	hair={}
	for i=0,4 do
		add(hair,build_tbl("x,y,size",x,y,max(1,min(2,3-i))))
	end
end

function draw_hair(_ENV)
	for i,_ENV in ipairs(hair) do
		local s=mid(1,i-2,2)
		circfill(x,y,s,s==2 and 8 or 2)
	end
end

function set_hairpal(dashes,flash)
	if dashes==0 then
		pal(split"1,13,3,4,5,6,7,12,9,10,11,12,13,14,15")
	elseif dashes>=2 then
		local hairflash=do_epileptics and flash and ticks%12>=6
		pal(8,hairflash and 7 or 11)
		pal(2,hairflash and 11 or 3)
	end
end

function update_hair(_ENV)
	local last=build_tbl("x,y",x+(xflip and 6 or 2),y+3)
	for i=#hair,1,-1 do
		local _ENV=hair[i]
		x+=(last.x-x)*.66
		y+=(last.y-y+.5)*.66
		last=_ENV
	end
end

--misc functions
function dash_refill(val,lo)
	plr.dashes=mid(lo,plr.dashes+val,max(plr.dashes,max_dashes))
end

function edge_val(axis)
	local off=tonum(axis=="dy")
	return (room[axis]*8+7)-plr.hitbox[1+off]-plr.hitbox[3+off]
end

function grounded(_ENV)
	y+=1
	local grounded=tflag(_ENV,0,0,0) or bottom(_ENV)%8==0 and tflag(_ENV,0,hitbox[4],3) or scol(_ENV)
	y-=1
	return grounded
end

function kill_plr()
	del_obj(plr)
	sfx"0"
	deaths+=1
	death,restart_delay,screenshake,impact_frms=build_tbl("x,y,dashes",plr.x,plr.y,plr.dashes),unsplit"8,8,1"
	--death particles
	for i=0,.875,.125 do
		add(death_parts,build_tbl("x,y,xv,yv",plr.x+4,plr.y+4,cos(i)<<2,sin(i)<<2))
	end
	plr=nil
end

function transition()
	create_hair(plr)
	cam_center(plr,true)
	entrydata=tbl_copy(plr)
end
-->8
-- [objects]

--collectibles
new_class("berry",
	function(_ENV)--init
		--delete self if collected
		berry_id=roomid..x..y
		collected,base_y,layer,yv,t=got_berries[berry_id],y,2,0,0
	end,
	function(_ENV)--update
		move_axis(_ENV,"y",yv,1,true)
		if (y<-16) del_obj(_ENV) return
		if pcol(_ENV) then
			if not collected then
				got_berries[berry_id]=true
				add(got_berries,"")
			end
			sfx"13"
			dash_refill(2,1)
			init_obj(lifeup,plr.x-4,plr.y-4,2,collected and 2 or 14)
			del_obj(_ENV)
		end
		--float
		t+=.025
		if tile==35 then
			yv,sp=flee and appr(yv,-3.5,.25) or sin(t<<1)>>1,yv>0 and 16 or 17
			if (not flee and plr and plr.dash_frms!=0) flee=true sfx"14"
		else
			local last_y=y
			y=base_y+sin(t)*2.5
			sp=last_y<y and 16 or 17
		end
	end,
	function(_ENV)--draw
		pal(collected and split"1,2,5,4,5,6,7,13,12,10,3,12,13,14,15")
		spr(sp or 17,x,y)
		if tile==35 then
			local sp=36.5-sin(t<<1)
			spr(sp,x-6,y,unsplit"1,1,true")
			spr(sp,x+6,y)
		end
		pal()
	end
)

new_class("balloon",
	function(_ENV)--init
		hitbox,base_y,delay,t=split"-1,-1,9,9,11",y,0,rnd()
	end,
	function(_ENV)--update
		t+=.01
		if delay==0 then
			y=base_y+sin(t)*2.5
			if pcol(_ENV) and plr.dashes<max_dashes then
				sfx"6"
				dash_refill"2"
				delay=60
				init_smoke(_ENV)
			end
		else
			delay-=1
		end
	end,
	function(_ENV)--draw
		if delay==0 then
			spr(tile,x,y)
			for i=7,13 do
				pset(x+4+sin(t-i*.05<<1),y+i,6)
			end
		end
	end
)

new_class("_key",
	function(_ENV)end,--init
	function(_ENV)--update
		if pcol(_ENV) then
			sfx"23"
			sfx_timer=4
			for _ENV in all(obj) do
				if (class==chest) timer=21
			end
			del_obj(_ENV)
		end
	end,
	function(_ENV)--draw
		spr(19.5+sin(ticks>>5),x,y,1,1,ticks*.03125+.25&1==1)
	end
)

new_class("orb",
	function(_ENV)--init
		hitbox,base_y=split"-1,-1,9,9,11",y-10
	end,
	function(_ENV)--update
		y+=base_y+sin(ticks*.025)*1.5-y>>2
		if pcol(_ENV) then
			sfx"51"
			music(unsplit"10,0,7")
			_g.screenshake,_g.impact_frms,_g.max_dashes,plr.dashes=4,4,tile,tile
			del_obj(_ENV)
		end
	end,
	function(_ENV)--draw
		set_hairpal(tile,true)
		spr(8,x,y)
		pal()
		local t=ticks*.01
		for i=t,t+.875,.125 do
			circfill(x+4+cos(i)*8,y+4+sin(i)*8,1,7)
		end
	end
)

--live objects
new_class("berry_block",
	function(_ENV)--init
		solid=true
	end,
	function(_ENV)--update
		hitbox=split"-1,-1,17,17"
		if pcol(_ENV) and plr.dash_effect>=1 then
			sfx"16"
			--berry
			psfx(16,20)
			if (tile==39) init_obj(berry,x+4,y+4)
			init_smoke(_ENV,4,4)
			del_obj(_ENV)
			--affect player
			local _ENV=plr
			xv,yv,dash_frms=sign(xv)*-1.5,-1.5,0
		end
		hitbox=split"0,0,15,15,12"
	end,
	function(_ENV)--draw
		spr(39,x,y,1,2)
		spr(39,x+8,y,unsplit"1,2,true,true")
	end
)

new_class("big_chest",
	function(_ENV)--init
		hitbox,particles,delay=split"0,15,15,0,12",{},0
	end,
	function(_ENV)--update
		if pcol(_ENV) and grounded(plr) then
			music"-1"
			sfx"37"
			plr.xflip,_g.pause_plr,delay,hitbox=plr.x>x+4,true,59
			for i=0,7 do
				add(particles,build_tbl("x,y,yv,h",x+1+rnd"14",y-rnd"8",rnd"1"-2,7+rnd"8"))
			end
			local _ENV=plr
			xv,yv,tsp,lsp=unsplit"0,0,3"
		elseif delay>0 then
			delay-=1
			if delay>0 then
				_g.screenshake,_g.bg_idx=2
			else
				_g.bg_idx,_g.pause_plr,particles=2
				init_obj(orb,x+4,y+4,2,3-tile\28)
			end
		end
	end,
	function(_ENV)--draw
		--particles
		local o=_ENV
		foreach(particles,function(_ENV)
			y+=yv
			if (y<o.y-16) y=o.y+4
			line(x,y,x,y+h,7)
		end)
		--chest
		for i=0,8,8 do
			if (hitbox) spr(40,x+i,y,1,1,i==8)
			spr(56,x+i,y+8,1,1,i==8)
		end
	end
)

new_class("chest",
	function(_ENV)--init
		x-=4
		collected,timer=got_berries[roomid..x..y-4],0
	end,
	function(_ENV)--update
		timer=max(timer-1)
		if timer==1 then
			psfx(16,20)
			init_obj(berry,x,y-4)
			init_smoke(_ENV,0,-4)
			del_obj(_ENV)
		end
	end,
	function(_ENV)--draw
		if (collected) pal(split"1,5,3,4,5,6,7,13,12,10,11,12,13,14,15")
		spr(24,timer==0 and x or x+rnd"3"-1,y)
		pal()
	end
)

new_class("cloud",
	function(_ENV)--init
		hitbox,solid,layer,xv=split"0,0,15,0,12",true,-1,tile==52 and .65 or -.65
	end,
	function(_ENV)--update
		--move & check tangibility
		move_axis(_ENV,"x",xv,1,true)
		solid,x=bottom(plr)<y,(x+15)%(room.pw+15)-15
		--move player if solid
		y-=1
		local hit=pcol(_ENV)
		y+=1
		if (hit) move_axis(plr,"x",x-last)
		last=x
	end,
	function(_ENV)--draw
		spr(51,x,y-1,2,.5)
	end
)

new_class("crumble",
	function(_ENV)--init
		hitbox,solid,delay=split"0,0,7,7,12",true,0
	end,
	function(_ENV)--update
		if delay!=0 then
			delay-=1
			if delay==0 then
				if solid then
					delay,solid=60,false
				elseif pcol(_ENV) then
					delay=1
				else
					solid=true
					init_smoke(_ENV)
				end
			end
		else
			--check for player
			hitbox=split"-1,0,9,7"
			local hit=pcol(_ENV)
			hitbox=split"0,-1,7,7"
			if hit or pcol(_ENV) then
				delay=15
				--break nearby springs
				local o=_ENV
				for _ENV in all(obj) do
					if (class==spring and delay==0 and x+hdir*8==o.x and y+vdir*8==o.y) delay=16
				end
			end
			hitbox=split"0,0,7,7,12"
		end
	end,
	function(_ENV)--draw
		local state=delay==0 and 1 or (19-delay)\4
		if solid then
			for dx=0,4,4 do
				for dy=0,4,4 do
					sspr(split"0,4,0,4"[state],split"24,24,28,28"[state],4,4,x+dx,y+dy,4,4,dx==4,dy==4)
				end
			end
		end
	end
)

new_class("flag",
	function(_ENV)--init
		hitbox=split"5,0,7,7,12"
	end,
	nil,--update
	function(_ENV)--draw
		spr(88+ticks*.2%3,x+7,y)
		if not do_timer then
			local cx,cy=camera()
			rectfill(unsplit"40,2,88,29,0")
			spr(unsplit"16,55,5")
			?"x"..#got_berries,unsplit"64,8,7"
			draw_timer(43,15)
			?"deaths:"..deaths,48,22
			camera(cx,cy)
		elseif pcol(_ENV) then
			sfx"55"
			sfx_timer=8
			_g.do_timer=false
		end
	end
)

new_class("message",
	function(_ENV)--init
		hitbox=split"0,15,15,0,12"
	end,
	nil,--update
	function(_ENV)--draw
		--right side
		spr(7,x+8,y,1,2,true)
		--text
		if pcol(_ENV) then
			if (idx!=80) idx+=1 sfx"35"
		else
			idx=0
		end
		?"\#7\f0"..sub("  -- celeste mountain --  \nthis memorial to those who\nskill issued on the climb.",1,idx),camx+12,camy+96
	end
)

new_class("spring",
	function(_ENV)--init
		hitbox,layer,delta,delay=split"0,0,7,7,12",-1,0,0
		--get spring dir
		local h,d=tile-49,1
		for a=-1,1,2 do
			if (tfget(x*.125+a*h,y*.125+a-a*h,7)) d=a
		end
		hdir,vdir=d*h,d-d*h
	end,
	function(_ENV)--update
		delta*=.75
		if delay!=0 then
			delay-=1
			if (delay==0) delay,state=state and 0 or 60,not state
		end
		if (state) return
		--check for player
		if delta<1 and pcol(_ENV) then
			_g.screenshake,delta=1,4
			dash_refill"2"
			sfx"8"
			--bounce player
			if hdir==0 then
				move_axis(plr,"y",y-vdir*4-plr.y)
				plr.xv*=.2
				plr.yv=vdir*-3
			else
				move_axis(plr,"x",x-hdir*4-plr.x)
				plr.xv,plr.yv=hdir*-3,-1.5
			end
			--break nearby fall_floors
			vec2_add(_ENV,hdir,vdir)
			for o in all(obj) do
				if (o.class==crumble and o.delay==0 and col(_ENV,o)) delay,o.delay=15,15
			end
			x-=hdir
			y-=vdir
		end
	end,
	function(_ENV)--draw
		if (not state) spr(49+abs(hdir),x+flr(4.5-delta)*hdir,y+flr(4.5-delta)*vdir,1,1,hdir==-1,vdir==-1)	
	end
)

--miscellaneous
new_class("smoke",
	function(_ENV)--init
		vec2_add(_ENV,rnd"2"-1,rnd"2"-1)
		xf,yf=rnd()>=.5,rnd()>=.5
		sp=35
	end,
	function(_ENV)--update
		sp-=.125
		if (sp==32) del_obj(_ENV)
		vec2_add(_ENV,.3,.1)
	end,
	function(_ENV)--draw
		spr(sp,x,y,1,1,xf,yf)
	end
)

new_class("lifeup",
	function(_ENV)--init
		t=0
	end,
	function(_ENV)--update
		t+=.25
		del_obj(t==7.5 and _ENV)
	end,
	function(_ENV)--draw
		?"IOOO",x,y-t,tile+t%2
	end
)

new_class("plr_spawn",
	function(_ENV)--init
		--attempt load from entrydata
		if (entrydata and not plr and not do_practice) _g.plr=tbl_copy(entrydata)
		if (connected_rooms and plr) del_obj(_ENV) return
		--self init
		sfx"4"
		dashes,targ_y,y,layer,yv,state=max_dashes,y,mid(y+12,camy+128,room.dy+1<<3),3,-4,0
		create_hair(_ENV)
		cam_center(_ENV,true)
	end,
	function(_ENV)--update
		move_axis(_ENV,"y",yv,1,true)
		cam_center(_ENV)
		if state==1 then
			yv+=.5
			if yv>0 then
				delay-=1
				yv*=tonum(delay<0)
				if y>targ_y then
					sfx"5"
					y,yv,delay,_g.screenshake,state=targ_y,unsplit"0,6,4"
					init_smoke(_ENV)
				end
			end
		elseif not state then
			delay-=1
			if delay==0 then
				del_obj(_ENV)
				init_obj(player,x,y).hair=hair
			end
		end
		if (state==0 and y<targ_y+16) state,delay=1,3
		tsp,lsp=yv>=.25 and 1 or yv<=-.25 and 3 or 2,state and 0
		update_hair(_ENV)
	end,
	player.draw--draw
)

--spikes
for i,dir in pairs(split"up,down,left,right") do
	new_class(dir.."spike",function(_ENV)
		hitbox=split(split("0,6,7,1,8◆0,0,7,2,8◆6,0,1,7,8◆0,0,2,7,8","◆")[i])
	end)
end

--object functions
function init_obj(_class,_x,_y,_layer,_tile)
	local o=setmetatable({},{__index=_ENV})
	do local _ENV=o
		class,hitbox,x,y,rem_x,rem_y,layer,tile=_class,split"0,0,7,7,11",_x,_y,0,0,_layer or 1,_tile
	end
	add(obj,o)
	_class.init(o)
	add(o.solid and solids,o)
	return o
end

function del_obj(o)
	del(obj,o)
	del(solids,o)
end

function init_smoke(_ENV,xo,yo)
	init_obj(smoke,x+(xo or 0),y+(yo or 0))
end

--dO self AND other COLLIDE?
function col(_ENV,other)
	local ohb=other and other.hitbox
	if hitbox and ohb then
		local dx,dy=other.x+ohb[1]-x-hitbox[1],other.y+ohb[2]-y-hitbox[2]
		return dx<=hitbox[3] and -dx<=ohb[3] and dy<=hitbox[4] and -dy<=ohb[4] and other
	end
end

function pcol(_ENV)
	return col(_ENV,plr)
end

--tOUCHING ANY SOLIDS?
function scol(self)
	for _,_ENV in pairs(solids) do
		if (solid and col(self,_ENV) and self!=_ENV) return _ENV
	end
end

function move_obj(o,xv,yv,xstart,ystart,noclip)
	move_axis(o,"x",xv,xstart or 1,noclip)
	move_axis(o,"y",yv,ystart or 1,noclip)
end

--axis IS "x" OR "y"
function move_axis(_ENV,axis,amount,start,noclip)
	if amount!=0 then
		--get velocity remainder
		local rem,hit="rem_"..axis
		_ENV[rem]+=amount
		amount=_ENV[rem]+.5&-1
		_ENV[rem]-=amount
		--movement
		local step=sign(amount)
		if noclip then
			_ENV[axis]+=step*(abs(amount)+1-start)
		else
			for i=start or 1,abs(amount) do
				_ENV[axis]+=step
				if tflag(_ENV,0,0,0) or axis=="y" and step==1 and bottom(_ENV)%8==0 and tflag(_ENV,0,hitbox[4],3) or scol(_ENV) then
					_ENV[axis]-=step
					_ENV[axis.."v"],_ENV[rem]=0,0
					return
				end
			end
		end
	end
end

--hITBOX TOUCHING TILE W/flag?
function tflag(_ENV,xo,yo,flag)
	xo+=x+hitbox[1]
	yo+=y+hitbox[2]
	for tx=max(xo\8),min(room.dx,(xo+hitbox[3])\8) do
		for ty=max(yo\8),min(room.dy,(yo+hitbox[4])\8) do
			if (tfget(tx,ty,flag)) return true
		end
	end
end

--rOOM-RELATIVE COMBO OF fget & mget
function tfget(tx,ty,flag)
	return fget(tile_at(tx,ty),flag)
end

--dIRECTIONAL HITBOX FUNCTIONS
for i,n in pairs(split"top,bottom,left,right") do
	_ENV[n]=function(_ENV)
		return _ENV and _ENV[split"y,y,x,x"[i]]+hitbox[split"2,2,1,1"[i]]+(1-i%2)*hitbox[split"4,4,3,3"[i]] or 0
	end
end

--cENTER CAMERA ON OBJECT
function cam_center(o,full)
	camtx,camty=o.x-59,o.y-59
	if (full) camrx,camry=camtx,camty
end
-->8
-- [metadata]

--room metadata
room,room_data,room_exits,room_tracks,mapdata=split"room_data,room_exits"
	,{--room pos & size | x,y,w-1,h-1,title
	"0,0,31,31",
	"0,32,31,15",
	"0,0,15,15"
},{--room exits | ⬆️,⬇️,⬅️,➡️ | 0 = invalid, # = room to load
	"2,0,0,0",
	"3,0,0,0",
	"0,0,0,0",
},{--room tracks | [room #] = track to play
	[1]=0,
	[2]=20,
	[3]=30
},{--map data | assigned levels will be loaded from hex
	[3]="00000000000000000000000000000000000000000000000000000000000000000000000000004d0000000000000000000000000000007e00004e000000000000000000004d007c00007d000000000000000000007c6c7c00007e004e00000000000000007c7d7c58007c6c7c00000000000000005d7c7c40427c7d5e000000000000006e7d7c405151427c4e4d0000000000005d7c40514c5151427c7d6e00006d6d6e7c5e5051515151527e7c7c6e007c7e7c7d00606151514c525e005d7c00005d7c4e7a4042505161627300007c000000404141515260624041427c4e7c6c01006051514c514141515151427e7d7c404142505151515151514c5151414142"
}

--split metadata into lists
foreach(room,function(name)
	local table=_ENV[name]
	for i=1,#table do
		table[i]=split(table[i])
	end
end)

--object metadata
obj_tiles={}
foreach(split([[
1,plr_spawn
7,message
16,berry
18,_key
21,balloon
24,chest
35,berry
39,berry_block
40,big_chest
48,crumble
49,spring
50,spring
51,cloud
52,cloud
55,berry_block
56,big_chest
79,upspike
88,flag
95,downspike
111,leftspike
127,rightspike
]],"\n"),function(t)
	local tile,obj=unsplit(t)
	obj_tiles[tile]=_ENV[obj]
end)

--room functions
function load_room(id,forceload)
	--practice mode
	if do_practice then
		plr=nil
		if not forceload then
			id=dg(0,1)
			--fastest time
			if rticks and ticks>rticks then
				local t=ticks-rticks
				min_rticks[id]=min(min_rticks[id] or t,t)
			end
		end
	end
	rticks=ticks
	--refresh room data
	ui_timer,obj,solids,chkp=30,{},{},forceload and chkp
	for i,n in pairs(split"x,y,dx,dy,title") do
		room[n]=room_data[id][i]
	end
	--attempt load from mapdata
	local data,w=mapdata[id],room.dx+1
	if data then
		for i=1,#data,2 do
			mset(room.x+i\2%w,room.y+i\2\w,"0x"..sub(data,i,i+1))
		end
	else
		reload(unsplit"0x2000,0x2000,0x1000")
	end
	--new room
	if id!=roomid then
		chkp=nil
		create_vfx()
		--new track, if needed
		local m=room_tracks[id]
		if (m and m!=last_track) last_track=m music(m,500,7)
	end
	roomid=id
	if chkp then
		obj,solids=tbl_copy(chkp),{}
		foreach(obj,function(o)
			if (o.class==player) plr=o
			if (o.solid!=nil) add(solids,o)
		end)
		return
	end
	--save data
	for i,n in pairs(split"roomid,max_dashes,ticks,seconds,minutes,deaths") do
		dset(i-1,_ENV[n])
	end
	--load room
	for ty=0,room.dy do
		for tx=0,room.dx do
			local tile=tile_at(tx,ty)
			if tile!=0 then
				local obj_t=obj_tiles[tile]
				if (obj_t) init_obj(obj_t,tx<<3,ty<<3,1,tile)
			end
		end
	end
	if (connected_rooms) add(obj,plr)
	local _ENV=room
	pw,ph=dx+1<<3,dy+1<<3
end

function tile_at(tx,ty)
	return mget(room.x+tx,room.y+ty)
end

function get_mapdata()
	local string,w="",room.dx+1
	for i=0,w*room.dx+15 do
		string..=sub(tostr(mget(room.x+i%w,room.y+i\w),true),5,6)
	end
	printh(string,"@clip")
end
-->8
-- [practice mode]

hud_top=split"inputs,timer"
hud_bottom=split"pos,spd,rem"

prac_modules,min_rticks={
	inputs=build_tbl("width,draw",26,function()
		?unsplit"█\-f█\-f█\-c█\n\|f█\-f█\-f█\-c█\n\|d█\-f█\-f█\-c█,0,0,0"
		for i=0,5 do
			?split"❎,⬆️,🅾️,⬅️,⬇️,➡️"[i+1],(i%3)*8+1,i\3*6+1,btn(split"5,2,4,0,3,1"[i+1]) and 6 or 13
		end
	end),
	pos=build_tbl("width,draw",18,function(self)
		?"\#0\fd"..(pval"x"%2==1 and "\f6" or "\fd")..pval"x".."\fdX",1,1
		?"\#0"..(pval"y"%2==1 and "\f6" or "\fd")..pval"y".."\fdY"
	end),
	spd=build_tbl("width,draw",26,function(self)
		?"\#0\fd"..sub(pval"xv"..".00",1,4).."\fdXV",1,1
		?"\#0"..sub(pval"yv"..".00",1,4).."\fdYV"
	end),
	rem=build_tbl("width,draw",26,function(self)
		?"\#0\fd"..sub(pval"rem_x"..".00",1,4).."\fdRX",1,1
		?"\#0"..sub(pval"rem_y"..".00",1,4).."\fdRY"
	end),
	timer=build_tbl("width,draw",14,function(self)
		?"\#0\f6"..sub(ticks-rticks,1,4),1,1
		?"\#0\fd"..sub(min_rticks[roomid] or "---",1,4)
	end)
},{}

function draw_prac_modules(tbl,x,y)
	for m in all(tbl) do
		if type(m)=="number" then
			x-=m
		else
			camera(x,y)
			prac_modules[m]:draw()
			x-=prac_modules[m].width
		end
	end
end

--iF plr EXISTS, RETURN THE VAR
function pval(var)
	return plr and plr[var] or 0
end
-->8
--[[additional notes]

hitboxes
	- {x,y,w-1,h-1}
	- uSE hitbox[1], NOT hitbox.x

draw layering
	l<0 - bEHIND TILES
	l<=1 - bEHIND player
	l>1 - aHEAD OF PLAYER

sprite tags
	0) sOLIDS
	1) fG TILES
	2) bG TILES
	3) pLATFORMS
	4) iCE
	7) sPRING ATTACHABLE & TITLE SCREEN DRAWABLE

madeline sprites 
	torso sprite (tsp)
		1) lOOK dOWN
		2) iDLE
		3) lOOK uP
		4) wALLSLIDE
	leg sprite (lsp)
		nil - sTANDING
		0..3 - wALKING
		2 - lOOK uP
 
object changes
	berry
		- rESPAWNS, BLUE IF COLLECTED
		- 16 FOR NORMAL
		- 35 FOR FLYING
	big chest
		- 40 FOR DOUBLE DASH
		- 56 FOR SINGLE DASH
	fake wall
		- 39 SPAWNS A BERRY
		- 55 SPAWNS NOTHING
]]
__gfx__
fffffff0000000000000000000000000000000000000000000000000000000000077770000000000000000000000000000000000000000000000000000000000
f17761f0088888800888888008888880088888800000000000000000000000000600006000000000000000000000000000000000000000000000000000000000
f77726f088888888888888888881ff18888888800733330000333300000000007077000700000000000000000000000000007000000000000000000000000000
f77787f088888888888ffff888fffff88ffff8800000007000077000000000007077820700000000000000000000000000077600000000000000000000000000
f62887f0888ffff888f1ff1888fffff881ff1f8000000000000000000002eeee7008880700000000000000000000000000777700000000000000000000000000
f16771f088f1ff1088fffff0883333800fffff800000000000000000002eeeee7002820700000000000000000000000006700770000000000000000000000000
fffffff008333300083333000833330000333870007333000033370000eeeeee0600006000000000000000000000000007000060000000000000000000000000
0000000000000000000000000000000000007000000007000070000000e222e200777700000000000000000000000000d000000d000000000000000000000000
03b31bb00b1313b0000000000000000000000000002888000000000000eeeeee0000000000000000000000000000000c00000000000000000000000000000000
01b3bb3003b3bbb0000000000000000000000000088888200000000000e22e220000000000d6666000d66666066000d000d6666600d66600d666000000d66666
0288882002888820aaaa0a0a00aaaa00000aa000087888800000000000eeeeee02888280066666660666666606600c000666666606666660666666d006666666
0898888008988880a00a9aa900aa9a00000aa000088888800000000000eee22228999898066000660660000006600c0006600000066000d00066666006600000
0888898008888980a00a9aa900aa9a00000aa000088888800000000000eeeeee89998982dd0000005dddd0005d00c0005dddd00000dd000000dd00005dddd000
08898880088988809aa90000009a000000099000028888800000000000eeeeee22276222dd000dd0dd000000dd000050dd0000005000dd0005d50000dd000000
0288882002888820000000000000000000000000008882000000000000e7777728999892ddddddd0dddddd50ddddddd0dddddd50dddddd000dd00000dddddd50
0028820000288200000000000000000000000000000000000000000007777777899989820dddd500ddddddd0ddddddd0ddddddd00ddd50000dd00000ddddddd0
00000000000000000000000000000000000000000000000000000000577776670000000000000000000000000000000000000000000000000000000000000000
00000000000000600000070000077777000000000000000000000000777777770049fff700000000000000d00000000000000000000000000d00000000000000
000000000000000000007770007767700000000600000000000000007777cc7709ff989900000000000000c000000000000000000000000000c0000000000000
00000000070000000770070007677600000777770000000000000000777ccccc4f9fff770000000000000c00000000000000000000000000000c000070000000
0600000077700000777700000776600007767677067000000000000077cccccc9ff7f7770000000000600d00000000000000000000000000000c000776000000
0000000007000000777700700677700006776670077760000000000067cc77ccf9999ff70000000006060100000000000000000000000000000d000677000000
00000000000000000770000000000000007760000776767000000000777c77ccf999999900000000c000d000000000000000000000000000000010c000600000
00000000000000000000000000000000000000000067677700000000777cccccf899999900000000d000000000000000000000000000000000000d00000c0000
24442442000000000244000000077077700777000000000000000000777cccccffffffff0000000c0000000000000000000000000000000000000000000d0000
421142102444444204d2505007777777777777700000000000000000677cccccf89898f10000000100000000000000000000000000000000000000000000c000
411141104d2222d4042205006767677677767776000000000000000067cc7ccc9898f8f1000000d0000000000000000000000000000000000000000000000100
4111410042222224042205007776666777666777000000000000000077ccccccf89888ff00000100000000000000000000000000000000000000000000000100
24201200050000500422050000000000000000000000000000000000777ccccc989999ff00000100000000000000000000000000000000000000000000000100
410020000055550004220500000000000000000000000000000000007777cc774898889900000100000000000000000000000000000000000000000000000010
200010000500005004d2505000000000000000000000000000000000777777772498f88800000000000000000000000000000000000000000000000000000000
10000000000000000244000000000000000000000000000000000000577776772222222200010000000000000000000000000000000000000000000000000001
577777777777777777777775577777750777777777777777777777700777777024994999499949994999499249994999cccccccc000000055000000000000000
777777777777777777777777777777777000666000006660000066677000666742242224222422242224224422242224c77ccccc000000555500000000000000
7777ccccc777777ccccc77777777777770c777ccccc777ccccc7770770c7770724444444444444444444444244444444c77cc7cc000005555550000000000000
777cccccccc77cccccccc777777cc77770777ccccc777ccccc777c0770777c0700222220000000000222220000022000cccccccc000055555555000000000000
77cccccccccccccccccccc7777cccc777006000000060000000600077006000724442000000000000002444200042000cccccccc000555555555500000600060
77cc77ccccccccccccc7cc7777cccc777600000006000000060000077600000722200000000000000000022200044000cc7ccccc005555555555550050705070
77cc77cccccccccccccccc7777c7cc777000000000000000000c000770000c0700000000000000000000000000024000ccccc7cc055555555555555057765776
77cccccccccccccccccccc7777cccc777000000000000000000000077000000700000000000000000000000000022000cccccccc555555555555555516661666
77cccccccccccccccccccc7777cccc7770000000000000000000000770000007004003bb00430000004bbb300004200000000000555555555555555566616661
777cccccccccccccccccc777777ccc77700000000c0000000000000770cc0007004bbbbb004bb000004bbbbb0004400000000000055555555555555067616761
777cccccccccccccccccc777777ccc77700000000000cc000000000770cc0007042bbb30042bbbbb042003bb0002400000000000005555555555550077657765
7777cccccccccccccccc777777ccc777700000000000cc0000000c0770000c07040000000400bb30040000000002200000000000000555555555500006050605
7777cccccccccccccccc777777ccc77770c000000000000000000007700000070400000004000000040000000004200000000000000055555555000007000700
777cccccccccccccccccc777777cc7777000000000c000000000000770c000074200000042000000420000000004400000000000000005555550000000000000
777cccccccccccccccccc777777cc7777000000c0000000000000007700000074000000040000000400000000002400000000000000000555500000000000000
77cccccccccccccccccccc7777cccc777000000000000000000000077000c0074000000040000000400000000002200000000000000000055000000000000000
77cccccccccccccccccccc77777ccc77700000000000000000000007700000070000000000000000000000000777777050000000000000000000000500000076
77cccccccccccccccccccc77777cc777700000000000000000000007700c0007000000000000000000ee0ee07777777755000000000000000000005500006777
77cc7cccccccccccc77ccc77777cc777700000000000c0000000000770000007000000000000000000ee8ee07777777755500000000000000000055500000066
77ccccccccccccccc77ccc7777ccc7777000000cc0000000000000077000cc070000000000000000000898007777737755550000000000000000555500000551
777cccccccc77cccccccc77777cccc777000000cc0000000000c00077000cc07000000000000000000ee8ee07777337755555555555555555555555500000076
7777ccccc777777ccccc777777cccc7770c00000000000000000000770c00007000000000000000000ee3ee07377333755555555555555555555555500006777
777777777777777777777777777cc7777000000000000000000000077000000700000000000000000000b0007333bb3755555555555555555555555500000066
577777777777777777777775577777750777777777777777777777700777777000000000000000000000b0000333bb3055555555555555555555555500000551
57777777777777777777777557777775077777777777777777777770077777700000000000000000000000000333333055555555555555555555555511550000
777777777777777777777777777777777000666000006660000066677000666700000000000000000000500003b3333055555555505555555550055566700000
7777ccc7777777777ccc7777777c777770c777ccccc777ccccc7770770c777070000000000000000000030300333333055555555555500555500005567767000
777ccccc7c7777ccccccc77777cccc7770777ccccc777ccccc777c0770777c070000000000001000003050b00333b33055555555555500555000000566600000
777ccccccc7777c7ccccc77777cccc7770060000000600000006000770060007000000000100b010005153100033330055555555555555555000000511550000
7777ccc7777777777ccc7777777cc77776000000060000000600000776000c0700000000001b11000351bb000002200055555555550555555500005566700000
777777777777777777777777777777777000000000000000000000077000000700000000031b113001b1bb100004400055555555555555555550055567767000
57777777777777777777777557777775077777777777777777777770077777700000000003133130013133100024420055555555555555555555555566600000
15151516161626f5f5f5f5f5f5f5f5f5f50616161615151616260000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
15c425c7c7e4000000000000000000000000c7e40005250013f50000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
151525c7e7c7e400000000000000000000e6d7c7e405258403740000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
151526c7c7c7c7e60000000000000000d4c7c7c7c706250044565757576700000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
152500d5d7c7d7e50000000000000000c7c7c7d7e5b5350075f5f5f5000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
c425000000d5e5000000000000000000c7e7e50000b536007500000000f400000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
1525000000000000000000f4f4f4f4d4c7e50000009400f675000047575757540000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
1525000000000000002303071717171724f7000000f4f4f6750000f5f5f5f5450000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
1525032300000000000000f5f5f5000035f700000047575766000000000000460000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
1526000000000000000000f4f4f4000035f700000000b50000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
25c7e40000000000000000445764000035f700000000b50000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
25c7c7e400000000000000750175008135f700000000b50000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
26e500d5e4000000000000750045545435f700000000b50000000000210000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
d5c6d6e6c7e41000000000750045550035f700000000b58200000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00d5c7c7d7041424000000750045000035f700000000b50000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000d5c7c7051525000000750045005535f700000000041414244454545454540000000000000000000000000000000000000000000000000000000000000000
__gff__
0000000000000002008080808080808000000000000000020080808080808080000000000000000000808080808080808000000000000000008080808080808083838383939393938a8a8a8a83040402838383839393939300000002000404028383838393939393000002020404040283838383939393930002020204040402
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__map__
426051514c515161616161620000005051515162000000000000000000000054000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
514260616161625e00007c5e000000504c515200000000000000000000000054000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
515142737e7c7d0000005d000000795051515200000000000000000000004f54000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
6161627c7c7c5e00000000007a7373606161624e0000000000000000004f4400000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
42277c7d7c5e0000000000327071414141427c7c00006b07006b4f4f4f440055000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
524d7c7c7c000000000000005b00605151527d7c4e007b17007b444545556565000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
5141717172320000000000005b00005051627c7c7c4e40414142545500660000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
51627d7c7c000000000000005b000060627c7c7c7e7c50515152646566000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
5200005d7c000000004d7c005b00005b005d5e005d7c504c5151427f00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
620000007c6c6d00007c7e4e4b00185b00000000004051515151527f00000023000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000004d7c7c7d6a4d7c7c7c4949494900000000006061515151627f00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000007c7d7c7c40427c5e5d00000000000000004445465051527c0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00014d40427c5d60625e004f4f4f000000000000540056504c527c4e0000004f000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
41414151525e0040424f4f404142007a000000005455565051527c7e7c4e0030000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
514c515152000050514141514c5141414248494a5400565051527c7c7c7d5e4a000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
51515151620000605151515151515151520000005400565051627c7c5e000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
6161616200004d7c505161616161614c52000000540066506200007c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
005d7c4e004d5e0050527f005b000060520000005456706200005d7c4d000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000005d7e5e0000506200005b0012005300000054564e0000004d7d5e000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000007c49494a537f006f434f00005300000064667c0000005e5d4e000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000007c00004d637f006f50424f4f630000005b5d7c4e0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000005d6c6e5e0000006f60617172730000005b005d7c0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000007d5e000000000000007c5e5b0000005b0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000150000005d005b0000005b0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000005b3131315b0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000049494949490000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
3300330033000000330033003300000033003300330000003300330033000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0034003400340000003400340034000000340034003400000034003400340000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__sfx__
000200002830036370234702f3701d4702a37017470273701347023370114701e3700e4701a3600c46016350084401233005420196001960019600196003f6003f6003f6003f6003f6003f6003f6003f6003f600
0102000011070130701a0702407000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
010300000d07010070160702207000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000200000642008420094200b420224402a4503c6503b6503b6503965036650326502d6502865024640216401d6401a64016630116300e6300b62007620056100361010600106000060000600006000060000600
000400000f0701e070120702207017070260701b0602c060210503105027040360402b0303a030300203e02035010000000000000000000000000000000000000000000000000000000000000000000000000000
000300001465012660106400d6500a63004640213001f6051d300206001d300347003470034700347003570035700357003570035700347003470034700337003370033700337000070000700007000070000700
00030000241700e1702d1701617034170201603b160281503f1402f120281101d1101011003110001000010000100001000010000100001000010000100001000010000100001000010000100001000010000100
00020000101101211014110161101a120201202613032140321403410000100001000010000100001000010000100001000010000100001000010000100001000010000100001000010000100001000010000100
00030000077700a7700e7701077016770227702f7702f7602c7602c7502f7502f7402c7402c7302f7202f7102c700007000070000700007000070000700007000070000700007000070000700007000070000700
0003000005110071303f6403f6403f6303f6203f6103f6153f6003f6003f600006000060000600006000060000600006000060000600006000060000600006000060000600006000060000600006000060000600
011000200177500605017750170523655017750160500605017750060501705076052365500605017750060501775017050177500605236550177501605006050177500605256050160523655256050177523655
252000001d0401d0401d0301d020180401804018030180201b0301b02022040220461f0351f03016040160401d0401d0401d002130611803018030180021f061240502202016040130201d0401b0221804018040
00100000070700706007050110000707007060030510f0700a0700a0600a0500a0000a0700a0600505005040030700306003000030500c0700c0601105016070160600f071050500a07005050030510a0700a060
000400000c5501c5601057023570195702c5702157037570285703b5702c5703e560315503e540315303e530315203f520315203f520315103f510315103f510315103f510315103f50000500005000050000500
000400002f7402b760267701d7701577015770197701c750177300170015700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700
381400002b5002b5052750027500275050560511605076050c605046050960511605086050d605006050060500605006050060500605006050060500605006050060500605006050060500605006050060500605
011000001f37518375273752730027300243001d300263002a3001c30019300003000030000300003000030000300003000030000300003000030000300003000030000300003000030000300003000030000300
011000002953429554295741d540225702256018570185701856018500185701856000500165701657216562275142753427554275741f5701f5601f500135201b55135530305602454029570295602257022560
011000200a0700a0500f0710f0500a0600a040110701105007000070001107011050070600704000000000000a0700a0500f0700f0500a0600a0401307113050000000000013070130500f0700f0500000000000
092000002204022030220201b0112404024030270501f0202b0402202027050220202904029030290201601022040220302b0401b030240422403227040180301d0401d0301f0521f0421f0301d0211d0401d030
0108002001770017753f6253b6003c6003b6003f6253160023650236553c600000003f62500000017750170001770017753f6003f6003f625000003f62500000236502365500000000003f625000000000000000
002000200a1400a1300a1201113011120111101b1401b13018152181421813213140131401313013120131100f1400f1300f12011130111201111016142161321315013140131301312013110131101311013100
001000202e750377502e730377302e720377202e71037710227502b750227302b7301d750247501d730247301f750277501f730277301f7202772029750307502973030730297203072029710307102971030710
000600001877035770357703576035750357403573035720357103570000700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700007000070000700
011800202943435710294303571029424377102942037710224443571022440274443c710274403c710274202e454357102e440357102e434377102e420377102e414244402b45035710294543c710294403c710
0018002005570055500554005530055200551005570075700a5700a5700a570005000a570000000a57003570075700557005570000000557005570055700000007570055700a5700c5700f570000000a57007570
010c0010336352e6003362500000336150000000000336002b6402b6302b6202b6102b6103f600376150000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000c002024440307102b4403071024430307002b43037700244203a7102b4203a71024410357102b410357001d44033710244403c7101d4303771024430337001d42035700244202e7101d4102e7102441037700
011800200c5700c5600c550000001157011560115500c5000c5700c5600f5710f56013570135600a5700a5600c5700c5600c550000000f5700f5600f550000000a5700a5600a5500f50011570115600a5700a560
011800200c5700c5600c55000000115701156011550000000c5700c5600f5710f56013570135600f5700f5600c5700c5700c5600c5600c5500c5300c5000c5000c5000a5000a5000a50011500115000a5000a500
000c0020247712477024762247523a0103a010187523a0103501035010187523501018750370003700037000227712277222762227001f7711f7721f762247002277122772227620070027771277722776200700
000c0020247712477024762247523a0103a010187503a01035010350101875035010187501870018700007001f7711f7701f7621f7521870000700187511b7002277122770227622275237012370123701237002
010c0000247712477024772247722476224752247422473224722247120070000700007000070000700007002e0002e0002e0102e010350103501033011330102b0102b0102b0102b00030010300123001230012
000c00200c3320c3320c3220c3220c3120c3120c3120c3020c3320c3320c3220c3220c3120c3120c3120c30207332073320732207322073120731207312073020a3320a3320a3220a3220a3120a3120a3120a302
000c00000c3300c3300c3200c3200c3100c3100c3103a0000c3300c3300c3200c3200c3100c3100c3103f0000a3300a3201333013320073300732007310113000a3300a3200a3103c0000f3300f3200f3103a000
00040000336251f0052c00523005250051b0051b00500005000050000500005000050000500005000050000500005000050000500005000050000500005000050000500005000050000500005000050000500005
000c00000c3300c3300c3300c3200c3200c3200c3100c3100c3100c31000000000000000000000000000000000000000000000000000000000000000000000000a3000a3000a3000a3000a3310a3300332103320
001000000c3500c3400c3300c3200f3500f3400f3300f320183501834013350133401835013350163401d36022370223702236022350223402232013300133001830018300133001330016300163001d3001d300
000c0000242752b27530275242652b26530265242552b25530255242452b24530245242352b23530235242252b22530225242152b21530215242052b20530205242052b205302053a2052e205002050020500205
001000102f65501075010753f615010753f6152f65501075010753f615010753f6152f6553f615010753f61500005000050000500005000050000500005000050000500005000050000500005000050000500005
0010000016270162701f2711f2701f2701f270182711827013271132701d2711d270162711627016270162701b2711b2701b2701b270000001b200000001b2000000000000000000000000000000000000000000
00080020245753057524545305451b565275651f5752b5751f5452b5451f5352b5351f5252b5251f5152b5151b575275751b545275451b535275351d575295751d545295451d535295351f5752b5751f5452b545
002000200c2650c2650c2550c2550c2450c2450c2350a2310f2650f2650f2550f2550f2450f2450f2351623113265132651325513255132451324513235132351322507240162701326113250132420f2600f250
01100000072750726507255072450f2650f2550c2750c2650c2550c2450c2350c22507275072650725507245072750726507255072450c2650c25511275112651125511245132651325516275162651625516245
000800201f5702b5701f5402b54018550245501b570275701b540275401857024570185402454018530245301b570275701b540275401d530295301d520295201f5702b5701f5402b5401f5302b5301b55027550
00100020112751126511255112451326513255182751826518255182451d2651d2550f2651824513275162550f2750f2650f2550f2451126511255162751626516255162451b2651b255222751f2451826513235
00100010010752f655010753f6152f6553f615010753f615010753f6152f655010752f6553f615010753f61500005000050000500005000050000500005000050000500005000050000500005000050000500005
001000100107501075010753f6152f6553f6153f61501075010753f615010753f6152f6553f6152f6553f61500005000050000500005000050000500005000050000500005000050000500005000050000500005
002000002904029040290302b031290242b021290142b01133044300412e0442e03030044300302b0412b0302e0442e0402e030300312e024300212e024300212b0442e0412b0342e0212b0442b0402903129022
000800202451524515245252452524535245352454524545245552455524565245652457500505245750050524565005052456500505245550050524555005052454500505245350050524525005052451500505
000800201f5151f5151f5251f5251f5351f5351f5451f5451f5551f5551f5651f5651f575000051f575000051f565000051f565000051f555000051f555000051f545000051f535000051f525000051f51500005
000500000373005731077410c741137511b7612437030371275702e5712437030371275702e5712436030361275602e5612435030351275502e5512434030341275402e5412433030331275202e5212431030311
002000200c2750c2650c2550c2450c2350a2650a2550a2450f2750f2650f2550f2450f2350c2650c2550c2450c2750c2650c2550c2450c2350a2650a2550a2450f2750f2650f2550f2450f235112651125511245
002000001327513265132551324513235112651125511245162751626516255162451623513265132551324513275132651325513245132350f2650f2550f2450c25011231162650f24516272162520c2700c255
000300001f3302b33022530295301f3202b32022520295201f3102b31022510295101f3002b300225002950000000000000000000000000000000000000000000000000000000000000000000000000000000000
000b00002935500300293453037030360303551330524300243050030013305243002430500300003002430024305003000030000300003000030000300003000030000300003000030000300003000030000300
001000003c5753c5453c5353c5253c5153c51537555375453a5753a5553a5453a5353a5253a5253a5153a51535575355553554535545355353553535525355253551535515335753355533545335353352533515
0110000035575355551a545185351a5251c525185151a5151c5551a5351857533555335453353533525335253a5753a5453a5353a5253a5153a51533575335553354533545335353353533525335253351533515
001000200c0600c0300c0500c0300c0500c0300c0100c0000c0600c0300c0500c0300c0500c0300c0100f0001106011030110501103011010110000a0600a0300a0500a0300a0500a0300a0500a0300a01000000
001000000506005030050500503005010050000706007030070500703007010000000f0600f0300f010000000c0600c0300c0500c0300c0500c0300c0500c0300c0500c0300c010000000c0600c0300c0100c000
0010000003625246150060503615246251b61522625036150060503615116253361522625006051d6250a61537625186152e6251d615006053761537625186152e6251d61511625036150060503615246251d615
00100020326103261032610326103161031610306102e6102a610256101b610136100f6100d6100c6100c6100c6100c6100c6100f610146101d610246102a6102e61030610316103361033610346103461034610
00400000302453020530235332252b23530205302253020530205302253020530205302153020530205302152b2452b2052b23527225292352b2052b2252b2052b2052b2252b2052b2052b2152b2052b2052b215
001800002c500245001f5001c50019500284002840028400284002940029400066000460000600006000000000000000000000000000000000000000000000000000024400000000000000000000000000000000
__music__
01 0a0c5644
00 140c5444
00 0a4c1644
00 14521644
00 0a190c44
00 14190c44
00 0a551644
00 0a0c1644
02 0a115644
00 4a515744
01 1a1c2451
00 1a1d2444
00 1a1c1b64
00 1a1d1b64
00 1a1c1f24
00 1a1c1f24
00 1a221e24
02 1a202444
00 41424344
00 41424344
01 0a2a2944
00 142a2944
00 2f2b2944
00 272b2c44
00 2e302d44
00 27343144
02 14323544
00 41424344
00 41424344
00 41424344
01 3d0a4344
00 3d147e44
00 3d0a3e44
02 3d0a3e34
00 41424344
00 41424344
00 41424344
00 41424344
00 41424344
00 41424344
01 383a3c0a
02 393b3c0a
00 41494344

