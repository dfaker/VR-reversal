# VR-Reversal GPU

A GPU-accelerated fork of [dfaker's VR-Reversal](https://github.com/dfaker/VR-reversal). The original project and its mouse-look, projection controls, and motion-logging concept are by **dfaker**; this fork adapts the projection pipeline for GPU playback.

This fork replaces the original CPU-based FFmpeg `v360` video filter with a GLSL projection shader running through mpv's `gpu-next` video output. It is intended to keep projection on the GPU and allow hardware video decoding to remain enabled (for example, `--hwdec=d3d11va` on supported Windows systems). Hardware decoding depends on the codec, GPU, and mpv backend.

## Supported VR input formats

- **Stereo layouts:** side-by-side (SBS) and top/bottom (TB); switch between them with `r`.
- **180° equirectangular / hequirectangular:** the default and primary target. The input FOV bounds can be cycled through 90°, 180°, and 360° with `b`.
- **360° equirectangular:** select `equirectangular` with `1`.
- **Additional projection mappings:** Pannini-like and cylindrical are available through the input-projection selector. Equidistant fisheye and stereographic mappings are also present, but their current shader paths do not separate SBS/TB eyes, so treat those as experimental/monoscopic rather than supported stereoscopic inputs.

The shader outputs one selected eye as a **flat 2D view**. It does not output a 3D headset view or convert the result into an SBS file during playback. Correct results depend on choosing the projection and stereo layout that match the source video.

![Example output](https://github.com/dfaker/VR-reversal/blob/master/example.gif?raw=true)

# Installation and Usage:

- Download a recent mpv build with `gpu-next` support: https://mpv.io/
- Keep `360plugin.lua` and `vr180-sbs-gpu.glsl` together in the same directory.
- Play a video with: `mpv --hwdec=auto --vo=gpu-next --script=360plugin.lua --script-opts=360plugin-enabled=yes videoFile.mp4`

If you want to enable this script automatically on startup in your regular MPV, you can place the config file from the `script-opts` directory in the corresponding MPV config directory, along with both `360plugin.lua` and `vr180-sbs-gpu.glsl` in MPV's `scripts` directory. To activate auto-starting of the script every MPV session, change `enabled=yes` in the config file.

If you want to save the 2D versions videos rather than just watch them you'll need a recent version of ffmpeg from https://ffmpeg.org/ but it's not needed just for viewing.

Alternatively rather than using the command line, Microsoft Windows users may choose to:

- Place `mpv.exe`, `360plugin.lua`, and `vr180-sbs-gpu.glsl` in the same directory. Use a launcher `.bat` that passes `--hwdec=d3d11va --vo=gpu-next` on supported Windows systems.
- Run your GPU-enabled launcher `.bat`.
- Drag and drop videos onto the MPV window.

# Controls

You can press `?` to show all of the keyboard controls on screen at any time.

When the player is started, if the script is automatically enabled, you'll be looking straight forwards. If not type:

- `v` to toggle the main feature on or off.

The video will start at a low resolution, if you'd like more detail press `y` increase the initial preview quality `h` to reduce it again.

- `y` Increase resolution
- `h` decrease resolution

Control where you're looking with the mouse:

- MouseLook: click anywhere in the video and your mouse position will control the camera, click again to stop mouse control
- MouseScroll: zoom in and out

or alternately look around with these keys:

- `i`,`j`,`k`,`l` look around
- `u`,`o` roll head
- `=`,`-` zoom
- `TAB` center view

Additional controls:

- `t` switch the eye you're looking through between left and right
- `e` switch the video scaler between nearest neighbour and bicubic
- `g` toggle mouse smoothing
- `n` start / stop logging head motions to file (for later rendering)
- `?` display reminder of keyboard and mouse controls

Advanced projection controls:

90% of modern vr releases work perfectly with the defauls of 180 degree 'hequirect' projection so you shound't need these unless playing older or unusually formatted content:

- `r` toggle stereo mode between top/bottom and side by-side
- `b` cycle input fov bounds between 180,360 and 90
- `1` cycle through input projections
- `2` cycle the output projection (flat or stereographic). Playback output remains a single-eye 2D view.

Most of the standard default MPV controls are maintained:

- `Arrow keys` seek through video
- `SPACE` pause
- `f` fullscreen toggle
- `9`,`0` or `/`,`*` volume up and down
- `m` mute

And finally when you are done:

- `q` quit

You can configure the default keybindings in the `script-opts/360plugin.conf` file, or override them in your `input.conf` file as usual.

# 'Head' Motion Logging and saving your clips

If you have pressed `n` during your session your 'head' movements in the video will be logged to a file named `{originalFilename}_3dViewHistory_{sectionNumber}.txt` this is in the format of motion commands to be processed by ffmpeg https://ffmpeg.org/

The script will create a batch file `convert_3dViewHistory.bat` after you exit the player, if you have ffmpeg installed you may simply run this file to perform the conversion to 2D .mp4 clips automatically.
