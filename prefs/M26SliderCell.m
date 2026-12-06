#import "M26SliderCell.h"
#import <Preferences/PSSpecifier.h>

NSString *const kM26SliderTitlePropertyKey = @"m26SliderTitle";
NSString *const kM26SliderValueFormatPropertyKey = @"m26ValueFormat";

@protocol M26SliderPrefTarget <NSObject>
- (id)readPreferenceValue:(PSSpecifier *)specifier;
- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier;
@end

@interface M26SliderCell ()
@property (nonatomic, strong) UILabel *m26TitleLabel;
@property (nonatomic, strong) UISlider *slider;
@property (nonatomic, strong) UILabel *m26ValueLabel;
@property (nonatomic, copy) NSString *valueFormat;
@property (nonatomic, assign) BOOL hasLeftTitle;
@end

@implementation M26SliderCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style
              reuseIdentifier:(NSString *)reuseIdentifier
                    specifier:(PSSpecifier *)specifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier specifier:specifier];
    if (self) {
        [self setUpSliderHierarchy];
        [self refreshCellContentsWithSpecifier:specifier];
    }
    return self;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        [self setUpSliderHierarchy];
    }
    return self;
}

- (void)setUpSliderHierarchy {
    if (_slider) {
        return;
    }

    self.selectionStyle = UITableViewCellSelectionStyleNone;

    _m26TitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _m26TitleLabel.font = [UIFont systemFontOfSize:16.0];
    _m26TitleLabel.textColor = [UIColor blackColor];
    _m26TitleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    _m26TitleLabel.hidden = YES;
    [self.contentView addSubview:_m26TitleLabel];

    _slider = [[UISlider alloc] initWithFrame:CGRectZero];
    _slider.continuous = YES;
    [_slider addTarget:self action:@selector(sliderValueChanged:) forControlEvents:UIControlEventValueChanged];
    [self.contentView addSubview:_slider];

    _m26ValueLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _m26ValueLabel.font = [UIFont systemFontOfSize:14.0];
    _m26ValueLabel.textColor = [UIColor colorWithWhite:0.45 alpha:1.0];
    _m26ValueLabel.textAlignment = NSTextAlignmentRight;
    _m26ValueLabel.adjustsFontSizeToFitWidth = YES;
    _m26ValueLabel.minimumScaleFactor = 0.8;
    [self.contentView addSubview:_m26ValueLabel];

    _valueFormat = @"%.2f";
}

- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)specifier {
    [super refreshCellContentsWithSpecifier:specifier];
    self.textLabel.text = nil;
    self.detailTextLabel.text = nil;

    NSString *title = [specifier propertyForKey:kM26SliderTitlePropertyKey];
    self.hasLeftTitle = ([title isKindOfClass:[NSString class]] && title.length > 0);
    self.m26TitleLabel.hidden = !self.hasLeftTitle;
    self.m26TitleLabel.text = self.hasLeftTitle ? title : nil;

    NSString *fmt = [specifier propertyForKey:kM26SliderValueFormatPropertyKey];
    self.valueFormat = ([fmt isKindOfClass:[NSString class]] && fmt.length > 0) ? fmt : @"%.2f";

    NSNumber *minNum = [specifier propertyForKey:@"min"];
    NSNumber *maxNum = [specifier propertyForKey:@"max"];
    NSNumber *defNum = [specifier propertyForKey:@"default"];

    float minVal = minNum ? [minNum floatValue] : 0.0f;
    float maxVal = maxNum ? [maxNum floatValue] : 1.0f;
    float currentVal = defNum ? [defNum floatValue] : minVal;

    id target = specifier.target;
    if (target && [target respondsToSelector:@selector(readPreferenceValue:)]) {
        id stored = [(id<M26SliderPrefTarget>)target readPreferenceValue:specifier];
        if ([stored respondsToSelector:@selector(floatValue)]) {
            currentVal = [stored floatValue];
        }
    }

    if (currentVal < minVal) currentVal = minVal;
    if (currentVal > maxVal) currentVal = maxVal;

    self.slider.minimumValue = minVal;
    self.slider.maximumValue = maxVal;
    self.slider.value = currentVal;
    [self updateValueLabelForFloat:currentVal];
    [self setNeedsLayout];
}

- (void)updateValueLabelForFloat:(float)val {
    NSString *fmt = self.valueFormat ?: @"%.2f";
    self.m26ValueLabel.text = [NSString stringWithFormat:fmt, (double)val];
}

- (void)sliderValueChanged:(UISlider *)sender {
    [self updateValueLabelForFloat:sender.value];

    PSSpecifier *specifier = self.specifier;
    id target = specifier.target;
    if (target && [target respondsToSelector:@selector(setPreferenceValue:specifier:)]) {
        [(id<M26SliderPrefTarget>)target setPreferenceValue:@(sender.value) specifier:specifier];
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];

    CGFloat w = self.contentView.bounds.size.width;
    CGFloat h = self.contentView.bounds.size.height;
    if (w <= 0.0 || h <= 0.0) {
        return;
    }

    CGFloat leftPad = 15.0;
    CGFloat rightPad = 15.0;
    CGFloat valueW = 72.0;
    CGFloat gap = 10.0;

    CGFloat valueX = w - rightPad - valueW;
    self.m26ValueLabel.frame = CGRectMake(valueX, 0.0, valueW, h);

    CGFloat sliderStartX = leftPad;
    if (self.hasLeftTitle) {
        CGSize fit = [self.m26TitleLabel sizeThatFits:CGSizeMake(w * 0.42, h)];
        CGFloat titleW = MIN(MAX(80.0, fit.width), MAX(100.0, w * 0.36));
        self.m26TitleLabel.frame = CGRectMake(leftPad, 0.0, titleW, h);
        sliderStartX = leftPad + titleW + gap;
    }

    CGFloat sliderW = MAX(60.0, valueX - gap - sliderStartX);
    CGFloat sliderH = 31.0;
    self.slider.frame = CGRectMake(sliderStartX, floor((h - sliderH) * 0.5), sliderW, sliderH);
}

@end
