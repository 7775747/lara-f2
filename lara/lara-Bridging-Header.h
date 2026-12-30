//
//  lara-Bridging-Header.h
//  轻舟视界
//

@import UIKit;
#import <Foundation/Foundation.h>

#import "krw_bridge.h"
#import "offsets.h"
#import "offsets_profile.h"
#import "utils.h"
#import "vnode.h"
#import "apfs.h"
#import "vfs.h"
#import "sbx.h"
#import "IconServices.h"
#import "rc.h"
#import "RemoteCall.h"
#import "rctest.h"
#import "decrypt.h"
#import "persistence.h"
#import "ota.h"
#import "screentime.h"
#import "cy_compat.h"
#import "Hotd0gShim.h"
#import "rcx_cy/rc_cy_glue.h"
#import "rcx_cy/qz_overlay_js.h"
int qz_term_overlay_run(void);
int qz_duo_selfcheck(void);
int qz_duo_selfcheck_nonmain(void);
int qz_target_layout_check(void);
int qz_sb_probe(void);
int qz_sb_lv_off(void);
void krw_pmap_probe(void);

#import <zlib.h>

long findcachedataoff(const char *mgkey);

@interface UIDevice(Private)
+ (BOOL)_hasHomeButton;
@end
