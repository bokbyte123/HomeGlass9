#import "M26RootListController.h"
#import "M26PreviewCell.h"
#import "M26TintColorCell.h"
#import "../tweak/M26IconStyle.h"
#import <Preferences/PSSpecifier.h>
#import <Preferences/PSTableCell.h>
#import <UIKit/UIKit.h>
#include <spawn.h>

extern char **environ;

static NSString *const kM26PrefsDomain = @"com.homeglass9.prefs";
static NSString *const kM26PrefsReloadNotification = @"com.homeglass9.prefs/ReloadPrefs";
static NSString *const kM26ClearIconCacheNotification = @"com.homeglass9.prefs/ClearIconCache";

#define HG9_STR_HELPER(x) #x
#define HG9_STR(x) HG9_STR_HELPER(x)
#ifndef HG9_BUILD
#define HG9_BUILD local
#endif

static NSString *M26PrefsBuildStampString(void) {
    return [NSString stringWithFormat:@"v0.1.0 • build #%s (%s %s)",
            HG9_STR(HG9_BUILD), __DATE__, __TIME__];
}

@interface PSListController (M26Compat)
- (UITableView *)table;
- (PSSpecifier *)specifierForID:(NSString *)specifierID;
- (NSIndexPath *)indexPathForSpecifier:(PSSpecifier *)specifier;
- (void)insertSpecifier:(PSSpecifier *)specifier afterSpecifierID:(NSString *)afterSpecifierID animated:(BOOL)animated;
- (void)removeSpecifier:(PSSpecifier *)specifier animated:(BOOL)animated;
- (void)reloadSpecifier:(PSSpecifier *)specifier animated:(BOOL)animated;
- (void)reloadSpecifierID:(NSString *)specifierID animated:(BOOL)animated;
- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath;
@end

@interface PSTableCell (M26TextFieldCompat)
- (UITextField *)textField;
@end

@interface M26RootListController ()
@property (nonatomic, strong) NSMutableDictionary *livePrefs;
@property (nonatomic, strong) PSSpecifier *clearVariantSpecifier;
@property (nonatomic, strong) UIColor *lastValidTintColor;
@property (nonatomic, strong) UIColor *lastValidCustomHexColor;
@property (nonatomic, strong) UIView *customHexAccessoryContainer;
@property (nonatomic, strong) UIView *customHexSwatchView;
@end

@implementation M26RootListController

- (instancetype)init {
    self = [super init];
    if (self) {
        _lastValidTintColor = [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];
        _lastValidCustomHexColor = _lastValidTintColor;
        _livePrefs = [self loadLivePrefsFromDisk];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleTextFieldDidChange:)
                                                 name:UITextFieldTextDidChangeNotification
                                               object:nil];
}

- (NSMutableDictionary *)loadLivePrefsFromDisk {
    NSMutableDictionary *defaults = [@{
        @"enabled": @YES,
        @"mode": @0,
        @"clearVariant": @0,
        @"backgroundAlpha": @0.85,
        @"cornerRadius": @20.0,
        @"dockLift": @0.0,
        @"hideDockLabels": @NO,
        @"tintPreset": @"#007AFF",
        @"customTintHex": @"#007AFF",
        @"enableIconTheming": @YES,
        @"iconPackName": @"SolidGlass"
    } mutableCopy];

    CFStringRef domain = (__bridge CFStringRef)kM26PrefsDomain;
    CFPreferencesAppSynchronize(domain);

    NSArray<NSString *> *keys = [defaults allKeys];
    for (NSString *key in keys) {
        CFPropertyListRef value = CFPreferencesCopyAppValue((__bridge CFStringRef)key, domain);
        if (value) {
            id objcValue = CFBridgingRelease(value);
            if (objcValue) {
                defaults[key] = objcValue;
            }
        }
    }
    return defaults;
}

- (nullable UIColor *)parseStrictHexColor:(NSString *)hexString {
    if (![hexString isKindOfClass:[NSString class]]) {
        return nil;
    }
    NSString *cleaned = [[hexString stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] uppercaseString];
    if ([cleaned hasPrefix:@"#"]) {
        cleaned = [cleaned substringFromIndex:1];
    }
    if (cleaned.length != 6) {
        return nil;
    }
    NSCharacterSet *hexChars = [NSCharacterSet characterSetWithCharactersInString:@"0123456789ABCDEF"];
    if ([[cleaned stringByTrimmingCharactersInSet:hexChars] length] > 0) {
        return nil;
    }
    unsigned int rgbValue = 0;
    NSScanner *scanner = [NSScanner scannerWithString:cleaned];
    if (![scanner scanHexInt:&rgbValue]) {
        return nil;
    }
    CGFloat r = ((rgbValue >> 16) & 0xFF) / 255.0;
    CGFloat g = ((rgbValue >> 8) & 0xFF) / 255.0;
    CGFloat b = (rgbValue & 0xFF) / 255.0;
    return [UIColor colorWithRed:r green:g blue:b alpha:1.0];
}

- (UIColor *)refreshResolvedTintColorFromLivePrefs {
    NSString *preset = [self.livePrefs[@"tintPreset"] isKindOfClass:[NSString class]] ? self.livePrefs[@"tintPreset"] : @"#007AFF";
    NSString *customHex = [self.livePrefs[@"customTintHex"] isKindOfClass:[NSString class]] ? self.livePrefs[@"customTintHex"] : @"#007AFF";

    UIColor *parsedCustom = [self parseStrictHexColor:customHex];
    if (parsedCustom) {
        self.lastValidCustomHexColor = parsedCustom;
    }

    NSString *effective = [preset isEqualToString:@"custom"] ? customHex : preset;
    UIColor *parsed = [self parseStrictHexColor:effective];
    if (parsed) {
        self.lastValidTintColor = parsed;
    }
    return self.lastValidTintColor ?: [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];
}

- (UIView *)ensureCustomHexAccessoryContainer {
    if (!self.customHexAccessoryContainer) {
        // Width 41pt with 20x20 swatch at x=0 aligns right edge at cellWidth-41pt, matching M26TintColorCell
        UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0.0, 0.0, 41.0, 24.0)];
        container.backgroundColor = [UIColor clearColor];
        container.userInteractionEnabled = NO;

        UIView *swatch = [[UIView alloc] initWithFrame:CGRectMake(0.0, 2.0, 20.0, 20.0)];
        swatch.layer.cornerRadius = 5.0;
        swatch.layer.borderWidth = 0.5;
        swatch.layer.borderColor = [UIColor colorWithWhite:0.0 alpha:0.22].CGColor;
        swatch.clipsToBounds = YES;
        swatch.userInteractionEnabled = NO;
        swatch.backgroundColor = self.lastValidCustomHexColor ?: [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];
        [container addSubview:swatch];

        self.customHexSwatchView = swatch;
        self.customHexAccessoryContainer = container;
    }
    self.customHexSwatchView.backgroundColor = self.lastValidCustomHexColor ?: self.lastValidTintColor;
    return self.customHexAccessoryContainer;
}

- (void)syncSpecifiersMetadata {
    UIColor *resolvedColor = [self refreshResolvedTintColorFromLivePrefs];

    PSSpecifier *previewSpec = [self specifierForID:@"M26PreviewCell"];
    if (previewSpec) {
        [previewSpec setProperty:[self.livePrefs copy] forKey:kM26PreviewStatePropertyKey];
    }

    PSSpecifier *tintSpec = [self specifierForID:@"M26TintPreset"];
    if (tintSpec) {
        [tintSpec setProperty:resolvedColor forKey:kM26ResolvedTintColorPropertyKey];
    }
}

- (NSArray *)specifiers {
    if (!_specifiers) {
        NSMutableArray *loaded = [[self loadSpecifiersFromPlistName:@"Root" target:self] mutableCopy];
        self.livePrefs = [self loadLivePrefsFromDisk];

        PSSpecifier *foundClearSpec = nil;
        PSSpecifier *footerGroupSpec = nil;
        for (PSSpecifier *spec in loaded) {
            if ([spec.identifier isEqualToString:@"M26ClearVariant"]) {
                foundClearSpec = spec;
            } else if ([spec.identifier isEqualToString:@"M26BuildFooterGroup"]) {
                footerGroupSpec = spec;
            }
        }
        self.clearVariantSpecifier = foundClearSpec;

        if (footerGroupSpec) {
            NSString *footer = [NSString stringWithFormat:@"HomeGlass9 %@\nLog: /var/mobile/Library/Logs/HomeGlass9.log",
                                M26PrefsBuildStampString()];
            [footerGroupSpec setProperty:footer forKey:@"footerText"];
        }

        NSInteger mode = [self.livePrefs[@"mode"] integerValue];
        if (mode != 2 && foundClearSpec) {
            [loaded removeObject:foundClearSpec];
        }

        _specifiers = loaded;
        [self syncSpecifiersMetadata];
    }
    return _specifiers;
}

- (nullable UITableView *)m26_tableView {
    if ([self respondsToSelector:@selector(table)]) {
        UITableView *tbl = [self table];
        if ([tbl isKindOfClass:[UITableView class]]) {
            return tbl;
        }
    }
    for (UIView *sub in self.view.subviews) {
        if ([sub isKindOfClass:[UITableView class]]) {
            return (UITableView *)sub;
        }
    }
    return nil;
}

- (void)updateClearVariantVisibilityAnimated:(BOOL)animated {
    if (!self.clearVariantSpecifier) {
        return;
    }
    NSInteger mode = [self.livePrefs[@"mode"] integerValue];
    BOOL shouldShow = (mode == 2);
    BOOL isShown = ([self specifierForID:@"M26ClearVariant"] != nil);

    if (shouldShow && !isShown) {
        [self insertSpecifier:self.clearVariantSpecifier afterSpecifierID:@"M26ModeSegment" animated:animated];
    } else if (!shouldShow && isShown) {
        [self removeSpecifier:self.clearVariantSpecifier animated:animated];
    }
}

- (void)updateVisiblePreviewAndSwatch {
    [self syncSpecifiersMetadata];

    UITableView *tableView = [self m26_tableView];
    if (!tableView) {
        return;
    }

    for (UITableViewCell *cell in [tableView visibleCells]) {
        if ([cell isKindOfClass:[M26PreviewCell class]]) {
            [(M26PreviewCell *)cell applyPreviewState:self.livePrefs];
        } else if ([cell isKindOfClass:[M26TintColorCell class]]) {
            [(M26TintColorCell *)cell updateSwatchColor:self.lastValidTintColor];
        } else if ([cell isKindOfClass:[PSTableCell class]]) {
            PSSpecifier *spec = [(PSTableCell *)cell specifier];
            if ([spec.identifier isEqualToString:@"M26CustomTintHex"] ||
                [[spec propertyForKey:@"key"] isEqualToString:@"customTintHex"]) {
                cell.accessoryView = [self ensureCustomHexAccessoryContainer];
            }
        }
    }
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];

    self.livePrefs = [self loadLivePrefsFromDisk];
    [self updateClearVariantVisibilityAnimated:NO];
    [self syncSpecifiersMetadata];

    PSSpecifier *tintSpec = [self specifierForID:@"M26TintPreset"];
    if (tintSpec) {
        if ([self respondsToSelector:@selector(reloadSpecifier:animated:)]) {
            [self reloadSpecifier:tintSpec animated:NO];
        } else if ([self respondsToSelector:@selector(reloadSpecifierID:animated:)]) {
            [self reloadSpecifierID:@"M26TintPreset" animated:NO];
        }
    }
    [self updateVisiblePreviewAndSwatch];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self.view endEditing:YES];
}

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
    if ([[PSListController class] instancesRespondToSelector:@selector(tableView:willDisplayCell:forRowAtIndexPath:)]) {
        [super tableView:tableView willDisplayCell:cell forRowAtIndexPath:indexPath];
    }
    if ([cell isKindOfClass:[PSTableCell class]]) {
        PSSpecifier *spec = [(PSTableCell *)cell specifier];
        if ([spec.identifier isEqualToString:@"M26CustomTintHex"] ||
            [[spec propertyForKey:@"key"] isEqualToString:@"customTintHex"]) {
            cell.accessoryView = [self ensureCustomHexAccessoryContainer];
        } else if (cell.accessoryView == self.customHexAccessoryContainer) {
            cell.accessoryView = nil;
        }
    }
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    PSSpecifier *previewSpec = [self specifierForID:@"M26PreviewCell"];
    if (previewSpec && [self respondsToSelector:@selector(indexPathForSpecifier:)]) {
        NSIndexPath *previewPath = [self indexPathForSpecifier:previewSpec];
        if (previewPath && [indexPath isEqual:previewPath]) {
            return 200.0;
        }
    }
    return [super tableView:tableView heightForRowAtIndexPath:indexPath];
}

- (id)readPreferenceValue:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (!key) {
        return [specifier propertyForKey:@"default"];
    }

    CFStringRef domain = (__bridge CFStringRef)kM26PrefsDomain;
    CFPreferencesAppSynchronize(domain);
    CFPropertyListRef value = CFPreferencesCopyAppValue((__bridge CFStringRef)key, domain);
    if (value) {
        id result = CFBridgingRelease(value);
        if (result) {
            self.livePrefs[key] = result;
        }
        return result;
    }

    return [specifier propertyForKey:@"default"];
}

- (void)persistPreferenceValue:(id)value forKey:(NSString *)key notification:(nullable NSString *)notification {
    if (!key) {
        return;
    }

    CFStringRef domain = (__bridge CFStringRef)kM26PrefsDomain;
    CFPreferencesSetAppValue((__bridge CFStringRef)key, (__bridge CFPropertyListRef)value, domain);
    CFPreferencesAppSynchronize(domain);

    NSString *postName = (notification.length > 0) ? notification : kM26PrefsReloadNotification;
    if (postName.length > 0) {
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                             (__bridge CFStringRef)postName,
                                             NULL,
                                             NULL,
                                             YES);
    }
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (!key) {
        return;
    }

    if ([key isEqualToString:@"customTintHex"]) {
        NSString *raw = [value isKindOfClass:[NSString class]] ? (NSString *)value : @"";
        UIColor *parsed = [self parseStrictHexColor:raw];
        if (parsed) {
            NSString *cleaned = [[raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] uppercaseString];
            if (![cleaned hasPrefix:@"#"]) {
                cleaned = [@"#" stringByAppendingString:cleaned];
            }
            self.livePrefs[key] = cleaned;
            self.lastValidCustomHexColor = parsed;
            [self persistPreferenceValue:cleaned forKey:key notification:[specifier propertyForKey:@"PostNotification"]];
        } else {
            // Retain last valid color if invalid hex is committed; do not crash or overwrite live preview color
            [self updateVisiblePreviewAndSwatch];
            return;
        }
    } else {
        if (value) {
            self.livePrefs[key] = value;
        }
        [self persistPreferenceValue:value forKey:key notification:[specifier propertyForKey:@"PostNotification"]];
    }

    if ([key isEqualToString:@"mode"]) {
        [self updateClearVariantVisibilityAnimated:YES];
    }

    [self updateVisiblePreviewAndSwatch];
}

- (void)handleTextFieldDidChange:(NSNotification *)notification {
    UITextField *textField = notification.object;
    if (![textField isKindOfClass:[UITextField class]]) {
        return;
    }

    UIView *cursor = textField.superview;
    PSTableCell *foundCell = nil;
    while (cursor) {
        if ([cursor isKindOfClass:[PSTableCell class]]) {
            foundCell = (PSTableCell *)cursor;
            break;
        }
        cursor = cursor.superview;
    }

    if (!foundCell) {
        return;
    }

    PSSpecifier *specifier = foundCell.specifier;
    NSString *key = [specifier propertyForKey:@"key"];
    if (![key isEqualToString:@"customTintHex"] && ![specifier.identifier isEqualToString:@"M26CustomTintHex"]) {
        return;
    }

    NSString *raw = textField.text ?: @"";
    UIColor *parsed = [self parseStrictHexColor:raw];
    if (!parsed) {
        return;
    }

    NSString *cleaned = [[raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] uppercaseString];
    if (![cleaned hasPrefix:@"#"]) {
        cleaned = [@"#" stringByAppendingString:cleaned];
    }

    self.livePrefs[@"customTintHex"] = cleaned;
    self.lastValidCustomHexColor = parsed;
    [self persistPreferenceValue:cleaned forKey:@"customTintHex" notification:[specifier propertyForKey:@"PostNotification"]];
    [self updateVisiblePreviewAndSwatch];
}

- (void)_returnKeyPressed:(id)arg1 {
    [self.view endEditing:YES];
}

- (void)clearIconCache {
    [self.view endEditing:YES];
    [M26IconStyle clearCache];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(),
                   ^{
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                             (__bridge CFStringRef)kM26ClearIconCacheNotification,
                                             NULL,
                                             NULL,
                                             YES);
    });

    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Đã xóa cache icon"
                                                                   message:@"Các icon tự render ở chế độ Default sẽ được vẽ lại khi hiển thị."
                                                            preferredStyle:UIAlertControllerStyleAlert];
    UIAlertAction *okAction = [UIAlertAction actionWithTitle:@"OK"
                                                       style:UIAlertActionStyleDefault
                                                     handler:nil];
    [alert addAction:okAction];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)respringDevice {
    [self.view endEditing:YES];

    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Respring SpringBoard"
                                                                   message:@"Khởi động lại SpringBoard ngay để tải lại toàn bộ cài đặt và bộ icon HomeGlass9?"
                                                            preferredStyle:UIAlertControllerStyleAlert];

    UIAlertAction *cancelAction = [UIAlertAction actionWithTitle:@"Huỷ"
                                                           style:UIAlertActionStyleCancel
                                                         handler:nil];

    UIAlertAction *confirmAction = [UIAlertAction actionWithTitle:@"Respring"
                                                            style:UIAlertActionStyleDestructive
                                                          handler:^(UIAlertAction *action) {
        pid_t pid;
        const char *args[] = {"killall", "-9", "SpringBoard", NULL};
        posix_spawn(&pid, "/usr/bin/killall", NULL, NULL, (char *const *)args, environ);
    }];

    [alert addAction:cancelAction];
    [alert addAction:confirmAction];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
