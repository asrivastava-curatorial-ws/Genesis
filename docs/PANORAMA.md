# Panoramas and virtual tours

*Photo > Render > All the way round (360°)*: from a saved view's position, six views are stitched into one equirectangular image (2:1), the format every 360 viewer reads. Stereo (top-bottom) is available for headsets. The style's grading applies; depth of field, two-point perspective and vignette are left out.

**Virtual tour**: a panorama from every saved view in one HTML file; rings mark the other views. Served over https it offers *Enter VR*.

With *Eevee* or *Cycles* chosen under *Photo > Render*, panoramas and the virtual tour are rendered by them: Cycles with its panoramic camera, Eevee from six views that Oriel stitches. A stereo 360° always uses Cycles. See [RENDERING.md](RENDERING.md).
