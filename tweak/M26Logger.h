#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, M26LogLevel) {
    M26LogLevelInfo = 0,
    M26LogLevelWarn = 1,
    M26LogLevelError = 2,
    M26LogLevelPerf = 3
};

#ifdef __cplusplus
extern "C" {
#endif

void M26LogWrite(M26LogLevel level, BOOL synchronous, NSString *format, ...) NS_FORMAT_FUNCTION(3, 4);

CFAbsoluteTime M26TimerStart(void);
void M26LogPerf(NSString *label, CFAbsoluteTime startTime);

#ifdef __cplusplus
}
#endif

#define M26Log(fmt, ...)     M26LogWrite(M26LogLevelInfo,  NO,  fmt, ##__VA_ARGS__)
#define M26LogSync(fmt, ...) M26LogWrite(M26LogLevelInfo,  YES, fmt, ##__VA_ARGS__)
#define M26LogWarn(fmt, ...) M26LogWrite(M26LogLevelWarn,  NO,  fmt, ##__VA_ARGS__)
#define M26LogErr(fmt, ...)  M26LogWrite(M26LogLevelError, YES, fmt, ##__VA_ARGS__)

NS_ASSUME_NONNULL_END
