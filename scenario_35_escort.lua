-- Name: Escort
-- Description: Keep headquarters and the freighter safe from the Exuari. Any number of player ships may join. You need to spawn at least one player ship.
--- Requires fix #2947 (completed in commit 1e67f19) in science_db.lua and the ECS branch
--- ECS stuff: using setOrbit on asteroids and stations; having players control parts of a station and a freighter; enemy station gets beams to defend itself
-- Type: Replayable Mission
-- Author: Xansta
require("utils.lua")
require("place_station_scenario_utility.lua")
require("spawn_ships_scenario_utility.lua")
require("comms_scenario_utility.lua")
function init()
	scenario_name = "Escort"
	getScriptStorage():set("scenario_name", scenario_name)
	ee_version = "????.??.??"
	print(string.format("    ----    Scenario: %s    ----    Version %s    ----    Tested with EE version %s    ----",scenario_name,scenario_version,ee_version))

	setGlobals()
	constructEnvironment()
	setSpawnShipGlobals()
	onNewPlayerShip(setPlayers)
end
function setGlobals()
	forward_station_constructed = false
	councilors_delivered = false
	tube_letter = {["small"] = _("tube-tabWeapon","S"), ["medium"] = _("tube-tabWeapon","M"), ["large"] = _("tube-tabWeapon","L")}
	current_orders_button = true
	delay_interval = 300
	final_fleet = {}
	player_respawn_max = 999	--practically unlimited respawns
	deployed_players = {}
	player_ship_stats = {	
		["Atlantis"]			= { strength = 52,	long_range_radar = 30000, short_range_radar = 5000, respawn = "Crucible"},
		["Benedict"]			= { strength = 10,	long_range_radar = 30000, short_range_radar = 5000, respawn = "Kiriya"},
		["Crucible"]			= { strength = 45,	long_range_radar = 20000, short_range_radar = 6000, respawn = "Player Cruiser"},
		["Ender"]				= { strength = 100,	long_range_radar = 45000, short_range_radar = 7000, respawn = "MP52 Hornet"},
		["Flavia P.Falcon"]		= { strength = 13,	long_range_radar = 40000, short_range_radar = 5000, respawn = "Hathcock"},
		["Hathcock"]			= { strength = 30,	long_range_radar = 35000, short_range_radar = 6000, respawn = "Phobos M3P"},
		["Kiriya"]				= { strength = 10,	long_range_radar = 35000, short_range_radar = 5000, respawn = "Saipan"},
		["Maverick"]			= { strength = 45,	long_range_radar = 20000, short_range_radar = 4000, respawn = "Nautilus"},
		["MP52 Hornet"] 		= { strength = 7, 	long_range_radar = 18000, short_range_radar = 4000, respawn = "Repulse"},
		["Nautilus"]			= { strength = 12,	long_range_radar = 22000, short_range_radar = 4000, respawn = "Flavia P.Falcon"},
		["Phobos M3P"]			= { strength = 19,	long_range_radar = 25000, short_range_radar = 5000, respawn = "Piranha"},
		["Piranha"]				= { strength = 16,	long_range_radar = 25000, short_range_radar = 6000, respawn = "Player Missile Cr."},
		["Player Cruiser"]		= { strength = 40,	long_range_radar = 30000, short_range_radar = 5000, respawn = "Maverick"},
		["Player Missile Cr."]	= { strength = 45,	long_range_radar = 35000, short_range_radar = 6000, respawn = "Atlantis"},
		["Player Fighter"]		= { strength = 7,	long_range_radar = 15000, short_range_radar = 4500, respawn = "Player Cruiser"},
		["Repulse"]				= { strength = 14,	long_range_radar = 38000, short_range_radar = 5000, respawn = "Striker"},
		["Saipan"]				= { strength = 30,	long_range_radar = 25000, short_range_radar = 4500, respawn = "Crucible"},
		["Striker"]				= { strength = 8,	long_range_radar = 35000, short_range_radar = 5000, respawn = "ZX-Lindworm"},
		["ZX-Lindworm"]			= { strength = 8,	long_range_radar = 18000, short_range_radar = 5500, respawn = "Player Fighter"},
	}
	player_ship_names_for = {
		["Atlantis"] =			{"Excaliber","Thrasher","Punisher","Vorpal","Protang","Drummond","Parchim","Coronado"},
		["Benedict"] =			{"Elizabeth","Ford","Vikramaditya","Liaoning","Avenger","Naruebet","Washington","Lincoln","Garibaldi","Eisenhower"},
		["Crucible"] =			{"Sling", "Stark", "Torrid", "Kicker", "Flummox"},
		["Ender"] =				{"Mongo","Godzilla","Leviathan","Kraken","Jupiter","Saturn"},
		["Flavia P.Falcon"] =	{"Ladyhawke","Hunter","Seeker","Gyrefalcon","Kestrel","Magpie","Bandit","Buccaneer"},
		["Hathcock"] =			{"Hayha","Waldron","Plunkett","Mawhinney","Furlong","Zaytsev","Pavlichenko","Pegahmagabow","Fett","Hawkeye","Hanzo"},
		["Kiriya"] =			{"Cavour","Reagan","Gaulle","Paulo","Truman","Stennis","Kuznetsov","Roosevelt","Vinson","Old Salt"},
		["Maverick"] =			{"Angel", "Thunderbird", "Roaster", "Magnifier", "Hedge"},
		["MP52 Hornet"] =		{"Dragonfly","Scarab","Mantis","Yellow Jacket","Jimminy","Flik","Thorny","Buzz"},
		["Nautilus"] =			{"October","Abdiel","Manxman","Newcon","Nusret","Pluton","Amiral","Amur","Heinkel","Dornier"},
		["Phobos M3P"] =		{"Blinder","Shadow","Distortion","Diemos","Ganymede","Castillo","Thebe","Retrograde"},
		["Piranha"] =			{"Razor","Biter","Ripper","Voracious","Carnivorous","Characid","Vulture","Predator"},
		["Player Cruiser"] =	{"Excelsior","Velociraptor","Thunder","Kona","Encounter","Perth","Aspern","Panther"},
		["Player Fighter"] =	{"Buzzer","Flitter","Zippiticus","Hopper","Molt","Stinger","Stripe"},
		["Player Missile Cr."] ={"Projectus","Hurlmeister","Flinger","Ovod","Amatola","Nakhimov","Antigone"},
		["Repulse"] =			{"Fiddler","Brinks","Loomis","Mowag","Patria","Pandur","Terrex","Komatsu","Eitan"},
		["Saipan"] =			{"Atlas", "Bernard", "Alexander", "Retribution", "Sulaco", "Conestoga", "Saratoga", "Pegasus"},
		["Striker"] =			{"Sparrow","Sizzle","Squawk","Crow","Phoenix","Snowbird","Hawk"},
		["ZX-Lindworm"] =		{"Seagull","Catapult","Blowhard","Flapper","Nixie","Pixie","Tinkerbell"},
		["Leftovers"] =			{"Foregone","Righteous","Scandalous"},
	}
end
function setPlayers()
	for i,p in ipairs(getActivePlayerShips()) do
		if player_ship_stats[p:getTypeName()] ~= nil then
			if p.shipScore == nil then
				updatePlayerSoftTemplate(p)
			end
			local already_recorded = false
			for j,dp in ipairs(deployed_players) do
				if p == dp.p then
					already_recorded = true
					break
				end
			end
			if not already_recorded then
				table.insert(deployed_players,{p=p,name=p:getCallSign(),count=1,template=p:getTypeName(),faction=p:getFaction()})
			end
		end
	end
end
function updatePlayerSoftTemplate(p)
	p:onDestruction(playerDestruction)
	p.spawn_x, p.spawn_y = station_headquarters:getPosition()
	p:setPosition(p.spawn_x, p.spawn_y)
	p.shipScore = 24
	p.count = 1
	local temp_type_name = p:getTypeName()
	if temp_type_name ~= nil then
		local p_stat = player_ship_stats[temp_type_name]
		if p_stat ~= nil then
			p.shipScore = player_ship_stats[temp_type_name].strength
			p:setLongRangeRadarRange(player_ship_stats[temp_type_name].long_range_radar)
			p:setShortRangeRadarRange(player_ship_stats[temp_type_name].short_range_radar)
			p.normal_long_range_radar = player_ship_stats[temp_type_name].long_range_radar
			if p.name_set == nil then
				local player_ship_name_list = player_ship_names_for[temp_type_name]
				local player_ship_name = nil
				if player_ship_name_list ~= nil then
					player_ship_name = tableRemoveRandom(player_ship_name_list)
				end
				if player_ship_name == nil then
					player_ship_name = tableSelectRandom(player_ship_names_for["Leftovers"])
				end
				if player_ship_name ~= nil then
					p:setCallSign(player_ship_name)
				end
				p.name_set = true
			end
		end
	end
	if not p:hasWarpDrive() and not p:hasJumpDrive() then
		if temp_type_name == "MP52 Hornet" then
			p:setWarpDrive(true)
			p:setWarpSpeed(1000)
		elseif temp_type_name == "Player Fighter" then
			p:setWarpDrive(true)
			p:setWarpSpeed(950)
			p:setBeam(0,40,0,1000,6,8)
			p:setBeam(1,40,0,900,6,8)
		elseif temp_type_name == "Striker" then
			p:setWarpDrive(true)
			p:setWarpSpeed(900)
		elseif temp_type_name == "Phobos M3P" then
			p:setWarpDrive(true)
			p:setWarpSpeed(850)
		elseif temp_type_name == "ZX-Lindworm" then
			p:setJumpDrive(true)
		end
	end
end
function playerDestruction(self,instigator)
	string.format("")
	for i,dp in ipairs(deployed_players) do
		if self == dp.p and self:getCallSign() == dp.name then
			if dp.count > player_respawn_max then
				globalMessage(string.format(_("msgMainscreen","%s has been destroyed."),self:getCallSign()))
			else
				if player_ship_stats[self:getTypeName()] == nil then
					break
				else
					local respawned_player = PlayerSpaceship():setTemplate(player_ship_stats[self:getTypeName()].respawn):setFaction(dp.faction)
					dp.p = respawned_player
					dp.count = dp.count + 1
					respawned_player:setCallSign(dp.name)
					respawned_player.name_set = true
					respawned_player.spawn_count = dp.count
					respawned_player.spawn_x = self.spawn_x
					respawned_player.spawn_y = self.spawn_y
					respawned_player:setPosition(respawned_player.spawn_x, respawned_player.spawn_y)
					setPlayers()
					globalMessage(string.format(_("msgMainscreen","The %s has respawned %s %i to replace %s."),dp.faction,respawned_player:getCallSign(),dp.count,self:getCallSign()))
					self:transferPlayersToShip(respawned_player)
				end
			end
			if self.councilors ~= nil and self.councilors > 0 then
				globalMessage(_("msgMainscreen","A councilor was destroyed along with the ship."))
				victory("Exuari")
			end
			break
		end
	end
end
function constructEnvironment()
    sun = Planet():setPosition(0, 0):setPlanetRadius(3000):setDistanceFromMovementPlane(-2000):setPlanetAtmosphereTexture("planets/star-1.png"):setPlanetAtmosphereColor(1.0, 1.0, 1.0):onCollision(function(self, collider) collider:takeDamage(5, "kinetic", self:getPosition()) end)
	planet_angle = random(0,360)
	local planet_x, planet_y = vectorFromAngle(planet_angle,60000,true)
    planet = Planet():setPosition(planet_x, planet_y):setPlanetRadius(3000):setDistanceFromMovementPlane(-2000):setPlanetSurfaceTexture("planets/planet-1.png"):setPlanetCloudTexture("planets/clouds-1.png"):setPlanetAtmosphereTexture("planets/atmosphere.png"):setPlanetAtmosphereColor(0.2, 0.2, 1.0):onCollision(function(self, collider) collider:takeDamage(5, "kinetic", self:getPosition()) end)
	planet:setOrbit(sun,-5000)
	local sx, sy = vectorFromAngle(random(0,360),5500,true)	--station x and y coordinates
	station_in_ring = placeStation(planet_x + sx, planet_y + sy,"Pop Sci Fi","CUF"):setOrbit(planet,-800)
	sx, sy = vectorFromAngle(planet_angle + 20,70000,true)
	station_out_belt = placeStation(sx, sy,"Spec Sci Fi","USN"):setOrbit(sun,-5000)
	sx, sy = vectorFromAngle(planet_angle + 180,120000,true)
	station_exuari_target = placeStation(sx, sy,"Sinister","Exuari")
	station_exuari_target.components.ai_controller = {}
	station_exuari_target:orderStandGround()
	sx, sy = vectorFromAngle(random(0,360),5000,true)
	station_headquarters = placeStation(sx, sy, "Science", "Human Navy")
	station_headquarters.components.player_control = {allowed_positions = {"weapons","science"}}
	station_headquarters.components.science_scanner = {delay = 0, max_scanning_delay = 6}
	station_headquarters.components.long_range_radar = {short_range = 9000, long_range = 50000}
	station_headquarters.components.beam_weapons = {}
	station_headquarters.shipScore = 10
	for i=1,5 do	--give stations beam weapons
		local bi = i*3-3	--beam index
		--								   Index,  Arc,	Dir,	   Range, Cycle,Damage						    Index,	Dmg Type
		station_headquarters:setBeamWeapon(bi,		24,bi*24,		3000,	1.5,	20):setBeamWeaponDamageType(bi,		"emp")
		station_headquarters:setBeamWeapon(bi + 1,	24,(bi + 1)*24,	2500,	1.5,	20):setBeamWeaponDamageType(bi + 1,	"kinetic")
		station_headquarters:setBeamWeapon(bi + 2,	24,(bi + 2)*24,	2000,	1.5,	20)
		station_exuari_target:setBeamWeapon(bi,		24,bi*24,		3000,	1.5,	20):setBeamWeaponDamageType(bi,		"emp")
		station_exuari_target:setBeamWeapon(bi + 1,	24,(bi + 1)*24,	2500,	1.5,	20):setBeamWeaponDamageType(bi + 1,	"kinetic")
		station_exuari_target:setBeamWeapon(bi + 2,	24,(bi + 2)*24,	2000,	1.5,	20)		
	end
	for i=0,360 do	--asteroids orbiting planet
		local ax, ay = vectorFromAngle(i,random(8000,12000),true)
		Asteroid():setPosition(planet_x + ax, planet_y + ay):setOrbit(planet,400):setSize(random(10,300))
	end
	local j = 0
	for i=math.floor(planet_angle + 12),math.floor(planet_angle + 72) do	--asteroids orbiting star
		j = j + 1
		for k=1,math.floor(math.abs(60-j)/6) do		--taper the number of them
			local ax, ay = vectorFromAngle(i + random(-1,1),random(55000,65000),true)
			Asteroid():setPosition(ax,ay):setOrbit(sun,-5000):setSize(random(10,300))
		end
	end
	local a_angle = planet_angle + 210	--asteroid blob field placement angle
	initial_angles = {}	--used to calculate clear angles for enemies to make their initial attack
	for j=1,4 do	--make some asteroid blob fields
		local asteroid_list = {}
		local eo_x, eo_y = vectorFromAngle(a_angle,random(20000,35000),true)
		local asteroid_size = random(80,750)
		table.insert(asteroid_list,Asteroid():setPosition(eo_x, eo_y):setSize(asteroid_size))
		local reached_the_edge = false
		repeat
			local overlay = false	--assume random position does not overlay existing asteroid
			local nax, nay = nil	--new asteroid x and y coordinates
			repeat
				overlay = false
				local base_asteroid_index = math.random(1,#asteroid_list)
				local base_asteroid = asteroid_list[base_asteroid_index]
				local bax, bay = base_asteroid:getPosition()	--base asteroid x and y coordinates
				local angle = random(0,360)
				asteroid_size = random(80,750)
				local asteroid_space = (base_asteroid:getSize() + asteroid_size)*random(1.05,1.25)
				nax, nay = vectorFromAngle(angle,asteroid_space,true)
				nax = nax + bax
				nay = nay + bay
				for i,asteroid in ipairs(asteroid_list) do
					if i ~= base_asteroid_index then	--only check if it's not the base asteroid selected
						local cax, cay = asteroid:getPosition()	--check asteroid for overlay x and y coordinates
						local asteroid_distance = distance(cax,cay,nax,nay)
						if asteroid_distance < asteroid_space then
							overlay = true
							break
						end
					end
				end
			until(not overlay)
			table.insert(asteroid_list,Asteroid():setPosition(nax,nay):setSize(asteroid_size))
			if distance(eo_x,eo_y,nax,nay) > 10000 then
				reached_the_edge = true
			end
		until(reached_the_edge)
		local prev_angle = a_angle	--save current angle to previous angle for gap angle calculation
		a_angle = a_angle + 90 + random(-20,20)
		table.insert(initial_angles,(prev_angle + a_angle)/2)
	end
end
function getCurrentOrders()
	addCommsReply(_("orders-comms","What are my current orders?"),function()
		local primary_orders = string.format(_("orders-comms","Defend headquarters stations:\nHuman Navy: %s\nUSN: %s\nCUF: %s\n"),station_headquarters:getCallSign(),station_out_belt:getCallSign(),station_in_ring:getCallSign())
		if #initial_attack < 1 then
			if not councilors_delivered then
				primary_orders = string.format(_("orders-comms","%s\nTransport councilors from stations %s in sector %s and %s in sector %s to station %s."),primary_orders,station_in_ring:getCallSign(),station_in_ring:getSectorName(),station_out_belt:getCallSign(),station_out_belt:getSectorName(),station_headquarters:getCallSign())
			end
		end
		if construction_zone ~= nil then
			if forward_station_constructed then
				primary_orders = string.format(_("orders-comms","%s\nDestroy Exuari station %s in sector %s."),primary_orders,station_exuari_target:getCallSign(),station_exuari_target:getSectorName())
			else
				primary_orders = string.format(_("orders-comms","%s\nProtect equipment freighter %s on her journey to construct a forward station in sector %s."),primary_orders,player_freighter:getCallSign(),getSectorName(station_forward_x,station_forward_y))
			end
		end
		setCommsMessage(primary_orders)
		addCommsReply(_("Back"), commsStation)
	end)
end
function addFleet(x,y,fleet)
	local f = spawnRandomArmed(x,y)
	for i,ship in ipairs(f) do
		ship:setFaction("Exuari"):orderFlyTowards(station_headquarters:getPosition())
		table.insert(fleet,ship)
	end
end
function scrubList(list)
	for i,ship in ipairs(list) do
		if ship == nil or not ship:isValid() then
			list[i] = list[#list]
			list[#list] = nil
			break
		end
	end
end
function update(delta)
    if delta == 0 then
    	return
    end
    if #getActivePlayerShips() < 2 and player_ships_present_check == nil then
    	globalMessage(string.format(_("msgMainscreen","You forgot to add a player ship.\nThe Human Navy Small Station %s is insufficient."),station_headquarters:getCallSign()))
    	victory("Exuari")
    end
    player_ships_present_check = "done"
    if station_headquarters == nil or not station_headquarters:isValid() then
    	globalMessage(_("msgMainscreen","Your headquarters station has been destroyed.\nMourning required."))
    	victory("Exuari")
    elseif station_in_ring == nil or not station_in_ring:isValid() then
    	globalMessage(_("msgMainscreen","CUF headquarters station has been destroyed.\nCrew executed."))
    	victory("Exuari")
    elseif station_out_belt == nil or not station_out_belt:isValid() then
    	globalMessage(_("msgMainscreen","USN headquarters station has been destroyed.\nCourt martial pending."))
    	victory("Exuari")
    end
    if station_exuari_target == nil or not station_exuari_target:isValid() then
    	globalMessage(_("msgMainscreen","You destroyed the aggressive Exuari station.\nCongratulations!"))
    	victory("Human Navy")
    end
	if starting_players == nil then
		starting_players = #getActivePlayerShips()
		allowNewPlayerShips(false)
	end
    if initial_attack == nil then
		initial_attack = {}
		local ex, ey = vectorFromAngle(tableRemoveRandom(initial_angles),30000,true)
		addFleet(ex, ey, initial_attack)
		ex, ey = vectorFromAngle(tableRemoveRandom(initial_angles),30000,true)
		addFleet(ex, ey, initial_attack)
		ex, ey = vectorFromAngle(tableRemoveRandom(initial_angles),30000,true)
		addFleet(ex, ey, initial_attack)
		for i,p in ipairs(getActivePlayerShips()) do
			p:addToShipLog(string.format(_("goal-shipLog","Defend %s from the approaching attackers. The station has beams, but the automation is not present. You should send a crew member to %s to operate the weapons console."),station_headquarters:getCallSign(),station_headquarters:getCallSign()),"Magenta")
		end
    else
    	scrubList(initial_attack)
    	if #initial_attack < 1 then
    		if station_headquarters.councilors == nil then
    			station_headquarters.councilors = 0
    			station_in_ring.councilors = 1
    			station_out_belt.councilors = 1
    			for i,p in ipairs(getActivePlayerShips()) do
    				p:addReputationPoints(20)
    				p:addToShipLog(string.format(_("goal-shipLog","Dock with stations %s in sector %s and %s in sector %s. Pick up the councilors residing there. Bring them to station %s for an important meeting about the Exuari threat."),station_in_ring:getCallSign(),station_in_ring:getSectorName(),station_out_belt:getCallSign(),station_out_belt:getSectorName(),station_headquarters:getCallSign()),"Magenta")
    			end
    		end
    	end
    end
    if station_headquarters.councilors ~= nil and station_headquarters.councilors < 2 then
    	for i,p in ipairs(getActivePlayerShips()) do
    		local councilor_stations = {station_in_ring, station_out_belt}
    		for s,c_station in ipairs(councilor_stations) do
				if c_station.councilors > 0 then
					if p:isDocked(c_station) then
						if p.councilors == nil then
							p.councilors = 0
						end
						p.councilors = p.councilors + 1
						c_station.councilors = 0
						for j,pm in ipairs(getActivePlayerShips()) do	--loop through players to deliver message (pm)
							if p == pm then
								pm:addToShipLog(string.format(_("goal-shipLog","The councilor on station %s boards your ship."),c_station:getCallSign()),"Magenta")
							else
								pm:addToShipLog(string.format(_("goal-shipLog","The councilor on station %s boards %s."),c_station:getCallSign(),p:getCallSign()),"Magenta")
							end
							p:addReputationPoints(20)
						end
						if second_attack == nil then
							second_attack = {}
						end
    					local ex, ey = vectorFromAngle(planet_angle + 180,60000,true)
    					addFleet(ex, ey, second_attack)
					end
				end
			end
			if p:isDocked(station_headquarters) then
				if p.councilors ~= nil and p.councilors > 0 then
					for j,pm in ipairs(getActivePlayerShips()) do	--loop through players to deliver message (pm)
						if p == pm then
							if p.councilors > 1 then
								pm:addToShipLog(string.format(_("goal-shipLog","You delivered the councilors to station %s."),station_headquarters:getCallSign()),"Magenta")
							else
								pm:addToShipLog(string.format(_("goal-shipLog","You delivered a councilor to station %s."),station_headquarters:getCallSign()),"Magenta")
							end
						else
							if p.councilors > 1 then
								pm:addToShipLog(string.format(_("goal-shipLog","%s delivered the councilors to station %s."),p:getCallSign(),station_headquarters:getCallSign()),"Magenta")
							else
								pm:addToShipLog(string.format(_("goal-shipLog","%s delivered a councilor to station %s."),p:getCallSign(),station_headquarters:getCallSign()),"Magenta")
							end
						end
						p:addReputationPoints(20)
					end
					station_headquarters.councilors = station_headquarters.councilors + p.councilors
					p.councilors = 0
				end
			end
   		end
    end
    if station_headquarters.councilors ~= nil and station_headquarters.councilors >= 2 then
    	if not councilors_delivered then
			for i,p in ipairs(getActivePlayerShips()) do
				p:addToShipLog(string.format(_("goal-shipLog","All the councilors on station %s meet in the conference room to devise a strategy around the Exuari threat."),station_headquarters:getCallSign()),"Magenta")
			end
			local ex, ey = vectorFromAngle(planet_angle + 180,60000,true)
			addFleet(ex, ey, second_attack)
			councilors_delivered = true
		end
    end
    if councilors_delivered then
    	scrubList(second_attack)
    	if #second_attack < 1 then
    		if construction_zone == nil then
				station_forward_x, station_forward_y = vectorFromAngle(planet_angle + 180,90000,true)
				construction_zone = Zone():setPoints(station_forward_x+500,station_forward_y+500,station_forward_x-500,station_forward_y+500,station_forward_x-500,station_forward_y-500,station_forward_x+500,station_forward_y-500):setColor(128,128,128)
				inside_count = 0
				local freighter_names = {"Jenny","Sally","Kelly","Milly","Tracy","Lilly","Betty","Dolly","Fanny","Molly","Nelly","Polly","Tammy"}
				player_freighter = CpuShip():setTemplate("Equipment Jump Freighter 3"):setFaction("Human Navy"):setCallSign(tableSelectRandom(freighter_names)):setPosition(station_headquarters:getPosition())
				player_freighter.components.ai_controller = nil
				player_freighter.components.waypoints = {}
				player_freighter.components.player_control = {allowed_positions = {"helms","science"}}
				player_freighter.components.science_scanner = {delay = 0, max_scanning_delay = 6}
				player_freighter.components.long_range_radar = {short_range = 4000, long_range = 16000}
				player_freighter.components.custom_ship_functions = {}
				player_freighter:commandAddWaypoint(station_forward_x, station_forward_y):setScannedByFaction("Human Navy",true)
				player_freighter.shipScore = 5
				for i,p in ipairs(getActivePlayerShips()) do
					p:addToShipLog(string.format(_("goal-shipLog","The councilors direct you to escort equipment freighter %s to the designated construction zone in sector %s. A forward base will be constructed there to facilitate the destruction of the aggressive Exuari station sending attack ships against us. We were unable to crew the freighter, so you will need to send over one of your crew."),player_freighter:getCallSign(),getSectorName(station_forward_x, station_forward_y)),"Magenta")
				end
			end
    	end
    end
    if not forward_station_constructed then
		if construction_zone ~= nil then
			if player_freighter ~= nil and player_freighter:isValid() then
				if construction_zone:isInside(player_freighter) then
					inside_count = inside_count + 1
					if inside_count > 50 then
						station_forward = placeStation(station_forward_x, station_forward_y, "History", "Human Navy")
						station_forward.components.ai_controller = {}
						station_forward:orderStandGround()
						for i=1,5 do
							local bi = i*3-3
							--						   Index,  Arc,	Dir,	   Range, Cycle,Damage						    Index,	Dmg Type
							station_forward:setBeamWeapon(bi,		24,bi*24,		3000,	1.5,	20):setBeamWeaponDamageType(bi,		"emp")
							station_forward:setBeamWeapon(bi + 1,	24,(bi + 1)*24,	2500,	1.5,	20):setBeamWeaponDamageType(bi + 1,	"kinetic")
							station_forward:setBeamWeapon(bi + 2,	24,(bi + 2)*24,	2000,	1.5,	20)
						end
						forward_station_constructed = true
						for i,p in ipairs(getActivePlayerShips()) do
							p:addToShipLog(string.format(_("goal-shipLog","%s provided the supplies for the construction of forward station %s. Use %s as a base of operations to destroy Exuari station %s in sector %s."),player_freighter:getCallSign(),station_forward:getCallSign(),station_forward:getCallSign(),station_exuari_target:getCallSign(),station_exuari_target:getSectorName()),"Magenta")
						end
					end
				else
					inside_count = 0
				end
			else
				globalMessage(_("msgMainscreen","The freighter you were supposed to protect was destroyed."))
				victory("Exuari")
			end
		end
	end
	if construction_zone ~= nil then
		scrubList(final_fleet)
		if enemy_wave_time == nil then
			enemy_wave_time = getScenarioTime() + delay_interval + random(1,10)
			if #final_fleet < 10 then
				local fleet = spawnRandomArmed(station_exuari_target:getPosition())
				for i,ship in ipairs(fleet) do
					ship:setFaction("Exuari"):orderFlyTowards(station_headquarters:getPosition())
					table.insert(final_fleet,ship)
				end
				delay_interval = delay_interval + 60
			end
		end
		if getScenarioTime() > enemy_wave_time then
			enemy_wave_time = nil
		end
	end
	for i,p in ipairs(getActivePlayerShips()) do
		local name_banner = string.format(_("nameHelm-tab","%s in %s"),p:getCallSign(),p:getSectorName())
		if p.spawn_count ~= nil and p.spawn_count > 1 then
			name_banner = string.format(_("nameHelm-tab","%s %i in %s"),p:getCallSign(),p.spawn_count,p:getSectorName())
		end
		p:addCustomInfo("Helms","ship_name_banner_hlm",name_banner,1)
		p:addCustomInfo("Relay","ship_name_banner_rel",name_banner,1)
		p:addCustomInfo("Tactical","ship_name_banner_tac",name_banner,1)
		p:addCustomInfo("Operations","ship_name_banner_ops",name_banner,1)
		if p:getWeaponTubeCount() > 0 then
			p.tube_size = ""
			for i=1,p:getWeaponTubeCount() do
				p.tube_size = string.format("%s%s",p.tube_size,tube_letter[p:getTubeSize(i-1)])
			end
			local tube_size_banner = string.format(_("tube-tabWeapon","%s tubes: %s"),p:getCallSign(),p.tube_size)
			if #p.tube_size == 1 then
				tube_size_banner = string.format(_("tube-tabWeapon","%s tube: %s"),p:getCallSign(),p.tube_size)
			end
			p:addCustomInfo("Weapons","tube_size_banner_wea",tube_size_banner,2)
			p:addCustomInfo("Tactical","tube_size_banner_tac",tube_size_banner,2)
		end
	end
end