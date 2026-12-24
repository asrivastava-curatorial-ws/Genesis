@tool
extends RefCounted

# Pictures made small for the graphics card. A material's pictures lie in the
# card's memory as they are drawn from: a 2K picture takes 22 MB there as
# plain colours, and 5.6 MB in BC7, which every card since 2010 or so reads
# directly (a picture in it also draws faster). Godot's own compressor is only
# in its editor, so this is one of Oriel's: the card does it itself, in a few
# milliseconds, with the shader below (BC7 mode 6: one line of colours through
# each 4 × 4 block, in 16 steps, with its alpha).
#
#   var press := GnPress.new()
#   if press.ready():
#       img = press.squeeze(img)      # with its mipmaps
#
# A picture that would lose something anyone could see (fine noise in a normal
# map does) is left as it is, and so is one of a single channel, which is no
# larger as it stands. Whoever reads a small picture back (an export, a
# render with Cycles) gets all its channels, as they were.
#
# One of these belongs to the thread it was made on. Without a graphics card
# (or with OpenGL) ready() is false, and pictures stay as they are.

const GnHost := preload("res://addons/genesis/core/gn_host.gd")

## How true a small picture has to be to be used (PSNR, in decibels): 42 cannot
## be told from the picture itself, 30 can, up close.
const TRUE_ENOUGH := 36.0

const SHADER := """
#version 450
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(set = 0, binding = 0, std430) readonly buffer Texels { uint texel[]; };
layout(set = 0, binding = 1, std430) writeonly buffer Blocks { uvec4 block[]; };
layout(set = 0, binding = 2, std430) writeonly buffer Lost { float lost[]; };
layout(push_constant, std430) uniform Params { uint width; uint height; uint texel_at; uint block_at; } p;

const float W[16] = float[](0.0, 4.0, 9.0, 13.0, 17.0, 21.0, 26.0, 30.0, 34.0, 38.0, 43.0, 47.0, 51.0, 55.0, 60.0, 64.0);

vec4 T[16];
uint idx[16];

// The end of a line as the format can say it: seven bits to a channel, and one bit all four share.
void round_end(vec4 v, out uvec4 q, out uint pbit) {
	v = clamp(v, 0.0, 255.0);
	float best = 1e20;
	for (uint b = 0u; b < 2u; b++) {
		uvec4 t = uvec4(clamp(floor((v - float(b)) * 0.5 + 0.5), 0.0, 127.0));
		vec4 back = vec4(t * 2u + b);
		vec4 d = back - v;
		float e = dot(d, d);
		if (e < best) { best = e; q = t; pbit = b; }
	}
}

float choose(vec4 a, vec4 b) {
	float sum = 0.0;
	vec4 d = b - a;
	float dd = max(dot(d, d), 1e-6);
	for (int i = 0; i < 16; i++) {
		float t = clamp(dot(T[i] - a, d) / dd, 0.0, 1.0) * 64.0;
		// The nearest of the sixteen steps: a first guess, and its neighbours.
		int g = int(clamp(t * 15.0 / 64.0 + 0.5, 0.0, 15.0));
		float be = 1e20; int bi = 0;
		for (int k = max(g - 1, 0); k <= min(g + 1, 15); k++) {
			vec4 c = floor((a * (64.0 - W[k]) + b * W[k] + 32.0) / 64.0);
			vec4 e = c - T[i];
			float ee = dot(e, e);
			if (ee < be) { be = ee; bi = k; }
		}
		idx[i] = uint(bi);
		sum += be;
	}
	return sum;
}

void put(inout uvec4 o, inout uint at, uint v, uint bits) {
	uint w = at >> 5u, s = at & 31u;
	o[w] |= v << s;
	if (s + bits > 32u) o[w + 1u] |= v >> (32u - s);
	at += bits;
}

void main() {
	uint bx = (p.width + 3u) / 4u, by = (p.height + 3u) / 4u;
	uvec2 g = gl_GlobalInvocationID.xy;
	if (g.x >= bx || g.y >= by) return;
	vec4 mean = vec4(0.0), lo = vec4(255.0), hi = vec4(0.0);
	for (uint i = 0u; i < 16u; i++) {
		uint x = min(g.x * 4u + (i & 3u), p.width - 1u), y = min(g.y * 4u + (i >> 2u), p.height - 1u);
		T[i] = floor(unpackUnorm4x8(texel[p.texel_at + y * p.width + x]) * 255.0 + 0.5);
		mean += T[i]; lo = min(lo, T[i]); hi = max(hi, T[i]);
	}
	mean /= 16.0;
	// The line the colours lie along.
	mat4 cov = mat4(0.0);
	for (int i = 0; i < 16; i++) { vec4 d = T[i] - mean; cov += outerProduct(d, d); }
	vec4 axis = hi - lo;
	for (int i = 0; i < 6; i++) {
		vec4 n = cov * axis;
		float m = max(max(abs(n.x), abs(n.y)), max(abs(n.z), abs(n.w)));
		if (m < 1e-5) break;
		axis = n / m;
	}
	float len = dot(axis, axis);
	vec4 a = mean, b = mean;
	if (len > 1e-6) {
		float t0 = 1e20, t1 = -1e20;
		for (int i = 0; i < 16; i++) { float t = dot(T[i] - mean, axis) / len; t0 = min(t0, t); t1 = max(t1, t); }
		a = mean + axis * t0; b = mean + axis * t1;
	}
	uvec4 qa, qb, ba, bb; uint pa, pb, bpa, bpb;
	uint keep[16];
	float best = 1e20;
	for (int pass = 0; pass < 3; pass++) {
		round_end(a, qa, pa); round_end(b, qb, pb);
		vec4 ea = vec4(qa * 2u + pa), eb = vec4(qb * 2u + pb);
		float e = choose(ea, eb);
		if (e < best) { best = e; ba = qa; bb = qb; bpa = pa; bpb = pb; for (int i = 0; i < 16; i++) keep[i] = idx[i]; }
		if (e < 1.0) break;
		// The ends that suit these steps best (least squares).
		float aa = 0.0, ab = 0.0, cc = 0.0; vec4 xa = vec4(0.0), xb = vec4(0.0);
		for (int i = 0; i < 16; i++) {
			float w = W[idx[i]] / 64.0, v = 1.0 - w;
			aa += v * v; ab += v * w; cc += w * w; xa += v * T[i]; xb += w * T[i];
		}
		float det = aa * cc - ab * ab;
		if (abs(det) < 1e-4) break;
		a = (xa * cc - xb * ab) / det; b = (xb * aa - xa * ab) / det;
	}
	// The first step has one bit less: it must be in the lower half.
	bool turn = keep[0] > 7u;
	if (turn) { uvec4 t = ba; ba = bb; bb = t; uint u = bpa; bpa = bpb; bpb = u; }
	uvec4 o = uvec4(0u); uint at = 0u;
	put(o, at, 64u, 7u);
	for (int c = 0; c < 4; c++) { put(o, at, ba[c], 7u); put(o, at, bb[c], 7u); }
	put(o, at, bpa, 1u); put(o, at, bpb, 1u);
	for (int i = 0; i < 16; i++) { uint v = turn ? 15u - keep[i] : keep[i]; put(o, at, v, i == 0 ? 3u : 4u); }
	block[p.block_at + g.y * bx + g.x] = o;
	lost[p.block_at + g.y * bx + g.x] = best;
}
"""

## How true the last picture came out, in decibels.
var last_db := 0.0

var _rd: RenderingDevice
var _shader := RID()
var _pipeline := RID()


func _init() -> void:
	if not wanted():
		return
	_rd = RenderingServer.create_local_rendering_device()
	if _rd == null:
		return
	var source := RDShaderSource.new()
	source.source_compute = SHADER.strip_edges()
	var code := _rd.shader_compile_spirv_from_source(source)
	if code == null or code.compile_error_compute != "":
		push_warning("Oriel: pictures stay as they are (%s)" % (code.compile_error_compute if code else "no compiler"))
		_rd.free()
		_rd = null
		return
	_shader = _rd.shader_create_from_spirv(code)
	_pipeline = _rd.compute_pipeline_create(_shader)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd:
		if _pipeline.is_valid():
			_rd.free_rid(_pipeline)
		if _shader.is_valid():
			_rd.free_rid(_shader)
		_rd.free()
		_rd = null


## Whether this computer's card is one to do it for: ORIEL_PRESS=1 or 0 says so by hand.
static func wanted() -> bool:
	var told := OS.get_environment("ORIEL_PRESS")
	if told != "":
		return told == "1"
	if DisplayServer.get_name() == "headless" or RenderingServer.get_rendering_device() == null:
		return false
	return RenderingServer.get_video_adapter_type() != RenderingDevice.DEVICE_TYPE_CPU


func ready() -> bool:
	return _rd != null


## The picture made small, with mipmaps; the picture itself when it cannot be
## (too small, already compressed, one channel, more than eight bits to a
## colour), or when it would show.
func squeeze(img: Image) -> Image:
	if not ready() or img == null or img.is_empty() or img.is_compressed() \
			or not img.get_format() in [Image.FORMAT_RGB8, Image.FORMAT_RGBA8] or img.get_width() < 16 or img.get_height() < 16:
		return img
	var src := img.duplicate() as Image
	# Whole blocks: a side that is not a multiple of four would leave the card a crooked edge.
	var w := src.get_width() / 4 * 4
	var h := src.get_height() / 4 * 4
	if w != src.get_width() or h != src.get_height():
		src.clear_mipmaps()
		src.resize(w, h, Image.INTERPOLATE_BILINEAR)
	src.convert(Image.FORMAT_RGBA8)
	if not src.has_mipmaps():
		src.generate_mipmaps()
	var texels := src.get_data()
	var levels: Array = []         # [width, height, texel offset, block offset]
	var blocks := 0
	var lw := w
	var lh := h
	for i in src.get_mipmap_count() + 1:
		levels.append([lw, lh, src.get_mipmap_offset(i) / 4, blocks])
		blocks += ((lw + 3) / 4) * ((lh + 3) / 4)
		lw = maxi(lw / 2, 1)
		lh = maxi(lh / 2, 1)
	var buffers := [_rd.storage_buffer_create(texels.size(), texels), _rd.storage_buffer_create(blocks * 16), _rd.storage_buffer_create(blocks * 4)]
	var uniforms: Array[RDUniform] = []
	for i in buffers.size():
		var u := RDUniform.new()
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		u.binding = i
		u.add_id(buffers[i])
		uniforms.append(u)
	var group := _rd.uniform_set_create(uniforms, _shader, 0)
	var list := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _pipeline)
	_rd.compute_list_bind_uniform_set(list, group, 0)
	for l in levels:
		_rd.compute_list_set_push_constant(list, PackedInt32Array(l).to_byte_array(), 16)
		_rd.compute_list_dispatch(list, (((l[0] + 3) / 4) + 7) / 8, (((l[1] + 3) / 4) + 7) / 8, 1)
	_rd.compute_list_end()
	_rd.submit()
	_rd.sync()
	# How much was lost, over the full-size picture (its blocks come first).
	var full := (w / 4) * (h / 4)
	var lost := _rd.buffer_get_data(buffers[2], 0, full * 4).to_float32_array()
	var sum := 0.0
	for v in lost:
		sum += v
	var channels := 4.0 if img.get_format() == Image.FORMAT_RGBA8 and img.detect_alpha() != Image.ALPHA_NONE else 3.0
	last_db = 10.0 * log(255.0 * 255.0 / maxf(sum / (full * 16.0 * channels), 1e-9)) / log(10.0)
	var out: Image = null
	if last_db >= TRUE_ENOUGH:
		out = Image.create_from_data(w, h, true, Image.FORMAT_BPTC_RGBA, _rd.buffer_get_data(buffers[1]))
	_rd.free_rid(group)
	for b in buffers:
		_rd.free_rid(b)
	return out if out and not out.is_empty() else img
