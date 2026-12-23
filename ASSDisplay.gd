class_name SubStationAlphaDisplay
extends Control

# Currently, these do not work. Please ignore them
@export var default_sub_pos: Vector2 = Vector2.ZERO
@export_file var path: String = "": set = set_sub_path
@export var use_formatting: bool = true
@export var use_parsed_pos: bool = true

var test: RichTextLabel
var sub_playback_pos: float = 0
var sub_playback_pos_past: float = 0
var subFile
# This is for "timerStatus"
# 0 = not started yet
# 1 = started timer but not text
# 2 = Started Text and Timer
# 3 = ended timer and text
# 4 = started timer but not text (paused)
# 5 = Started Text and Timer (paused)
# 6 = reset (positive)
# 7 = reset (negative)
var timerStatus = []
var dialog = {}
var styles = {}
var fonts = {}
var timers = []
var texts = []
var fallBackFont = ""
var paused = true
var setsubposlocked = false
var initlocked = false
var initalized = false

signal subs_initalized

var SubMetadata = {
	EventLine = 0,
	stylesLine = 0,
	Res = Vector2.ZERO,
	ResRatio = Vector2.ZERO
}
# Stores the info for active subtitles
var ActiveSubInfo = {}


func _enter_tree() -> void:
	InitSubs()

# Playback pos
func _process(delta: float) -> void:
	if !paused:
		sub_playback_pos_past = sub_playback_pos
		sub_playback_pos = sub_playback_pos+delta

# Exits and removes all timers gracefully (hopefully)
func _exit_tree() -> void:
	for i in range(len(timers)):
		if timerStatus[i] == 1 || timerStatus[i] == 4:
			timers[i].timeout.emit()
			timers[i].timeout.emit()
		elif timerStatus[i] == 2 || timerStatus[i] == 5:
			timers[i].timeout.emit()

func set_sub_path(new_path: String) -> void:
	path = new_path

# Run this after a path is set
func InitSubs():
	# Just making sure that the file type is right
	if path != "":
		if !path.ends_with(".ass"):
			if !path.ends_with(".ssa"):
				print("Invaild format, please use \".ass\"")
				return
			else:
				print("Make sure your \".ssa\" file is on verison \"4+\" as that is the only support version as of now")
				print("Using older versions might cause issues to occur")
		while initlocked == true:
			await get_tree().create_timer(1).timeout
		initlocked = true
		#reset variables and timers
		for i in range(len(timers)):
			if timerStatus[i] == 1 || timerStatus[i] == 4:
				timers[i].timeout.emit()
				timers[i].timeout.emit()
			elif timerStatus[i] == 2 || timerStatus[i] == 5:
				timers[i].timeout.emit()
		subFile = ""
		dialog = {}
		styles = {}
		timers = []
		texts = []
		timerStatus = []
		SubMetadata = {
			EventLine = 0,
			stylesLine = 0,
			Res = Vector2.ZERO,
			ResRatio = Vector2.ZERO,
			Warpstyle = 0
		}
		# Reading the file
		var F = FileAccess.open(path,  FileAccess.READ)
		if F == null:
			print("Failed to Initalize Subtitles, path not found")
			initlocked = false
			initalized = false
			return
		var f = F.get_as_text()
		subFile = f.split("\n")
		var Sformat
		var Eformat
		# Important lines to read
		for i in range(len(subFile)):
			if SubMetadata["EventLine"] > 0 && SubMetadata["Res"].y > 0:
				break
			if subFile[i].contains("[Events]"):
				SubMetadata["EventLine"] = i
				Eformat = subFile[i+1].replace("Format: ", "").split(",")
				#print(Eformat)
			if subFile[i].contains("[V4+ Styles]") or subFile[i].contains("[V4 Styles]"):
				# Puttin V4 because from what I've seen it doesn't look too different from 
				SubMetadata["stylesLine"] = i
				Sformat = subFile[i+1].replace("Format: ", "").split(",")
				#print(Sformat)
			if subFile[i].contains("PlayResX"):
				var x: String = subFile[i]
				x.replace("PlayRes", "")
				SubMetadata["Res"].x = int(x) 
			if subFile[i].contains("PlayResY"):
				var y: String = subFile[i]
				y.replace("PlayRes", "")
				SubMetadata["Res"].y = int(y) 
			if subFile[i].contains("Warpstyle"):
				var y: String = subFile[i]
				y.replace("Warpstyle: ", "")
				SubMetadata["Warpstyle"] = int(y)
		#This subtitle is mainly made for 16:9, but it might work with another res
		SubMetadata["ResRatio"].x = self.size.x/SubMetadata["Res"].x
		SubMetadata["ResRatio"].y = self.size.y/SubMetadata["Res"].y
		if !SubMetadata["ResRatio"].x == SubMetadata["ResRatio"].y:
			print("The useable area's ratio is not equal to the subtitles's ratio. Plugin is likely to break.")
			print("Ratio Difference: " + str(SubMetadata["ResRatio"]))
		#dialog
		#print(path)
		for i in range(len(subFile)-SubMetadata["EventLine"]-2):
			if subFile[i+SubMetadata["EventLine"]+2].contains("Dialogue"):
				var line = subFile[i+SubMetadata["EventLine"]+2].split(",")
				dialog[str(i)] = {}
				for n in range(len(Eformat)):
					if Eformat[n].replace(" ", "") == "Text":
						if len(line) > len(Eformat):
							#print("Somethings wrong")
							var tmp = line[n] 
							for b in range(len(line)-len(Eformat)):
								var check = false
								for m in range(len(Eformat)):
									if line[n+b] == Eformat[m]:
										check = true
										#print("Chekc true")
								if check == true:
									continue
								if line[n+b] != "":
									tmp += "," + line[n+b+1]
							dialog[str(i)].merge({"Text": tmp})
							continue
						else:
							dialog[str(i)].merge({Eformat[n].replace(" ", "").replace("\\r", ""): line[n]})
							#print(Eformat[n].replace(" ", "").replace("\\r", ""))
							continue
							#print("Something's right")
							
					dialog[str(i)].merge({Eformat[n].replace(" ", "").replace("\\r", ""): line[n]})
				timers.append(SubStationAlphaTimer.new())
				texts.append(RichTextLabel)
				timerStatus.append(0)
		#styles
		for i in range(len(subFile)-SubMetadata["stylesLine"]-(len(subFile)-SubMetadata["EventLine"])-2):
			var nameline
			if subFile[i+SubMetadata["stylesLine"]+2].contains("Style"):
				for n in range(len(Sformat)):
					if Sformat[n] == "Name":
						nameline = n
						break
				var line = subFile[i+SubMetadata["stylesLine"]+2].split(",")
				styles[line[nameline].replace("Style: ", "")] = {}
				for n in range(len(Sformat)):
					if n == nameline:
						continue
					styles[line[nameline].replace("Style: ", "")].merge({Sformat[n].replace(" ", ""): line[n]})
		print("Subs initalized, there are ", len(dialog.keys()), " lines of dialogue")
		initlocked = false
		initalized = true
		subs_initalized.emit()
	else:
		print("Failed to Initalize Subtitles, missing path")
		initlocked = false
		initalized = false
		return
	
func play(reset: bool = false):
	if !initalized:
		print("Awaiting Init...")
		await subs_initalized
	for i in range(len(dialog.keys())):
		if reset:
			if _time_to_float(dialog[str(i)]["Start"]) > sub_playback_pos:
				_play_instance(i)
		else:
			if !timerStatus[i] == 3:
				if paused:
					_play_instance(i)
					paused = true
				elif sub_playback_pos > 0.01:
					if _time_to_float(dialog[str(i)]["Start"]) > sub_playback_pos:
						_play_instance(i)
				else:
					_play_instance(i)
	paused = false	
			
func _play_instance(i: int):
	if timerStatus[i] == 0:
		timers[i].set_name("BeforeTimer"+ str(i))
		add_child(timers[i])
		timers[i].wait_time = _time_to_float(dialog[str(i)]["Start"]) - sub_playback_pos
		timers[i].start()
		timerStatus[i] = 1
		timers[i].timeout.connect(func():
			#print("Starting Subs ", i)
			var timeleft = timers[i].time_left
			timers[i].queue_free()
			timers[i] = SubStationAlphaTimer.new()
			timers[i].set_name("PlaytimeTimer"+ str(i))
			add_child(timers[i])
			timers[i].wait_time = (_time_to_float(dialog[str(i)]["End"]) - _time_to_float(dialog[str(i)]["Start"])) + timeleft
			timers[i].start()
			texts[i] = RichTextLabel.new()
			if timers[i].wait_time > 0:
				ActiveSubInfo[str(i)] = {}
				texts[i].text = dialog[str(i)]["Text"]
				texts[i].bbcode_enabled = true
				texts[i].scroll_active = false
				if dialog[str(i)].has("Style"):
					_style(texts[i], dialog[str(i)]["Style"], i)
				_overrides(texts[i], i)
				add_child(texts[i])
				timerStatus[i] = 2
			timers[i].timeout.connect(func():
				#print("Ending Subs ", i)
				_avoidOverlap(i, texts[i], 1)
				ActiveSubInfo.erase(str(i))
				remove_child(texts[i])
				remove_child(timers[i])
				texts[i].queue_free()
				timers[i].queue_free()
				timerStatus[i] = 3))
	elif timerStatus[i] == 4 or timerStatus[i] == 5:
		timers[i].set_paused(false)
		if timerStatus[i] == 4:
			timerStatus[i] = 1
		elif timerStatus[i] == 5:
			timerStatus[i] = 2
			
func pause():
	paused = true
	for i in range(len(timers)):
		if timerStatus[i] == 1 or timerStatus[i] == 2:
			timers[i].set_paused(true)
			timerStatus[i] += 3
	
func _style(text: RichTextLabel, Stylename: String, Index: int):
	var FinalText: RichTextLabel = text
	FinalText.size.x = size.x*0.92
	FinalText.size.y = size.y*0.92
	FinalText.position = Vector2(50*size.x/960, 28.125*size.y/540)
	#print(styles[Stylename])
	var stylebox = StyleBoxEmpty.new()
	if styles.has(Stylename):
		#Font
		if styles[Stylename].has("Fontsize"):
			FinalText.add_theme_font_size_override("normal_font_size", (SubMetadata["ResRatio"].x/1.2)*float(styles[Stylename]["Fontsize"]))
			FinalText.add_theme_font_size_override("italics_font_size", (SubMetadata["ResRatio"].x/1.2)*float(styles[Stylename]["Fontsize"]))
			FinalText.add_theme_font_size_override("bold_font_size", (SubMetadata["ResRatio"].x/1.2)*float(styles[Stylename]["Fontsize"]))
			FinalText.add_theme_font_size_override("bold_italics_font_size", (SubMetadata["ResRatio"].x/1.2)*float(styles[Stylename]["Fontsize"]))
			ActiveSubInfo[str(Index)].merge({"Fontsize": (SubMetadata["ResRatio"].x/1.2)*float(styles[Stylename]["Fontsize"])}, true)
		if styles[Stylename].has("ScaleX") and styles[Stylename].has("ScaleY"):
			FinalText.size.x = FinalText.size.x * (int(styles[Stylename]["ScaleX"])/100)
			FinalText.size.y = FinalText.size.y * (int(styles[Stylename]["ScaleY"])/100)
		if styles[Stylename].has("Fontname"):
			if fonts.has(styles[Stylename]["Fontname"]):
				FinalText.add_theme_font_override("normal_font",fonts[styles[Stylename]["Fontname"]])
				if fonts.has(styles[Stylename]["Fontname"]+" bold"):
					FinalText.add_theme_font_override("bold_font",fonts[styles[Stylename]["Fontname"]+" bold"])
				else:
					FinalText.add_theme_font_override("bold_font",fonts[styles[Stylename]["Fontname"]])
				if fonts.has(styles[Stylename]["Fontname"]+" italics"):
					FinalText.add_theme_font_override("italics_font",fonts[styles[Stylename]["Fontname"]+" italics"])
					if fonts.has(styles[Stylename]["Fontname"]+" italics bold"):
						FinalText.add_theme_font_override("bold_italics_font",fonts[styles[Stylename]["Fontname"]+" italics bold"])
					else:
						FinalText.add_theme_font_override("bold_italics_font",fonts[styles[Stylename]["Fontname"]+" italics"])
				else:
					FinalText.add_theme_font_override("italics_font",fonts[styles[Stylename]["Fontname"]])
					FinalText.add_theme_font_override("bold_italics_font",fonts[styles[Stylename]["Fontname"]])
			else:
				if fallBackFont != "" and fonts.has(fallBackFont):
					FinalText.add_theme_font_override("normal_font",fonts[fallBackFont])
		else:
			if fallBackFont != "" and fonts.has(fallBackFont):
				FinalText.add_theme_font_override("normal_font",fonts[fallBackFont])
			
		if styles[Stylename].has("Alignment"):
			_alignment(int(styles[Stylename]["Alignment"]),text,Index)
		
		#Basic styling
		if styles[Stylename].has("Underline"):
			if int(styles[Stylename]["Underline"]) == 1:
				FinalText.text = "[u]" + FinalText.text
		if styles[Stylename].has("Strikeout"):
			if int(styles[Stylename]["Strikeout"]) == 1:
				FinalText.text = "[s]" + FinalText.text
		if styles[Stylename].has("Italic"):
			if int(styles[Stylename]["Italic"]) == 1:
				FinalText.text = "[i]" + FinalText.text
		if styles[Stylename].has("Bold"):
			if int(styles[Stylename]["Bold"]) == 1:
				FinalText.text = "[b]" + FinalText.text
		#Border Style
		if styles[Stylename].has("BorderStyle"):
			if int(styles[Stylename]["BorderStyle"]) == 1:
				if styles[Stylename].has("Outline"):
					FinalText.add_theme_constant_override("outline_size", (SubMetadata["ResRatio"].x*3)*float(styles[Stylename]["Outline"])*1.5)
				if styles[Stylename].has("Shadow"):
					FinalText.add_theme_constant_override("shadow_outline_size", (SubMetadata["ResRatio"].x*3)*float(styles[Stylename]["Shadow"]))
					FinalText.add_theme_constant_override("shadow_offset_x", SubMetadata["ResRatio"].x*1.5)
					FinalText.add_theme_constant_override("shadow_offset_y", SubMetadata["ResRatio"].x*1.5)
				stylebox.content_margin_bottom = (SubMetadata["ResRatio"].x*3)*float(styles[Stylename]["Outline"])*1.5
				stylebox.content_margin_left = (SubMetadata["ResRatio"].x*3)*float(styles[Stylename]["Outline"])*1.5
				stylebox.content_margin_right = (SubMetadata["ResRatio"].x*3)*float(styles[Stylename]["Outline"])*1.5
				stylebox.content_margin_top = (SubMetadata["ResRatio"].x*3)*float(styles[Stylename]["Outline"])*1.5
			
		#colors
		if styles[Stylename].has("PrimaryColour"):
			if styles[Stylename]["PrimaryColour"].contains("&H"):
				var tmp: Color = Color.html(styles[Stylename]["PrimaryColour"].replace("&H", ""))
				var col: Color = Color(tmp.a, tmp.b, tmp.g, tmp.inverted().r)
				FinalText.add_theme_color_override("default_color", col)
		if styles[Stylename].has("SecondaryColour"):	
			if styles[Stylename]["SecondaryColour"].contains("&H"):
				var tmp: Color = Color.html(styles[Stylename]["SecondaryColour"].replace("&H", ""))
				var col: Color = Color(tmp.a, tmp.b, tmp.g, tmp.inverted().r)
				FinalText.add_theme_color_override("font_selected_color", col)
		if styles[Stylename].has("OutlineColour"):
			if styles[Stylename]["OutlineColour"].contains("&H"):
				var tmp: Color = Color.html(styles[Stylename]["OutlineColour"].replace("&H", ""))
				var col: Color = Color(tmp.a, tmp.b, tmp.g, tmp.inverted().r)
				FinalText.add_theme_color_override("font_outline_color", col)		
		if styles[Stylename].has("BackColour"):
			if styles[Stylename]["BackColour"].contains("&H"):
				var tmp: Color = Color.html(styles[Stylename]["BackColour"].replace("&H", ""))
				var col: Color = Color(tmp.a, tmp.b, tmp.g, tmp.inverted().r)
				FinalText.add_theme_color_override("font_shadow_color", col)
		
		FinalText.add_theme_stylebox_override("normal", stylebox)
		return FinalText
	else:
		print("Failed to style, style not found")
		return

func _overrides(text: RichTextLabel, Index: int):
	var FinalText: RichTextLabel = text
	var newPos
	var newPosMove
	var isPositioningActive = false
	FinalText.text = FinalText.text.replace("\\N","\n")
	FinalText.text = FinalText.text.replace("\\n","\n")
		
		
	if FinalText.text.contains("{"):
		var FoundOverride = false
		var Overrides = []
		var newOverrides = []
		var tmp = ""
		var textArray = FinalText.text.split()
		for i in range(len(textArray)):
			if !FoundOverride:
				if textArray[i].contains("{") == false:
					continue
				else:
					FoundOverride = true
			else:
				if textArray[i].contains("}") == false:
					tmp += textArray[i]
				else:
					FoundOverride = false
					Overrides.append(tmp)
					tmp = ""
					newOverrides.append("")
		for i in range(len(Overrides)):
			var OSplit = Overrides[i].split()
			#styling overrides
			if Overrides[i].contains("\\an"):
				var al = int(Overrides[i][Overrides[i].find("\\an")+3])
				_alignment(al,text,Index)
				
			#basic stuff
			if Overrides[i].contains("\\i"):
				if Overrides[i].contains("\\i1"):
					newOverrides[i] = newOverrides[i] + "[i]"
				elif Overrides[i].contains("\\i0"):
					newOverrides[i] = newOverrides[i] + "[/i]"
				else: 
					pass
					#newOverrides[i] = newOverrides[i] + "[i]"
					
			if Overrides[i].contains("\\u"):
				if Overrides[i].contains("\\u1"):
					newOverrides[i] = newOverrides[i] + "[u]"
				elif Overrides[i].contains("\\u0"):
					newOverrides[i] = newOverrides[i] + "[/u]"
				else:
					pass 
					#newOverrides[i] = newOverrides[i] + "[u]"
			
			if Overrides[i].contains("\\b"):
				if Overrides[i].contains("\\b1"):
					newOverrides[i] = newOverrides[i] + "[b]"
				elif Overrides[i].contains("\\b0"):
					newOverrides[i] = newOverrides[i] + "[/b]"
				else:
					pass 
					#newOverrides[i] = newOverrides[i] + "[b]"
			
			if Overrides[i].contains("\\s"):
				if Overrides[i].contains("\\s1"):
					newOverrides[i] = newOverrides[i] + "[s]"
					pass
				elif Overrides[i].contains("\\s0"):
					newOverrides[i] = newOverrides[i] + "[/s]"
					pass
				else: 
					#newOverrides[i] = newOverrides[i] + "[s]"
					pass
			#font
			if Overrides[i].contains("\\fs"):
				var fp = int(Overrides[i].find("\\fs"))+3
				var fs = 0
				tmp = ""
				
				for n in range(len(OSplit)-fp):
					if !OSplit[n+fp].is_valid_int() && !OSplit[n+fp]:
						if OSplit[n+fp] == ".":
							tmp += "."
							continue
						else:
							break
						break
					if OSplit[n+fp] != "\\" and OSplit[n+fp] != "}":
						tmp += OSplit[n+fp]
					else:
						break
				fs=int(tmp)
				newOverrides[i] = newOverrides[i] + "[font_size=" + str((SubMetadata["ResRatio"].x/1.2)*fs) + "]"
				ActiveSubInfo[str(Index)].merge({"Fontsize": (SubMetadata["ResRatio"].x/1.2)*fs}, true)
			
			if Overrides[i].contains("\\fn"):
				var fp = int(Overrides[i].find("\\fn"))+3
				var fn = 0
				tmp = ""
				for n in range(len(OSplit)-fp):
					if OSplit[n+fp] != "\\" and OSplit[n+fp] != "}":
							tmp += OSplit[n+fp]
					else:
						break
				#print("Request font change to: " + tmp)
				if fonts.has(tmp):
					#FinalText.add_theme_font_override("normal_font",fonts[tmp])
					FinalText.push_font(fonts[tmp])
					#print("font applied: " + FinalText.get_theme_font("normal_font").get_font_name())
					if fonts.has(tmp+" bold"):
						FinalText.add_theme_font_override("bold_font",fonts[tmp + " bold"])
					if fonts.has(tmp+" italics"):
						FinalText.add_theme_font_override("italics_font",fonts[tmp+" italics"])
					if fonts.has(tmp+" italics bold"):
						FinalText.add_theme_font_override("bold_italics_font",fonts[tmp+" italics"])
			
			if Overrides[i].contains("\\bord"):
				var bp = int(Overrides[i].find("\\bord"))+5
				var bsize
				tmp = ""
				for n in range(len(OSplit)-bp):
					if !OSplit[n+bp].is_valid_int() && !OSplit[n+bp]:
						if OSplit[n+bp] == ".":
							tmp += "."
							continue
						else:
							break
						break
					if OSplit[n+bp] != "\\" and OSplit[n+bp] != "}":
						tmp += OSplit[n+bp]
					else:
						break
				bsize = int(tmp)
				newOverrides[i] = newOverrides[i] + "[outline_size=" + str((SubMetadata["ResRatio"].x*3)*bsize*1.5) + "]"
						
			# Transform
			if Overrides[i].contains("\\pos("):
				var posp = int(Overrides[i].find("\\pos("))+5
				tmp = ["", ""]
				var onx = true
				for n in range(len(OSplit)-posp):
					if OSplit[n+posp] == ",":
						onx = false
						continue
					if OSplit[n+posp] != ")":
						if onx:
							tmp[0] += OSplit[n+posp]
						else:
							tmp[1] += OSplit[n+posp]
					else:
						break
				FinalText.autowrap_mode = 0
				FinalText.fit_content = true
				FinalText.size = Vector2.ZERO
				isPositioningActive = true
				newPos = Vector2(int(tmp[0])*SubMetadata["ResRatio"].x, int(tmp[1])*SubMetadata["ResRatio"].y)
				
			if Overrides[i].contains("\\frz"):
				var frp = int(Overrides[i].find("\\frz"))+4
				var fr = 0
				tmp = ""
				
				for n in range(len(OSplit)-frp):
					if !OSplit[n+frp].is_valid_int():
						if OSplit[n+frp] == ".":
							tmp += "."
							continue
						else:
							break
					if OSplit[n+frp] != "\\":
						tmp += OSplit[n+frp]
					else:
						break
				fr=float(tmp)
				FinalText.rotation_degrees = -fr
			
			#color
			if Overrides[i].contains("\\c&H") or Overrides[i].contains("\\1c&H"):
				var colpos
				if Overrides[i].contains("\\1c&H"):
					colpos = int(Overrides[i].find("\\1c&H"))+5
				else:
					colpos = int(Overrides[i].find("\\c&H"))+4
				var col = ["", "", ""]
				var colLoop = 0
				for n in range(3):
					for b in range(2):
						col[n] += OSplit[colpos+colLoop]
						colLoop += 1
				var FinalColor = col[2] + col[1] + col[0]
				newOverrides[i] = newOverrides[i] + "[color=" + "#" + FinalColor + "]"
				#print("[color=" + "#" + FinalColor + "]")
			
			if Overrides[i].contains("\\3c&H"):
				var colpos = int(Overrides[i].find("\\3c&H"))+5
				var col = ["", "", ""]
				var colLoop = 0
				for n in range(3):
					for b in range(2):
						col[n] += OSplit[colpos+colLoop]
						colLoop += 1
				var FinalColor = col[2] + col[1] + col[0]
				newOverrides[i] = newOverrides[i] + "[outline_color=" + "#" + FinalColor + "]"
				#print("[color=" + "#" + FinalColor + "]")
			
			if Overrides[i].contains("\\move("):
				var posp = int(Overrides[i].find("\\move("))+6
				tmp = ["", "", "", ""]
				var tmpindex = 0
				var onx = true
				for n in range(len(OSplit)-posp):
					if OSplit[n+posp] == ",":
						onx = false
						continue
					if OSplit[n+posp] != ")":
						if onx:
							tmp[tmpindex] += OSplit[n+posp]
						else:
							tmpindex = tmpindex + 1
							tmp[tmpindex] += OSplit[n+posp]
							onx = true
					else:
						break
				FinalText.autowrap_mode = 0
				FinalText.fit_content = true
				FinalText.size = Vector2.ZERO
				isPositioningActive = true
				newPos = Vector2(int(tmp[0])*SubMetadata["ResRatio"].x, int(tmp[1])*SubMetadata["ResRatio"].y)
				ActiveSubInfo[str(Index)].merge({"Moving": tmp}, true)
				
			
			#Removing the override text from output
			if FinalText.text.contains(Overrides[i]):
				FinalText.text = FinalText.text.replace("{"+Overrides[i]+"}", newOverrides[i])
		#print(Overrides)
	ActiveSubInfo[str(Index)].merge({"Lines": len(FinalText.text.split("\n"))}, true)
	_avoidOverlap(Index, FinalText)
	await get_tree().create_timer(0.0001).timeout
	if isPositioningActive && is_instance_valid(FinalText) && ActiveSubInfo.has(str(Index)):
		var offset: Vector2
		if ActiveSubInfo[str(Index)].has("Fontsize"):
			FinalText.size.x = FinalText.size.x+ActiveSubInfo[str(Index)]["Fontsize"]
			FinalText.horizontal_alignment = 1
			FinalText.vertical_alignment = 1
		if ActiveSubInfo[str(Index)].has("Align"):
			var al = ActiveSubInfo[str(Index)]["Align"]
			if al == 1:
				offset.x = 0
				offset.y = FinalText.size.y
			if al == 4:
				offset.x = 0
				offset.y = FinalText.size.y/2
			if al == 7:
				offset = Vector2.ZERO
			
			if al == 2:
				offset.x = -FinalText.size.x/2
				offset.y = -FinalText.size.y
			if al == 5:
				offset.x = -FinalText.size.x/2
				offset.y = -FinalText.size.y/2
			if al == 8:
				offset.x = -FinalText.size.x/2
				offset.y = 0
			
			if al == 3:
				offset.x = -FinalText.size.x
				offset.y = -FinalText.size.y
			if al == 6:
				offset.x = -FinalText.size.x
				offset.y = -FinalText.size.y/2
			if al == 9:
				offset.x = -FinalText.size.x
				offset.y = 0
		FinalText.position = newPos + offset
		ActiveSubInfo[str(Index)].merge({"Align": 10}, true)
		if ActiveSubInfo[str(Index)].has("Moving"):
			var moveSpeed: Vector2 = Vector2((FinalText.position.x-float(ActiveSubInfo[str(Index)]["Moving"][2]))/timers[Index].wait_time, (FinalText.position.y-float(ActiveSubInfo[str(Index)]["Moving"][3]))/timers[Index].wait_time)
			ActiveSubInfo[str(Index)].merge({"MovingSpeed": moveSpeed}, true)
			ActiveSubInfo[str(Index)].merge({"MovingOffset": offset}, true)
	return FinalText
	
func _avoidOverlap(Index: int , text: RichTextLabel, mode: int = 0):
	if ActiveSubInfo.has(str(Index)):
		if ActiveSubInfo[str(Index)].has("Align") && is_instance_valid(text):
			var al = ActiveSubInfo[str(Index)]["Align"]
			var fs = 40
			if ActiveSubInfo[str(Index)].has("Fontsize"):
				fs = ActiveSubInfo[str(Index)]["Fontsize"]
			# Mode 0 means that the Index will raise/lower it's pos based on the alignment
			if mode == 0:
				for i in range(len(ActiveSubInfo.keys())):
					if ActiveSubInfo[ActiveSubInfo.keys()[i]]["Align"] == al && ActiveSubInfo[ActiveSubInfo.keys()[i]]["Align"] != 10 && ActiveSubInfo.keys()[i] != str(Index) && dialog[ActiveSubInfo.keys()[i]]["End"] != dialog[str(Index)]["Start"]:
						var lines = 1
						#print("Move subs up")
						if ActiveSubInfo[ActiveSubInfo.keys()[i]].has("Lines"):
							lines = ActiveSubInfo[ActiveSubInfo.keys()[i]]["Lines"]
						if al <= 3:
							text.position.y += (-1*lines)*fs
						if al > 3 && al < 7:
							text.position.y += (-0.5*lines)*fs
							texts[int(ActiveSubInfo.keys()[i])].position.y += (0.5*lines)*fs 
						if al <= 9 && al > 6:
							text.position.y += (lines)*fs

func set_playback_pos(pos: float):
	# I'm going crazy
	# https://tenor.com/view/uma-musume-uma-musume-wholesome-cute-gif-3311112974523750362
	# 7/12/26 - It's broken again
	# https://giphy.com/gifs/son-meme-izuto91-izuto-ufBJluoS97QOs7ipAJ
	# 7/30/26 - I FINALLY FIX THID STUPID PIECE OD CPDE
	# https://giphy.com/gifs/uma-umamusume-orfevre-5CJGGemiJA5n3VtGW0
	ActiveSubInfo.clear()
	setsubposlocked = true
	var subposdiff = pos - sub_playback_pos
	var isdiffpositive = subposdiff >= 0
	if pos < 0:
		subposdiff = sub_playback_pos * -1
	sub_playback_pos = max(0, pos)
	for i in range(len(dialog.keys())):
		if isdiffpositive:
			if timerStatus[i] != 0 && timerStatus[i] != 3:
				timers[i].time_left = timers[i].time_left - subposdiff
		else:
			if timerStatus[i] != 0:
				if timerStatus[i] == 2 or timerStatus[i] == 5:
					if _time_to_float(dialog[str(i)]["Start"]) > sub_playback_pos:
						timers[i].timeout.emit()
						timers[i] = SubStationAlphaTimer.new()
						timerStatus[i] = 0
						if !paused:
							_play_instance(i)
					elif _time_to_float(dialog[str(i)]["End"]) > sub_playback_pos:
						timers[i].time_left = timers[i].time_left - subposdiff
				elif timerStatus[i] == 1 or timerStatus[i] == 4:
					timers[i].time_left = timers[i].time_left - subposdiff
				elif timerStatus[i] == 3:
					if _time_to_float(dialog[str(i)]["Start"]) > sub_playback_pos:
						timers[i] = SubStationAlphaTimer.new()
						timerStatus[i] = 0
						if !paused:
							_play_instance(i)
					elif _time_to_float(dialog[str(i)]["End"]) > sub_playback_pos:
						timers[i] = SubStationAlphaTimer.new()
						timerStatus[i] = 0
						if !paused:
							_play_instance(i)
	
		
func _time_to_float(time: String):
	var timeSep = time.split(":")
	var FinalTime: float = 0.0
	for i in range(len(timeSep)):
		FinalTime = FinalTime + float(timeSep[len(timeSep)-(i+1)])*(60**i)
	return FinalTime

func _alignment(n: int, inputText: RichTextLabel, Index: int):
	var text: RichTextLabel = inputText
	text.text = text.text.replace("[left]", "")
	text.text = text.text.replace("[center]", "")
	text.text = text.text.replace("[right]", "")
	ActiveSubInfo[str(Index)].merge({"Align": n}, true)
	if n == 1:
		text.horizontal_alignment = 0
		text.vertical_alignment = 2
	if n == 4:
		text.horizontal_alignment = 0
		text.vertical_alignment = 1
	if n == 7:
		text.horizontal_alignment = 0
		text.vertical_alignment = 0
			
	#center
	if n == 2:
		text.horizontal_alignment = 1
		text.vertical_alignment = 2
	if n == 5:
		text.horizontal_alignment = 1
		text.vertical_alignment = 1
	if n == 8:
		text.horizontal_alignment = 1
		text.vertical_alignment = 0
	#right
	if n == 3:
		text.horizontal_alignment = 2
		text.vertical_alignment = 2
	if n == 6:
		text.horizontal_alignment = 2
		text.vertical_alignment = 1
	if n == 9:
		text.horizontal_alignment = 2
		text.vertical_alignment = 0
	return text

func load_font(font, genfonts: bool = true):
	var LoadedFont: FontFile = FontFile.new()
	if font is String:
		LoadedFont.load_dynamic_font(font)
	elif font is Font or font is FontFile:
		LoadedFont = font
	else:
		print("Invalid type: Variable error")
		return
	if LoadedFont.font_style == 0:
		fonts[LoadedFont.font_name] = LoadedFont
		print(LoadedFont.font_name, " Loaded")
		if !fonts.has(LoadedFont.font_name + " italics") and genfonts:
			# Unsafe hates how I name local vars but I call it efficiency
			var fv = FontVariation.new()
			fv.base_font = LoadedFont
			var slant = -0.4
			var pos = Vector2(0, 0)
			var scal = Vector2(1, 1)
			fv.variation_transform = Transform2D(slant*-1, scal, slant,pos)
			fonts[LoadedFont.font_name + " italics"] = fv
			print(LoadedFont.font_name, " italics created and Loaded") 
	elif LoadedFont.font_style == 1:
		fonts[LoadedFont.font_name + " bold"] = LoadedFont
		if !fonts.has(LoadedFont.font_name):
			fonts[LoadedFont.font_name] = LoadedFont
		print(LoadedFont.font_name, " bold Loaded") 
	elif LoadedFont.font_style == 2:
		fonts[LoadedFont.font_name + " italics"] = LoadedFont
		print(LoadedFont.font_name, " italics Loaded") 
