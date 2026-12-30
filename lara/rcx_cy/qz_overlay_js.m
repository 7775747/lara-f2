//
//  qz_overlay_js.m
//  轻舟悬浮绘制：把导出的 QuickLoader JS 写进 NSUserDefaults 并启动 QuickLoader。
//  JS 在 App 进程里跑（JavaScriptCore），通过 remote_objc 的 r_msg2_main 在
//  SpringBoard 里建透明 UIWindow + 32 个 UIView，每帧 setFrame。
//

#import "qz_overlay_js.h"
#import "QuickLoader.h"
#import "remote_objc.h"
#import <Foundation/Foundation.h>
#import <stdint.h>
#import <stdio.h>
#import <string.h>

extern int gQzOvN;
extern float gQzOvRects[128];

static uint64_t gQzOverlayWindow = 0;
static bool gQzOverlayRunning = false;
static int gQzOverlayRotMode = 0;

void qz_overlay_note_window(uint64_t win) {
    gQzOverlayWindow = win;
    printf("[QZJS] overlay window=0x%llx\n", (unsigned long long)win);
    fflush(stdout);
}

void qz_overlay_set_rotmode(int mode) {
    gQzOverlayRotMode = mode;
}

static NSString *qz_overlay_script(double portraitW, double portraitH, double scale) {
    NSMutableString *js = [NSMutableString stringWithCapacity:12288];
    [js appendFormat:@"// 轻舟悬浮绘制 QuickLoader JS (sw=%.1f sh=%.1f sc=%.3f)\n",
     portraitW, portraitH, scale];
    [js appendFormat:@"var SW = %.2f, SH = %.2f, SC = %.4f, MAXB = 32, ROTMODE = %d;\n",
     portraitW, portraitH, scale, gQzOverlayRotMode];
    [js appendString:@"// 轻舟悬浮绘制 · QuickLoader JS\n"];
    [js appendString:@"// 在 SpringBoard 里建透明 UIWindow + 32 个 UIView，每帧按共享坐标 setFrame。\n"];
    [js appendString:@"var views = [], lastKey = [], lastVis = [], win = 0, cont = 0, rot = 0, ready = 0;\n"];
    [js appendString:@"\n"];
    [js appendString:@"function V(x) {\n"];
    [js appendString:@"  if (typeof x === \"number\") return x;\n"];
    [js appendString:@"  if (x === undefined || x === null || x === \"\") return 0;\n"];
    [js appendString:@"  var n = parseInt(String(x), 16);\n"];
    [js appendString:@"  return isNaN(n) ? 0 : n;\n"];
    [js appendString:@"}\n"];
    [js appendString:@"\n"];
    [js appendString:@"function mapRect(gx, gy, gw, gh) {\n"];
    [js appendString:@"  if (rot === 0) return [gx, gy, gw, gh];\n"];
    [js appendString:@"  if (rot === 1) return [SW - gy - gh, gx, gh, gw];\n"];
    [js appendString:@"  return [gy, SH - gx - gw, gh, gw];\n"];
    [js appendString:@"}\n"];
    [js appendString:@"\n"];
    [js appendString:@"function readBoxesFromFile() {\n"];
    [js appendString:@"  try {\n"];
    [js appendString:@"    var cls = r_class(\"NSString\");\n"];
    [js appendString:@"    if (V(cls) === 0) return [];\n"];
    [js appendString:@"    var p = r_nsstr(\"/var/mobile/Library/Caches/van_box.dat\");\n"];
    [js appendString:@"    if (V(p) === 0) return [];\n"];
    [js appendString:@"    var s = r_msg2_main(cls, \"stringWithContentsOfFile:encoding:error:\", p, 4, 0, 0);\n"];
    [js appendString:@"    r_msg2(p, \"release\", 0, 0, 0, 0);\n"];
    [js appendString:@"    if (V(s) === 0) return [];\n"];
    [js appendString:@"    if (typeof r_nsstr_read !== \"function\") return [];\n"];
    [js appendString:@"    var txt = r_nsstr_read(s, 4096);\n"];
    [js appendString:@"    if (!txt) return [];\n"];
    [js appendString:@"    var parts = String(txt).split(\" \");\n"];
    [js appendString:@"    var arr = [];\n"];
    [js appendString:@"    for (var i = 1; i < parts.length; i++) {\n"];
    [js appendString:@"      var f = parseFloat(parts[i]);\n"];
    [js appendString:@"      if (!isNaN(f)) arr.push(f);\n"];
    [js appendString:@"    }\n"];
    [js appendString:@"    return arr;\n"];
    [js appendString:@"  } catch (e) { return []; }\n"];
    [js appendString:@"}\n"];
    [js appendString:@"\n"];
    [js appendString:@"function getBoxes() {\n"];
    [js appendString:@"  try {\n"];
    [js appendString:@"    if (typeof qz_boxes === \"function\") {\n"];
    [js appendString:@"      var b = qz_boxes();\n"];
    [js appendString:@"      if (b) return b;\n"];
    [js appendString:@"    }\n"];
    [js appendString:@"  } catch (e) {}\n"];
    [js appendString:@"  return readBoxesFromFile();\n"];
    [js appendString:@"}\n"];
    [js appendString:@"\n"];
    [js appendString:@"function setup() {\n"];
    [js appendString:@"  var app = r_msg2_main(r_class(\"UIApplication\"), \"sharedApplication\", 0, 0, 0, 0);\n"];
    [js appendString:@"  if (V(app) === 0) { log(\"[qz] UIApplication 取不到\"); return; }\n"];
    [js appendString:@"  var wins = r_msg2_main(app, \"windows\", 0, 0, 0, 0);\n"];
    [js appendString:@"  var host = r_msg2_main(wins, \"firstObject\", 0, 0, 0, 0);\n"];
    [js appendString:@"  var scene = 0;\n"];
    [js appendString:@"  if (V(host) !== 0) scene = r_msg2_main(host, \"windowScene\", 0, 0, 0, 0);\n"];
    [js appendString:@"  if (V(scene) === 0) {\n"];
    [js appendString:@"    var wsc = r_class(\"SBMainWorkspace\");\n"];
    [js appendString:@"    if (V(wsc) !== 0) {\n"];
    [js appendString:@"      var ws = r_msg2_main(wsc, \"sharedInstance\", 0, 0, 0, 0);\n"];
    [js appendString:@"      if (V(ws) !== 0 && r_responds(ws, \"mainWindowScene\")) scene = r_msg2_main(ws, \"mainWindowScene\", 0, 0, 0, 0);\n"];
    [js appendString:@"    }\n"];
    [js appendString:@"  }\n"];
    [js appendString:@"  if (V(scene) === 0) { log(\"[qz] windowScene 取不到\"); return; }\n"];
    [js appendString:@"\n"];
    [js appendString:@"  var bw = SW, bh = SH;\n"];
    [js appendString:@"  var hb = r_bounds(host);\n"];
    [js appendString:@"  if (hb && hb.length === 4 && hb[2] > 50 && hb[3] > 50) { bw = hb[2]; bh = hb[3]; }\n"];
    [js appendString:@"\n"];
    [js appendString:@"  var WCls = r_class(\"UIWindow\");\n"];
    [js appendString:@"  var w = r_msg2(WCls, \"alloc\");\n"];
    [js appendString:@"  w = r_msg2_main(w, \"initWithWindowScene:\", scene, 0, 0, 0);\n"];
    [js appendString:@"  if (V(w) === 0) { log(\"[qz] UIWindow 创建失败\"); return; }\n"];
    [js appendString:@"  win = w;\n"];
    [js appendString:@"  if (typeof qz_note_window === \"function\") qz_note_window(w);\n"];
    [js appendString:@"\n"];
    [js appendString:@"  r_setframe(w, 0, 0, bw, bh);\n"];
    [js appendString:@"  r_setdouble(w, \"setWindowLevel:\", 1000000);\n"];
    [js appendString:@"  var clear = r_msg2_main(r_class(\"UIColor\"), \"clearColor\", 0, 0, 0, 0);\n"];
    [js appendString:@"  r_msg2_main(w, \"setBackgroundColor:\", clear, 0, 0, 0);\n"];
    [js appendString:@"  r_msg2_main(w, \"setUserInteractionEnabled:\", 0, 0, 0, 0);\n"];
    [js appendString:@"  r_msg2_main(w, \"setHidden:\", 1, 0, 0, 0);\n"];
    [js appendString:@"\n"];
    [js appendString:@"  var VCls = r_class(\"UIView\");\n"];
    [js appendString:@"  cont = r_msg2(VCls, \"alloc\");\n"];
    [js appendString:@"  cont = r_msg2_main(cont, \"init\", 0, 0, 0, 0);\n"];
    [js appendString:@"  r_setframe(cont, 0, 0, bw, bh);\n"];
    [js appendString:@"  r_msg2_main(cont, \"setBackgroundColor:\", clear, 0, 0, 0);\n"];
    [js appendString:@"  r_msg2_main(cont, \"setUserInteractionEnabled:\", 0, 0, 0, 0);\n"];
    [js appendString:@"  r_msg2_main(w, \"addSubview:\", cont, 0, 0, 0);\n"];
    [js appendString:@"\n"];
    [js appendString:@"  var green = r_msg2_main(r_class(\"UIColor\"), \"greenColor\", 0, 0, 0, 0);\n"];
    [js appendString:@"  var cg = 0;\n"];
    [js appendString:@"  if (V(green) !== 0) cg = r_msg2_main(green, \"CGColor\", 0, 0, 0, 0);\n"];
    [js appendString:@"\n"];
    [js appendString:@"  for (var i = 0; i < MAXB; i++) {\n"];
    [js appendString:@"    var v = r_msg2(VCls, \"alloc\");\n"];
    [js appendString:@"    v = r_msg2_main(v, \"init\", 0, 0, 0, 0);\n"];
    [js appendString:@"    if (V(v) === 0) break;\n"];
    [js appendString:@"    var layer = r_msg2_main(v, \"layer\", 0, 0, 0, 0);\n"];
    [js appendString:@"    if (V(layer) !== 0) {\n"];
    [js appendString:@"      if (V(cg) !== 0) r_msg2_main(layer, \"setBorderColor:\", cg, 0, 0, 0);\n"];
    [js appendString:@"      r_setdouble(layer, \"setBorderWidth:\", 1.5);\n"];
    [js appendString:@"    }\n"];
    [js appendString:@"    r_msg2_main(v, \"setHidden:\", 1, 0, 0, 0);\n"];
    [js appendString:@"    r_msg2_main(cont, \"addSubview:\", v, 0, 0, 0);\n"];
    [js appendString:@"    views.push(v);\n"];
    [js appendString:@"    lastKey.push(\"\");\n"];
    [js appendString:@"    lastVis.push(0);\n"];
    [js appendString:@"  }\n"];
    [js appendString:@"\n"];
    [js appendString:@"  var orient = 0;\n"];
    [js appendString:@"  try { orient = V(r_msg2_main(scene, \"interfaceOrientation\", 0, 0, 0, 0)); } catch (e) { orient = 0; }\n"];
    [js appendString:@"  if (ROTMODE === 1) rot = 0;\n"];
    [js appendString:@"  else if (ROTMODE === 2) rot = 1;\n"];
    [js appendString:@"  else if (ROTMODE === 3) rot = 2;\n"];
    [js appendString:@"  else if (bw > bh) rot = 0;\n"];
    [js appendString:@"  else {\n"];
    [js appendString:@"    var sbo = 0;\n"];
    [js appendString:@"    try {\n"];
    [js appendString:@"      if (r_responds(app, \"statusBarOrientation\")) sbo = V(r_msg2_main(app, \"statusBarOrientation\", 0, 0, 0, 0));\n"];
    [js appendString:@"    } catch (e2) {}\n"];
    [js appendString:@"    if (sbo === 4) rot = 1;\n"];
    [js appendString:@"    else if (sbo === 3) rot = 2;\n"];
    [js appendString:@"    else if (orient === 4) rot = 1;\n"];
    [js appendString:@"    else if (orient === 3) rot = 2;\n"];
    [js appendString:@"    else rot = 1;\n"];
    [js appendString:@"  }\n"];
    [js appendString:@"  log(\"[qz] window \" + bw + \"x\" + bh + \" sceneOrient=\" + orient + \" rot=\" + rot + \" views=\" + views.length);\n"];
    [js appendString:@"\n"];
    [js appendString:@"  r_msg2_main(w, \"setHidden:\", 0, 0, 0, 0);\n"];
    [js appendString:@"  ready = 1;\n"];
    [js appendString:@"}\n"];
    [js appendString:@"\n"];
    [js appendString:@"function tick() {\n"];
    [js appendString:@"  if (!ready) return;\n"];
    [js appendString:@"  var flat = getBoxes();\n"];
    [js appendString:@"  if (!flat) return;\n"];
    [js appendString:@"  var n = Math.floor(flat.length / 4);\n"];
    [js appendString:@"  if (n > MAXB) n = MAXB;\n"];
    [js appendString:@"  for (var i = 0; i < MAXB; i++) {\n"];
    [js appendString:@"    var v = views[i];\n"];
    [js appendString:@"    if (!v) continue;\n"];
    [js appendString:@"    if (i >= n) {\n"];
    [js appendString:@"      if (lastVis[i] !== 0) {\n"];
    [js appendString:@"        r_msg2_main(v, \"setHidden:\", 1, 0, 0, 0);\n"];
    [js appendString:@"        lastVis[i] = 0;\n"];
    [js appendString:@"        lastKey[i] = \"\";\n"];
    [js appendString:@"      }\n"];
    [js appendString:@"      continue;\n"];
    [js appendString:@"    }\n"];
    [js appendString:@"    var gx = flat[i * 4] / SC, gy = flat[i * 4 + 1] / SC, gw = flat[i * 4 + 2] / SC, gh = flat[i * 4 + 3] / SC;\n"];
    [js appendString:@"    var r = mapRect(gx, gy, gw, gh);\n"];
    [js appendString:@"    var k = Math.round(r[0]) + \",\" + Math.round(r[1]) + \",\" + Math.round(r[2]) + \",\" + Math.round(r[3]);\n"];
    [js appendString:@"    if (k === lastKey[i] && lastVis[i] === 1) continue;\n"];
    [js appendString:@"    lastKey[i] = k;\n"];
    [js appendString:@"    r_setframe(v, r[0], r[1], r[2], r[3]);\n"];
    [js appendString:@"    if (lastVis[i] !== 1) {\n"];
    [js appendString:@"      r_msg2_main(v, \"setHidden:\", 0, 0, 0, 0);\n"];
    [js appendString:@"      lastVis[i] = 1;\n"];
    [js appendString:@"    }\n"];
    [js appendString:@"  }\n"];
    [js appendString:@"}\n"];
    [js appendString:@"\n"];
    [js appendString:@"try { setup(); } catch (e) { log(\"[qz] setup 异常: \" + e); }\n"];
    [js appendString:@"if (ready) { setInterval(tick, 33); log(\"[qz] tick 定时器已启动\"); }\n"];
    [js appendString:@"\n"];
    return js;
}

bool qz_overlay_start_with_size(double portraitW, double portraitH, double scale) {
    if (portraitW < 50.0 || portraitH < 50.0 || scale < 1.0) return false;
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d removeObjectForKey:@"QuickLoaderSourceRepoURL"];
    [d removeObjectForKey:@"QuickLoaderSourceTweakID"];
    [d setObject:qz_overlay_script(portraitW, portraitH, scale) forKey:@"QuickLoaderSavedJS"];
    [d synchronize];
    r_settle_set_mode(2);
    printf("[QZJS] start sw=%.1f sh=%.1f sc=%.2f session=%d\n",
           portraitW, portraitH, scale, qz_rc_session_ready() ? 1 : 0);
    fflush(stdout);
    bool ok = quickloader_apply_in_session();
    gQzOverlayRunning = ok;
    printf("[QZJS] start result=%d\n", ok ? 1 : 0);
    fflush(stdout);
    return ok;
}

void qz_overlay_stop(void) {
    uint64_t win = gQzOverlayWindow;
    if (win) {
        r_msg2_main(win, "setHidden:", 1, 0, 0, 0);
    }
    quickloader_stop_in_session();
    gQzOverlayWindow = 0;
    gQzOverlayRunning = false;
    printf("[QZJS] stopped\n");
    fflush(stdout);
}

bool qz_overlay_is_active(void) {
    return gQzOverlayRunning;
}
