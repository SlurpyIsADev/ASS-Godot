<h1><p align="center"> ASS (Advanced SubStation Alpha) Godot</p></h1>
<p align="center">A Godot native way to render ASS (Advanced SubStation Alpha) subtitles</p>

<p align="center"><img src="ASSA.png" width="60%"></p>

<p align="center">This was made for a github project that has not yet released. I have realized it would be better to use other methods to render subtitles than to create my own. But, this project has so many more uses beyond what I have used it for, so I wanted to share it and continuously update it until it works as well as I want it to.</p>

>[!WARNING]
>This repo is SHA-1, you may have issues adding it as a submodule if you are using SHA-256

## How to Install
Either clone this repo or download it as a ZIP, the guide to installing a plugin can be found here: 
https://docs.godotengine.org/en/stable/tutorials/plugins/editor/installing_plugins.html

## How to Use
>[!IMPORTANT]
>Before you start this section make sure the plugin is enabled in Godot

Before starting, ```subtitleNode``` is an example node representing this plugin's node as if it were in a 2d scene, being called in a script

### Setup
Start by setting a path for the subtitle file
```subtitleNode.set_sub_path("path/to/subtitles.ass")```
>[!TIP]
>This path can be a godot or system path

Then run ```subtitleNode.InitSubs()```

```InitSubs()``` needs to be ran everytime a new path is set

### Usage
Here's a list of the functions currently available
- ```play()``` - Plays the subtitles in a video-like manner. If the video is paused, it unpauses the video
- ```pause()``` - Pauses the video while it's playing
- ```set_playback_pos(pos: float)``` - Sets the subtitles position in playback, allows the user to skip forward and backward through the subtitles. This directly sets the variable ```sub_playback_pos``` meaning it is not relative to the playback position. ```pos``` is set in seconds.
-  ```load_font(font, genfonts: bool = true)``` - most subtitles use custom fonts. To use these fonts with the plugin, the font file needs to be loaded in the ```font``` arguement. (Ex: ```subtitleNode.load_font("path/to/font.ttf")```) ```genfonts``` generates an italic version of the font for use

## The future
I want to continue updating this, but I will only update it if people want me to or if I have a reason to update myself. Here is what I currently want to add:
- Moving override
- whatever the ```m (numbers)``` does, I want to add it (I think it's a blur)

## Other
Pull request and issues are allowed. As for vibecoded pull request, I may or may not accept them. Currently, this project is 100% human made and I might want to keep it that way. However, I am not saying this to discourage such pull request. 
