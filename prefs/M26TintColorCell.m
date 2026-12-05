#import "M26TintColorCell.h"
#import <Preferences/PSSpecifier.h>

NSString *const kM26ResolvedTintColorPropertyKey = @"m26ResolvedTintColor";

@interface M26TintColorCell ()
@property (nonatomic, strong) UIView *swatchView;
@end

@implementation M26TintColorCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style
              reuseIdentifier:(NSString *)reuseIdentifier
                    specifier:(PSSpecifier *)specifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier specifier:specifier];
    if (self) {
        [self setUpSwatchView];
        [self refreshCellContentsWithSpecifier:specifier];
    }
    return self;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        [self setUpSwatchView];
    }
    return self;
}

- (void)setUpSwatchView {
    _swatchView = [[UIView alloc] initWithFrame:CGRectMake(0.0, 0.0, 20.0, 20.0)];
    _swatchView.layer.cornerRadius = 5.0;
    _swatchView.layer.borderWidth = 0.5;
    _swatchView.layer.borderColor = [UIColor colorWithWhite:0.0 alpha:0.22].CGColor;
    _swatchView.clipsToBounds = YES;
    _swatchView.userInteractionEnabled = NO;
    _swatchView.backgroundColor = [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];
    [self.contentView addSubview:_swatchView];
}

- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)specifier {
    [super refreshCellContentsWithSpecifier:specifier];
    UIColor *color = [specifier propertyForKey:kM26ResolvedTintColorPropertyKey];
    if ([color isKindOfClass:[UIColor class]]) {
        self.swatchView.backgroundColor = color;
    }
}

- (void)updateSwatchColor:(UIColor *)color {
    if ([color isKindOfClass:[UIColor class]]) {
        self.swatchView.backgroundColor = color;
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];

    CGFloat contentW = self.contentView.bounds.size.width;
    CGFloat contentH = self.contentView.bounds.size.height;
    CGFloat swatchSize = 20.0;
    CGFloat swatchRightMargin = 8.0;
    CGFloat swatchX = contentW - swatchSize - swatchRightMargin;
    CGFloat swatchY = floor((contentH - swatchSize) * 0.5);
    self.swatchView.frame = CGRectMake(swatchX, swatchY, swatchSize, swatchSize);

    if (self.detailTextLabel && self.detailTextLabel.text.length > 0) {
        CGRect detailFrame = self.detailTextLabel.frame;
        CGFloat maxRight = swatchX - 8.0;
        if (CGRectGetMaxX(detailFrame) > maxRight) {
            CGFloat shift = CGRectGetMaxX(detailFrame) - maxRight;
            detailFrame.origin.x -= shift;
            self.detailTextLabel.frame = detailFrame;
        }
        if (self.textLabel) {
            CGRect titleFrame = self.textLabel.frame;
            CGFloat maxTitleRight = detailFrame.origin.x - 8.0;
            if (CGRectGetMaxX(titleFrame) > maxTitleRight) {
                titleFrame.size.width = MAX(40.0, maxTitleRight - titleFrame.origin.x);
                self.textLabel.frame = titleFrame;
            }
        }
    }
}

@end
