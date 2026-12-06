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
    // Guard against PSTableCell double-init on iOS 9 so an orphaned swatch never sticks at (0,0)
    if (_swatchView) {
        return;
    }

    _swatchView = [[UIView alloc] initWithFrame:CGRectMake(0.0, 0.0, 20.0, 20.0)];
    _swatchView.translatesAutoresizingMaskIntoConstraints = NO;
    _swatchView.layer.cornerRadius = 5.0;
    _swatchView.layer.borderWidth = 0.5;
    _swatchView.layer.borderColor = [UIColor colorWithWhite:0.0 alpha:0.22].CGColor;
    _swatchView.clipsToBounds = YES;
    _swatchView.userInteractionEnabled = NO;
    _swatchView.backgroundColor = [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];
    [self.contentView addSubview:_swatchView];

    [self.contentView addConstraint:[NSLayoutConstraint constraintWithItem:_swatchView
                                                                 attribute:NSLayoutAttributeTrailing
                                                                 relatedBy:NSLayoutRelationEqual
                                                                    toItem:self.contentView
                                                                 attribute:NSLayoutAttributeTrailing
                                                                multiplier:1.0
                                                                  constant:-8.0]];
    [self.contentView addConstraint:[NSLayoutConstraint constraintWithItem:_swatchView
                                                                 attribute:NSLayoutAttributeCenterY
                                                                 relatedBy:NSLayoutRelationEqual
                                                                    toItem:self.contentView
                                                                 attribute:NSLayoutAttributeCenterY
                                                                multiplier:1.0
                                                                  constant:0.0]];
    [_swatchView addConstraint:[NSLayoutConstraint constraintWithItem:_swatchView
                                                          attribute:NSLayoutAttributeWidth
                                                          relatedBy:NSLayoutRelationEqual
                                                             toItem:nil
                                                          attribute:NSLayoutAttributeNotAnAttribute
                                                         multiplier:1.0
                                                           constant:20.0]];
    [_swatchView addConstraint:[NSLayoutConstraint constraintWithItem:_swatchView
                                                          attribute:NSLayoutAttributeHeight
                                                          relatedBy:NSLayoutRelationEqual
                                                             toItem:nil
                                                          attribute:NSLayoutAttributeNotAnAttribute
                                                         multiplier:1.0
                                                           constant:20.0]];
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
    if (contentW <= 60.0) {
        return;
    }

    CGFloat swatchX = contentW - 20.0 - 8.0;

    if (self.detailTextLabel && self.detailTextLabel.text.length > 0) {
        CGRect detailFrame = self.detailTextLabel.frame;
        CGFloat maxRight = swatchX - 8.0;
        if (CGRectGetMaxX(detailFrame) > maxRight) {
            CGFloat shift = CGRectGetMaxX(detailFrame) - maxRight;
            detailFrame.origin.x = MAX(100.0, detailFrame.origin.x - shift);
            detailFrame.size.width = MAX(20.0, maxRight - detailFrame.origin.x);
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
