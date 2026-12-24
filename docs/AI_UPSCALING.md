# Making a picture larger (Real-ESRGAN)

*Enlarge ×2* on a finished picture, or *Photo > Render > Make it larger (AI)* for ×2 or ×4, enlarges the last picture with Real-ESRGAN (BSD-3-Clause) on your own computer. It comes with Oriel (`tools/realesrgan`); no cloud service is involved.

- The model is `realesrgan-x4plus`; ×2 is ×4 brought down cleanly.
- It needs a graphics driver with Vulkan. The largest picture is 16384 pixels on a side.
- It sharpens edges and fine texture well. Like every enlarger of its kind it can invent detail in very fine repeating patterns, and smooth away hairlines: for a picture that has to be exact, render it larger instead.

In the Godot editor, where it does not come along, the first enlargement fetches it (about 45 MB) from the project's GitHub release and checks its fingerprint.
